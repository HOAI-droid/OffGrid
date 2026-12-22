import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:og_ble/og_ble.dart';

import '../net/meshtastic.dart';
import '../net/no_radio.dart';
import '../net/relays.dart';
import '../net/wlan.dart';
import '../src/rust/api/content.dart' show Payload, PayloadKind;
import '../src/rust/api/radio.dart' as rs;
import '../src/rust/api/transfer.dart' as rt;
import 'backend.dart';
import 'payload_map.dart';
import 'storage.dart';
import '../l10n/strings.dart';

/// Werbe-Name eines Handys im Verschuettet-Modus (`OG` + 6 Hex-Zeichen)?
bool isBuriedAdv(String name) => RegExp(r'^OG[0-9A-F]{6}$').hasMatch(name);

/// Echter Knoten: Rust-Kern (`Radio`) + Bluetooth ([BleTransport]).
///
/// * Findet OffGrid-Geraete, verbindet sich (nur einer von zwei Geraeten tut das,
///   entschieden ueber die Node-ID im Werbe-Namen).
/// * Jede Verbindung stellt sich per HELLO vor -> Liste "in der naehe".
/// * Kontakte werden von Hand hinzugefuegt (Fingerabdruck vergleichen).
///   Nachrichten an Kontakte laufen ueber beliebig viele Handys (Mesh).
class LiveBackend extends Backend with RustMedia {
  LiveBackend._(this.radio, this.ble, this.kv, this._contacts, {this.wlan, this.mt, this.net, DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  /// Internet-Weg ueber oeffentliche Relays (Punkt 14b), null ohne.
  final RelayPool? net;
  bool _netOn = true, _netMobile = true;
  NetLink _netLink = NetLink.wifi;
  StreamSubscription<NetLink>? _linkSub;
  /// Name, unter dem Bluetooth gerade wirbt (wechselt zu jeder vollen Stunde).
  String _adv = '';

  /// Nummer des Internet-Abos ([rs.Radio.netRev]): neue Nachbarn, Kontakte, Gruppen, Tag.
  int _netRev = -1;
  int _netSeen = 0;

  /// WLAN-Teil von [ble] (dann ein [MultiTransport]), sonst null.
  final WlanTransport? wlan;
  List<String> _wlanAddr = const [];

  /// Meshtastic-Teil von [ble] (dann ein [MultiTransport]), sonst null.
  final MeshtasticTransport? mt;
  StreamSubscription<void>? _mtSub;
  DateTime _wlanChecked = DateTime(2000);

  final rs.Radio radio;
  final BleTransport ble;
  final KeyValueStore kv;
  final DateTime Function() _clock;
  final List<Contact> _contacts;
  final _nearby = <int, Nearby>{};
  final _linkDevice = <int, String>{};

  /// Verbindungen, die ich aufgebaut habe (Central).
  final _centralLinks = <int>{};
  final _up = <int>{};
  bool _askedAgain = false;
  final _attempt = <String, DateTime>{};

  /// Geraete, hinter denen sich jemand zeigte, mit dem ich schon verbunden war: Schluessel.
  final _same = <String, String>{};
  final _hold = <int, DateTime>{};
  final _held = <rs.Chunk>[];
  final _pending = <MeshEv>[];
  final _log = <String>[];
  StreamSubscription<BleEvent>? _sub;
  final _signals = <String, BuriedSignal>{};
  final _devAdv = <String, String>{};
  bool _buried = false, _search = false;
  int _protect = Protect.normal;

  /// Leise, aber alle ~60 s fuer 3 s sichtbar (unter zufaelligem Namen),
  /// damit sich zwei leise Handys finden.
  bool _blink = false;
  DateTime _blinkNext = DateTime(2000);
  DateTime? _blinkUntil;
  String _blinkName = '';
  final _rnd = math.Random.secure();
  static const blinkEvery = Duration(seconds: 60), blinkFor = Duration(seconds: 3);
  BleState _state = BleState.unknown;
  int _txFrames = 0, _txBytes = 0;

  /// Zustand des Kerns geaendert, noch nicht gesichert.
  bool _dirty = false;
  DateTime _savedAt = DateTime(2000);
  Future<void> _saving = Future.value();

  /// Letztes Sichern misslang: beim naechsten Mal auf jeden Fall schreiben.
  bool _again = false;

  /// Hoechstens so oft sichern, solange sich etwas tut (es sind bis zu einige
  /// MB). Eigene Nachrichten, Notrufe und der Wechsel in den Hintergrund
  /// sichern sofort.
  static const saveEvery = Duration(minutes: 1);

  /// Geloeschte Kontakte: Browser-Gaeste werden sonst beim naechsten Verbinden
  /// von selbst wieder Kontakt.
  final _gone = <String>{};

  /// Laedt (oder erzeugt) Identitaet, Profil und Kontakte und startet Bluetooth.
  static Future<LiveBackend> open({
    required BleTransport ble,
    WlanTransport? wlan,
    MeshtasticTransport? mt,
    required KeyValueStore kv,
    required SecretStore secret,
    DateTime Function()? clock,
    String defaultName = 'nomade',
    int? storeLimit,
    RelayConnect? relayConnect,
    List<String> relayUrls = defaultRelays,
    Stream<NetLink>? netLinks,
    bool fresh = false,
  }) async {
    // [fresh]: nach dem Schnell-Loeschen auf jeden Fall eine neue Identitaet
    var s = fresh ? null : await secret.read();
    if (s == null) {
      if (!fresh) {
        for (final k in const ['contacts', 'profile']) {
          final v = await kv.read(k);
          if (v != null && v.isNotEmpty && v != '[]') throw const IdentityLost();
        }
      }
      s = rs.newSecret();
      await secret.write(s);
    }
    var r = rs.Radio(secret: s, name: defaultName, logoStyle: 0, logoVariant: 0);
    // ab hier: Chats, Kontakte und Profil verschluesselt
    final plain = kv;
    final sealer = r;
    final sealed = kv = SealedStore(plain,
        seal: (n, t) => sealer.sealFile(name: n, data: t), open: (n, d) => sealer.openFile(name: n, data: d));
    await sealed.upgrade();
    final p = await readJson(kv, 'profile', <String, dynamic>{});
    final name = p['name'] is String ? p['name'] as String : defaultName;
    // ohne gespeichertes Profil: Logo aus dem eigenen Schluessel ableiten
    final k = r.key();
    final ls = _int(p['ls']) ?? int.parse(k.substring(0, 2), radix: 16) % 12;
    final lv = _int(p['lv']) ?? int.parse(k.substring(2, 5), radix: 16);
    r = rs.Radio(secret: s, name: name, logoStyle: ls, logoVariant: lv);
    final me = Contact(
      index: 0,
      name: name,
      handle: r.handle(),
      fingerprint: r.fingerprint(),
      logoStyle: ls,
      logoVariant: lv,
      hops: 0,
      key: r.key(),
    );
    if (storeLimit != null) r.setStoreLimit(bytes: storeLimit);
    // getragene Nachrichten, Warteschlange, Lagekarte ... vom letzten Mal
    final st = await kv.read('state');
    var restored = false;
    if (st != null && st.isNotEmpty) {
      try {
        restored = r.loadState(data: base64Decode(st), nowMs: BigInt.from((clock ?? DateTime.now)().millisecondsSinceEpoch));
      } catch (_) {}
    }
    // vorlaeufige Kontakte aus Notrufen gelten, solange der Notruf bekannt ist
    final nowMs = BigInt.from((clock ?? DateTime.now)().millisecondsSinceEpoch);
    final sosKeys = {for (final i in r.sosList(nowMs: nowMs)) i.key};
    final rawContacts = await kv.read('contacts');
    final saved = await readJson<List<dynamic>?>(kv, 'contacts', null);
    var lost = rawContacts != null && rawContacts.isNotEmpty && saved == null;
    final contacts = [me];
    for (final j in saved ?? const <dynamic>[]) {
      try {
        final c = Contact.fromJson(contacts.length, j as Map<String, dynamic>);
        if (c.fromSos && !c.blocked && !sosKeys.contains(c.sosKey)) {
          await kv.remove(ChatStore.fileOf(r.fileTag(name: 'c:${c.key}')));
          continue;
        }
        c.blocked ? r.setBlocked(key: c.key, on_: true) : r.addContact(key: c.key);
        contacts.add(c);
      } catch (_) {
        lost = true;
      }
    }
    if (lost) {
      // Chats werden nur zu bekannten Kontakten gespeichert: beides aufheben
      await putAside(kv, 'contacts', rawContacts!);
      if (await kv.read('chats') case final c?) await putAside(kv, 'chats', c);
    }
    final t = wlan == null && mt == null ? ble : MultiTransport(ble, wlan, mt: mt);
    final pool = relayConnect == null ? null : RelayPool(relayUrls, connect: relayConnect);
    final b = LiveBackend._(r, t, kv, contacts, wlan: wlan, mt: mt, net: pool, clock: clock);
    b._gone.addAll((await readJson<List<dynamic>>(kv, 'gone', const [])).whereType<String>());
    b._sub = t.events.listen(b._onBle);
    b._mtSub = mt?.changes.listen((_) {
      b._pending.add(const MeshEv(EvKind.changed));
      b.onWake?.call();
    });
    b._adv = r.advName(nowMs: b._now);
    await t.start(b._adv);
    // Meshtastic-Geraet vom letzten Mal
    final md = await kv.read('meshtastic');
    if (mt != null && md != null && md.isNotEmpty) unawaited(mt.connect(md).catchError((Object _) {}));
    // Schutzmodus vom letzten Mal
    final pm = int.tryParse(await kv.read('protect') ?? '') ?? Protect.normal;
    if (pm != Protect.normal) b.setProtect(pm);
    if (await kv.read('quietBlink') == '1') b.setQuietBlink(true);
    // Internet (14b): an, ausser abgeschaltet; Fotos ueber Mobilfunk ebenso
    b._netOn = await kv.read('net') != '0';
    b._netMobile = await kv.read('netMobile') != '0';
    b._netSeen = int.tryParse(await kv.read('netSeen') ?? '') ?? 0;
    if (pool != null) {
      pool
        ..onChange = b._onNetChange
        ..onEvent = b._onNetEvent
        ..onLog = b._say;
      b._linkSub = netLinks?.listen(b._onNetLink);
      b._applyNet();
    }
    await b.refreshWlan();
    b._say(tr.logStarted(r.handle(), b._adv));
    if (restored) b._say('state: ${r.stored()} stored');
    return b;
  }

  /// Speicher, der Persoenliches mit dem Schluessel [secret] verschluesselt
  /// (zum Einspielen einer Sicherung).
  static SealedStore sealedFor(KeyValueStore kv, List<int> secret) {
    final r = rs.Radio(secret: secret, name: '', logoStyle: 0, logoVariant: 0);
    return SealedStore(kv, seal: (n, t) => r.sealFile(name: n, data: t), open: (n, d) => r.openFile(name: n, data: d));
  }

  static int? _int(Object? v) => v is int ? v : null;

  BigInt get _now => BigInt.from(_clock().millisecondsSinceEpoch);

  void _say(String s) {
    final t = _clock();
    _log.add('${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:'
        '${t.second.toString().padLeft(2, '0')} $s');
    if (_log.length > 60) _log.removeAt(0);
  }

  // ------------------------------------------------------------------ Backend

  @override
  bool get live => true;

  @override
  String get engine {
    final w = wlan == null
        ? ''
        : wlan!.directMode == 'none'
            ? '+wlan'
            : '+wlan+${wlan!.directMode}';
    final m = mt?.state == MtState.ready ? '+meshtastic' : '';
    return 'og-core · ble$w$m';
  }

  @override
  List<Contact> get contacts => _contacts;

  @override
  List<Nearby> get nearby {
    // Ueber Bluetooth und WLAN zugleich verbunden: nur einmal zeigen, WLAN zuerst.
    final byKey = <String, Nearby>{};
    for (final n in _nearby.values) {
      final o = byKey[n.key];
      if (o == null || WlanTransport.isLink(n.link) && !WlanTransport.isLink(o.link)) byKey[n.key] = n;
    }
    return byKey.values.toList();
  }

  @override
  List<String> get log => _log;

  @override
  RadioIssue? get radioIssue {
    final b = ble;
    return switch (_state) {
      BleState.off => RadioIssue.off,
      BleState.unauthorized => RadioIssue.unauthorized,
      BleState.unsupported => b is NoRadio || b is PickTransport ? RadioIssue.browser : RadioIssue.unsupported,
      // Browser: werben und suchen geht nicht, also selbst ein Geraet waehlen
      BleState.on when b is PickTransport && b.canPick && _up.isEmpty => RadioIssue.pick,
      _ => null,
    };
  }

  @override
  bool get connected => _up.isNotEmpty || radio.netIsUp();

  @override
  bool get online => radio.netIsUp();

  @override
  bool get onlyLora {
    final ns = nearby;
    final mtUp = mt?.state == MtState.ready;
    return (ns.isNotEmpty || mtUp) && ns.every((n) => n.module);
  }

  @override
  Future<void> fixRadio() async {
    final b = ble;
    if (b is PickTransport) {
      // Browser: Bluetooth einschalten kann die Seite nicht, nur waehlen
      if (b.canPick) await b.pick();
      return;
    }
    switch (_state) {
      case BleState.off:
        await OgBle.openSettings(bluetooth: true);
      case BleState.unauthorized:
        // beim ersten Mal erneut fragen; danach (das System fragt oft nicht noch
        // einmal) die App-Einstellungen oeffnen
        if (_askedAgain) {
          await OgBle.openSettings(bluetooth: false);
        } else {
          _askedAgain = true;
          await ble.start(_adv = radio.advName(nowMs: _now));
        }
      default:
    }
  }

  @override
  String get status {
    // BleState: unknown, on, off, unauthorized, unsupported
    final st = tr.bleStates[_state.index];
    final w = wlan == null
        ? ''
        : _wlanAddr.isEmpty
            ? ' · ${tr.wifiNoNet}'
            : ' · ${tr.wifi} ${_wlanAddr.first}';
    final d = wlan == null || wlan!.directMode == 'none' ? '' : ' · ${tr.wifiDirect}';
    final m = mt?.state == MtState.ready ? ' · meshtastic' : '';
    return tr.status(st, '$w$d$m', nearby.length);
  }

  @override
  int packedSize(String text) => rs.packedSize(text: text);

  int _peerIndex(String key) => _contacts.indexWhere((c) => c.key == key);

  Sent _sent(rs.SendInfo s) =>
      Sent(msgId: s.msgId, textBytes: s.textBytes, packedBytes: s.packedBytes, wireBytes: s.wireBytes);

  @override
  Sent sendText(int peer, String text, {Extra wrap = const Extra()}) {
    final s = wrap.isEmpty
        ? radio.sendText(to: _contacts[peer].key, text: text, nowMs: _now)
        : radio.send(to: _contacts[peer].key, payload: textPayload(text, wrap), nowMs: _now);
    _own();
    return _sent(s);
  }

  @override
  Sent sendSticker(int peer, int sticker, {Extra wrap = const Extra()}) {
    final s = wrap.isEmpty
        ? radio.sendSticker(to: _contacts[peer].key, sticker: sticker, nowMs: _now)
        : radio.send(to: _contacts[peer].key, payload: stickerPayload(sticker, wrap), nowMs: _now);
    _own();
    return _sent(s);
  }

  @override
  Sent sendAttach(int peer, Attach a, {Extra wrap = const Extra()}) {
    final s = radio.send(to: _contacts[peer].key, payload: toPayload(a, wrap), nowMs: _now);
    _own();
    return _sent(s);
  }

  @override
  Sent sendTimer(int peer, int minutes) {
    final s = radio.send(to: _contacts[peer].key, payload: timerPayload(minutes), nowMs: _now);
    _own();
    return _sent(s);
  }

  @override
  void cancel(int msgId) {
    radio.cancel(msgId: msgId);
    _own();
  }

  // -------------------------------------------------------- kontakt-link

  @override
  String myCard({bool renew = false}) {
    final c = radio.myCard(renew: renew);
    if (renew) _own();
    return c;
  }

  @override
  LinkCard? readCard(String text) {
    final c = rt.readCard(text: text);
    return c == null
        ? null
        : LinkCard(
            key: c.key,
            name: c.name,
            handle: c.handle,
            fingerprint: c.fingerprint,
            logoStyle: c.logoStyle,
            logoVariant: c.logoVariant,
            code: c.code);
  }

  @override
  Future<String?> readQr(Uint8List rgba, int width, int height) => rt.readQr(rgba: rgba, width: width, height: height);

  @override
  int linkContact(LinkCard card) {
    if (card.key == _contacts.first.key) return -1;
    var i = _peerIndex(card.key);
    if (i > 0 && _contacts[i].blocked) setBlocked(i, false);
    radio.linkContact(code: card.code, nowMs: _now);
    if (i < 0) {
      i = _addUnseen(Contact(
        index: _contacts.length,
        key: card.key,
        name: card.name,
        handle: card.handle,
        fingerprint: card.fingerprint,
        logoStyle: card.logoStyle,
        logoVariant: card.logoVariant,
        hops: 1,
      ));
    } else {
      keepContact(i);
    }
    _own();
    return i;
  }

  @override
  Set<String> get linkWaiting => radio.linkWaiting().toSet();

  @override
  Uint8List backupState() => radio.backupState(nowMs: _now);

  @override
  int sendSos(double lat, double lon, double accM, int code, {int? battery}) {
    if (accM > 0) setArea(lat, lon);
    final id = radio.sendSos(lat: lat, lon: lon, accM: accM, code: code, battery: battery?.clamp(0, 100), nowMs: _now);
    // ein Notruf muss einen Neustart (leerer Akku, App beendet) ueberleben
    _own();
    return id;
  }

  @override
  int sendSafe(int status, int people, String name, {({double lat, double lon})? at}) {
    if (at != null) setArea(at.lat, at.lon);
    final id = radio.sendSafe(
        status: status, people: people, withPosition: at != null, lat: at?.lat ?? 0, lon: at?.lon ?? 0, name: name, nowMs: _now);
    _own();
    return id;
  }

  @override
  int sendSeek(String query) {
    final id = radio.sendSeek(query: query, nowMs: _now);
    _flush();
    return id;
  }

  // ------------------------------------------------------------ gruppen (10)

  @override
  List<GroupInfo> get groups => [
        for (final g in radio.groups())
          GroupInfo(id: g.id, name: g.name, founder: g.founder, admin: g.admin, members: [
            for (final m in g.members)
              GroupMember(
                  key: m.key,
                  name: m.name,
                  handle: m.handle,
                  logoStyle: m.logoStyle,
                  logoVariant: m.logoVariant,
                  admin: m.admin),
          ]),
      ];

  @override
  String groupCreate(String name) {
    final id = radio.groupCreate(name: name, nowMs: _now);
    _own();
    return id;
  }

  @override
  Sent groupInvite(String group, int peer) {
    final s = radio.groupInvite(group: group, to: _contacts[peer].key, nowMs: _now);
    _own();
    return _sent(s);
  }

  @override
  String groupJoin(Attach invite) {
    final id = radio.groupJoin(data: invite.data, nowMs: _now);
    _own();
    return id;
  }

  @override
  Sent groupSendText(String group, String text, {Extra wrap = const Extra()}) {
    final s = wrap.isEmpty
        ? radio.groupSendText(group: group, text: text, nowMs: _now)
        : radio.groupSend(group: group, payload: textPayload(text, wrap), nowMs: _now);
    _own();
    return _sent(s);
  }

  @override
  Sent groupSendSticker(String group, int sticker, {Extra wrap = const Extra()}) {
    final s = wrap.isEmpty
        ? radio.groupSendSticker(group: group, sticker: sticker, nowMs: _now)
        : radio.groupSend(group: group, payload: stickerPayload(sticker, wrap), nowMs: _now);
    _own();
    return _sent(s);
  }

  @override
  Sent groupSendAttach(String group, Attach a, {Extra wrap = const Extra()}) {
    final s = radio.groupSend(group: group, payload: toPayload(a, wrap), nowMs: _now);
    _own();
    return _sent(s);
  }

  @override
  Sent groupSendTimer(String group, int minutes) {
    final s = radio.groupSend(group: group, payload: timerPayload(minutes), nowMs: _now);
    _own();
    return _sent(s);
  }

  @override
  void groupLeave(String group) {
    radio.groupLeave(group: group, nowMs: _now);
    _own();
  }

  @override
  void groupRemove(String group, String member) {
    radio.groupRemove(group: group, member: member, nowMs: _now);
    _own();
  }

  @override
  void groupMakeAdmin(String group, String member) {
    radio.groupMakeAdmin(group: group, member: member, nowMs: _now);
    _own();
  }

  @override
  void groupMarkRead(String group, String from, int seq) {
    radio.groupMarkRead(group: group, from: from, seq: seq, nowMs: _now);
    _dirty = true;
  }

  @override
  List<GroupReceipt> groupReceipts(String group, int seq) => [
        for (final r in radio.groupReceipts(group: group, seq: seq)) GroupReceipt(key: r.key, delivered: r.delivered, read: r.read)
      ];

  @override
  List<Attach> get safes => [for (final p in radio.safes()) fromPayload(p)!];

  /// Werbe-Name und Sparmodus des Bluetooth-Ersatzes (nur [LoopbackAir], fuer Tests).
  String? get advertisedName => switch (ble) { final _LoopBle l => l.name, _ => null };
  bool get lowPower => switch (ble) { final _LoopBle l => l.lowPower, _ => false };

  @override
  void setBuried(bool on) {
    _buried = on;
    radio.setBuried(buried: on);
    _applyAdv();
    _say(on ? tr.logBuriedOn(_adv) : tr.logBuriedOff);
  }

  /// Werbung und Suche nach Zustand: verschuettet (sparsam, Kennzeichen),
  /// Suchmodus (schnell), Schutzmodus (nicht werben).
  void _applyAdv() {
    final open = _blinkUntil != null;
    _adv = radio.advName(nowMs: _now);
    // im WLAN heisst das Handy genauso; verschuettet zaehlt nur Bluetooth (Peilung)
    if (!_buried) unawaited(wlan?.rename(_adv));
    ble.advertise(open ? _blinkName : _adv,
        lowPower: (_buried || _endurance) && !_search,
        hidden: !radio.advertises() && !open,
        fast: _search,
        balanced: !_foreground && !_search);
  }

  @override
  bool get quietBlink => _blink;

  @override
  void setQuietBlink(bool on) {
    _blink = on;
    _blinkNext = _clock().add(const Duration(seconds: 2));
    if (!on && _blinkUntil != null) {
      _blinkUntil = null;
      _applyAdv();
    }
    kv.write('quietBlink', on ? '1' : '');
  }

  /// Kurzes Sichtbar-Fenster im leisen Modus oeffnen bzw. schliessen.
  void _blinkStep(DateTime t) {
    final want = _blink && _protect == Protect.quiet && !_buried;
    if (_blinkUntil != null && (!want || !t.isBefore(_blinkUntil!))) {
      _blinkUntil = null;
      _applyAdv();
    } else if (want && _blinkUntil == null && !t.isBefore(_blinkNext)) {
      _blinkName = 'og${[for (var i = 0; i < 3; i++) _rnd.nextInt(256).toRadixString(16).padLeft(2, '0')].join()}';
      _blinkUntil = t.add(blinkFor);
      // nicht alle im selben takt: 50-70 s
      _blinkNext = t.add(blinkEvery + Duration(seconds: _rnd.nextInt(21) - 10));
      _applyAdv();
    }
  }

  @override
  void setSearch(bool on) {
    _search = on;
    _applyAdv();
  }

  @override
  List<BuriedSignal> get buriedNearby {
    final now = _clock();
    _signals.removeWhere((_, s) => now.difference(s.last!) > const Duration(minutes: 10));
    return _signals.values.toList()..sort((a, b) => b.rssi!.compareTo(a.rssi!));
  }

  @override
  String? buriedAdvName(String key) => rs.buriedAdvName(key: key);

  @override
  void sendFound(String key) {
    radio.sendFound(key: key, nowMs: _now);
    _own();
  }

  @override
  List<FoundReport> get founds =>
      [for (final f in radio.founds()) FoundReport(found: f.found, finder: f.finder, timeS: f.timeS)];

  @override
  int get protect => _protect;

  @override
  void setProtect(int mode) {
    _protect = mode;
    radio.setProtect(mode: mode);
    _applyAdv();
    _applyNet();
    kv.write('protect', '$mode');
    _say(tr.logProtect(tr.protectModes[mode]));
  }

  @override
  int sendMark(int kind, double lat, double lon) {
    final id = radio.sendMark(kind: kind, lat: lat, lon: lon, nowMs: _now);
    _own();
    return id;
  }

  @override
  void voteMark(int id, bool yes) {
    radio.vote(mark: id, yes: yes, nowMs: _now);
    _own();
  }

  @override
  List<MapPoint> get mapPoints => [
        for (final m in radio.marks(nowMs: _now))
          MapPoint(
              id: m.id, kind: m.kind, lat: m.lat, lon: m.lon, timeS: m.timeS, yes: m.yes, no: m.no, mine: m.mine,
              yesKnown: m.yesKnown, lastYesS: m.lastYesS),
      ];

  @override
  void markRead(int msgId) {
    radio.markRead(msgId: msgId, nowMs: _now);
    _flush();
  }

  @override
  void addContact(String key) {
    final known = _peerIndex(key);
    if (known > 0 && _contacts[known].blocked) setBlocked(known, false);
    if (known >= 0) return;
    final n = _nearby.values.where((n) => n.key == key).firstOrNull;
    if (n == null) return;
    radio.addContact(key: key);
    if (_gone.remove(key)) _saveGone();
    _contacts.add(Contact(
      index: _contacts.length,
      key: key,
      name: n.name,
      handle: n.handle,
      fingerprint: n.fingerprint,
      logoStyle: n.logoStyle,
      logoVariant: n.logoVariant,
      hops: 1,
    ));
    _say(tr.logContact(n.handle));
    _saveContacts();
    _pending.add(const MeshEv(EvKind.changed));
  }

  @override
  void setProfile(String name, int logoStyle, int logoVariant) {
    radio.setProfile(name: name, logoStyle: logoStyle, logoVariant: logoVariant);
    _contacts[0] = _contacts[0].copyWith(name: name, handle: radio.handle(), logoStyle: logoStyle, logoVariant: logoVariant);
    kv.write('profile', jsonEncode({'name': name, 'ls': logoStyle, 'lv': logoVariant}));
    _flush();
    _pending.add(const MeshEv(EvKind.changed));
  }

  @override
  void removeContact(int peer) {
    if (peer <= 0 || peer >= _contacts.length) return;
    final c = _contacts.removeAt(peer);
    for (var i = peer; i < _contacts.length; i++) {
      _contacts[i] = _contacts[i].copyWith(index: i);
    }
    // was noch auf den Store wartet, nennt Kontakte nach ihrem Platz in der Liste
    final wait = [
      for (final e in _pending)
        if (e.peer < peer)
          e
        else if (e.peer > peer)
          e.withPeer(e.peer - 1)
        else if (e.kind == EvKind.sos || e.kind == EvKind.safe)
          e.withPeer(0)
    ];
    _pending
      ..clear()
      ..addAll(wait)
      ..add(const MeshEv(EvKind.changed));
    radio.removeContact(key: c.key);
    _gone.add(c.key);
    _saveGone();
    _saveContacts();
    unawaited(persist());
  }

  @override
  void setBlocked(int peer, bool on) {
    if (peer <= 0 || peer >= _contacts.length || _contacts[peer].blocked == on) return;
    radio.setBlocked(key: _contacts[peer].key, on_: on);
    _contacts[peer] = _contacts[peer].copyWith(blocked: on);
    _saveContacts();
    _pending.add(const MeshEv(EvKind.changed));
  }

  @override
  String fileTag(String id) => radio.fileTag(name: id);

  void _saveGone() => kv.write('gone', jsonEncode([..._gone]));

  void _saveContacts() => kv.write('contacts', jsonEncode([for (final c in _contacts.skip(1)) c.toJson()]));

  /// App sichtbar / Durchhalte-Modus (siehe [setPower]).
  bool _foreground = true, _endurance = false;

  /// So oft wird geprueft, ob das WLAN noch da ist.
  Duration get wlanEvery => _endurance ? const Duration(minutes: 1) : const Duration(seconds: 10);

  @override
  void setPower({required bool foreground, required bool endurance}) {
    if (foreground == _foreground && endurance == _endurance) return;
    _foreground = foreground;
    _endurance = endurance;
    _applyAdv();
  }

  @override
  DateTime? nextDue() {
    var due = DateTime.fromMillisecondsSinceEpoch(radio.nextDue(nowMs: _now).toInt());
    void at(DateTime t) {
      if (t.isBefore(due)) due = t;
    }

    final bu = _blinkUntil;
    if (bu != null) {
      at(bu);
    } else if (_blink && _protect == Protect.quiet && !_buried) {
      at(_blinkNext);
    }
    _hold.values.forEach(at);
    if (_dirty) at(_savedAt.add(saveEvery));
    if (wlan != null) at(_wlanChecked.add(wlanEvery));
    return due;
  }

  @override
  List<MeshEv> step(int ms) {
    radio.tick(nowMs: _now);
    final t = _clock();
    _blinkStep(t);
    if (wlan != null && !t.isBefore(_wlanChecked.add(wlanEvery))) {
      _wlanChecked = t;
      refreshWlan();
    }
    final evs = radio.takeEvents();
    for (final e in evs) {
      _onRadio(e);
    }
    if (evs.isNotEmpty) _dirty = true;
    if (!_buried && _blinkUntil == null && radio.advName(nowMs: _now) != _adv) _applyAdv();
    if (radio.netIsUp() && radio.netRev() != _netRev) _netSubscribe();
    _flush(touched: false);
    if (_dirty && t.difference(_savedAt) >= saveEvery) unawaited(persist());
    final out = List.of(_pending);
    _pending.clear();
    return out;
  }

  @override
  Stats get stats => Stats(txFrames: _txFrames, txBytes: _txBytes, stored: radio.stored());

  @override
  MeshtasticTransport? get meshtastic => mt;

  @override
  Future<void> meshtasticConnect(String device) async {
    final m = mt;
    if (m == null) return;
    await kv.write('meshtastic', device);
    await m.connect(device);
  }

  @override
  List<SosInfo> get sosList => [
        for (final i in radio.sosList(nowMs: _now))
          SosInfo(
            key: i.key,
            msgId: i.msgId,
            mine: i.mine,
            lat: i.lat,
            lon: i.lon,
            accM: i.accM,
            code: i.code,
            battery: i.battery,
            timeS: i.timeS,
            firstS: i.firstS,
            count: i.count,
            hops: i.hops,
            heard: i.heard,
            endedS: i.endedS,
            coming: [
              for (final c in i.coming)
                SosHelper(key: c.helper, name: c.name, etaMin: c.etaMin, timeS: c.timeS, lat: c.lat, lon: c.lon),
            ],
          ),
      ];

  @override
  void sendComing(String sosKey, int etaMin, {({double lat, double lon})? at}) {
    radio.sendComing(sosKey: sosKey, etaMin: etaMin.clamp(0, 255), lat: at?.lat, lon: at?.lon, nowMs: _now);
    _own();
  }

  @override
  int sosContact(String sosKey) {
    final i = _peerIndex(sosKey);
    if (i > 0) return i;
    try {
      radio.sosContact(key: sosKey);
    } catch (_) {
      return -1;
    }
    return _addSosContact(sosKey, sosKey);
  }

  /// Vorlaeufigen Kontakt anlegen (Name unbekannt, Logo aus dem Schluessel).
  int _addSosContact(String key, String sosKey) => _addUnseen(_byKey(key, sosKey: sosKey));

  Contact _byKey(String key, {String sosKey = '', bool viaLink = false}) => Contact(
        index: _contacts.length,
        key: key,
        name: '',
        handle: rs.keyHandle(key: key, name: tr.unknown),
        fingerprint: rs.keyFingerprint(key: key),
        logoStyle: int.parse(key.substring(0, 2), radix: 16) % 12,
        logoVariant: int.parse(key.substring(2, 5), radix: 16),
        hops: 1,
        sosKey: sosKey,
        viaLink: viaLink,
      );

  /// Kontakt eintragen, der nicht in der Naehe ist; der Kern kennt ihn schon.
  int _addUnseen(Contact c) {
    if (_gone.remove(c.key)) _saveGone();
    _contacts.add(c);
    _say(tr.logContact(c.handle));
    _saveContacts();
    _pending.add(const MeshEv(EvKind.changed));
    return c.index;
  }

  /// Name und Logo, mit denen sich jemand ueber meinen Link vorgestellt hat.
  void _hello(int i, String name, int logoStyle, int logoVariant) {
    _contacts[i] = _contacts[i].copyWith(
        name: name, handle: rs.keyHandle(key: _contacts[i].key, name: name), logoStyle: logoStyle % 12, logoVariant: logoVariant);
    _saveContacts();
    _pending.add(const MeshEv(EvKind.changed));
  }

  @override
  void keepContact(int peer) {
    if (peer <= 0 || peer >= _contacts.length || !(_contacts[peer].fromSos || _contacts[peer].viaLink)) return;
    _contacts[peer] = _contacts[peer].copyWith(sosKey: '', viaLink: false);
    _saveContacts();
    _pending.add(const MeshEv(EvKind.changed));
  }

  @override
  Future<void> meshtasticForget() async {
    await kv.write('meshtastic', '');
    await mt?.disconnectDevice();
  }

  /// Verschluesseltes Abbild des Kerns unter 'state' sichern. Schreibvorgaenge
  /// laufen nacheinander; ein voller Speicher (Browser) ist kein Absturz.
  @override
  Future<void> persist() {
    _dirty = false;
    _savedAt = _clock();
    // Bluetooth-Verkehr allein (Begruessung, Abgleich) aendert nichts: dann nicht schreiben
    final raw = _again ? radio.saveState(nowMs: _now) : radio.saveStateIfChanged(nowMs: _now);
    if (raw == null) return _saving;
    _again = false;
    final data = base64Encode(raw);
    final seen = _netSeen;
    return _saving = _saving.then((_) async {
      try {
        await kv.write('state', data);
        if (seen > 0) await kv.write('netSeen', '$seen');
      } catch (e) {
        _again = true;
        _say('state: $e');
      }
    });
  }

  @override
  Future<void> dispose() async {
    await _saving;
    await _mtSub?.cancel();
    await _linkSub?.cancel();
    await net?.stop();
    await _sub?.cancel();
    await ble.stop();
    if (ble case final MultiTransport m) await m.dispose();
  }

  /// Eigene WLAN-Adressen neu lesen (das Netz kann wechseln).
  Future<void> refreshWlan() async {
    final a = await wlan?.addresses() ?? const <String>[];
    if (a.join() != _wlanAddr.join()) {
      _wlanAddr = a;
      _pending.add(const MeshEv(EvKind.changed));
    }
  }

  @override
  List<String> get wlanAddresses => _wlanAddr;

  @override
  List<String> get lanHosts => {
        for (final d in _linkDevice.values)
          if (d.startsWith(WlanTransport.prefix)) WlanTransport.parseAddress(d.substring(WlanTransport.prefix.length)).$1
      }.toList();

  @override
  Future<bool> wlanConnect(String address) async {
    final w = wlan;
    if (w == null || address.trim().isEmpty) return false;
    final (h, p) = WlanTransport.parseAddress(address);
    _say(tr.logWifiConnecting('$h:$p'));
    try {
      await w.connect('${WlanTransport.prefix}$h:$p');
      return true;
    } catch (_) {
      _say(tr.logWifiUnreachable('$h:$p'));
      return false;
    }
  }

  // -------------------------------------------------------------- Rust -> App

  /// Beide Verbindungen laufen ueber Bluetooth oder beide ueber WLAN.
  static bool _sameWay(int a, int b) => WlanTransport.isLink(a) == WlanTransport.isLink(b);

  static bool _isBleDevice(String d) => !d.startsWith(WlanTransport.prefix) && !d.startsWith(WlanTransport.directPrefix);

  /// Verbindung zu einem LoRa-Modul (dort gehen Foto und Sprache nicht weiter).
  bool _isModule(int link) => _nearby[link]?.module ?? false;

  void _onRadio(rs.RadioEvent e) {
    switch (e.kind) {
      case rs.RadioEventKind.neighbor:
        // doppelt verbunden (beide haben sich gefunden, oder derselbe unter neuem Namen):
        // habe ich beide aufgebaut, geht die neue; sonst trennt, wer den groesseren
        // Schluessel hat, seine eigene
        final twin = _nearby.values.where((n) => n.link != e.link && n.key == e.key && _sameWay(n.link, e.link)).firstOrNull;
        if (twin != null) {
          final a = _centralLinks.contains(e.link), b = _centralLinks.contains(twin.link);
          final drop = a && b
              ? e.link
              : a != b && _contacts.first.key.compareTo(e.key) > 0
                  ? (a ? e.link : twin.link)
                  : null;
          if (drop != null) {
            final dev = _linkDevice[drop];
            if (dev != null) {
              _same[dev] = e.key;
              if (_same.length > 200) _same.remove(_same.keys.first);
            }
            ble.disconnect(drop).catchError((Object _) {});
          }
        }
        _nearby[e.link] = Nearby(
          link: e.link,
          key: e.key,
          name: e.name,
          handle: e.handle,
          fingerprint: e.fingerprint,
          logoStyle: e.logoStyle,
          logoVariant: e.logoVariant,
          rssi: _nearby[e.link]?.rssi ?? -70,
          rate: _nearby[e.link]?.rate ?? 0,
          lora: _nearby[e.link]?.lora,
          trust: e.trust,
        );
        // Profil eines Kontakts aktualisieren (Name/Logo per HELLO), aber nur, wenn
        // sich die Gegenseite mit seinem Schluessel ausgewiesen hat
        final i = _peerIndex(e.key);
        if (i > 0 && e.trust == 0) {
          _contacts[i] = _contacts[i].copyWith(
              name: e.name, handle: e.handle, logoStyle: e.logoStyle, logoVariant: e.logoVariant, hops: 1);
          _saveContacts();
        }
        _say(tr.logHello(e.handle));
        // Browser-Gast, der die Seite von diesem Handy hat: gleich als Kontakt (der Gast macht es auch so)
        if (i <= 0 && !_gone.contains(e.key) && (_linkDevice[e.link]?.startsWith(WlanTransport.guestPrefix) ?? false)) addContact(e.key);
        // verbunden mit einem Verschuetteten: Schluessel und Name zum Signal
        final sig = _signals[_devAdv[_linkDevice[e.link]]];
        if (sig != null) {
          sig.key = e.key;
          sig.name = e.handle;
        }
        _pending.add(const MeshEv(EvKind.changed));
      case rs.RadioEventKind.neighborGone:
        _nearby.remove(e.link);
        _pending.add(const MeshEv(EvKind.changed));
      case rs.RadioEventKind.message:
        final i = _peerIndex(e.key);
        if (i <= 0) return;
        if (_contacts[i].hops != e.hops) {
          _contacts[i] = _contacts[i].copyWith(hops: e.hops);
          _saveContacts();
        }
        if (e.payload case final p? when p.kind == PayloadKind.hello) return _hello(i, p.text, p.choice, p.num);
        _pending.add(MeshEv(EvKind.message,
            peer: i,
            msgId: e.msgId,
            text: e.text,
            hops: e.hops,
            attach: fromPayload(e.payload),
            wrap: wrapOf(e.payload),
            timer: _timer(e.payload)));
      case rs.RadioEventKind.sos:
        final i = _peerIndex(e.key);
        _say(tr.logSos(i > 0 ? _contacts[i].handle : e.key.substring(0, 8)));
        _pending.add(MeshEv(EvKind.sos, peer: i > 0 ? i : 0, msgId: e.msgId, hops: e.hops, attach: fromPayload(e.payload)));
      case rs.RadioEventKind.safe:
        final i = _peerIndex(e.key);
        _pending.add(MeshEv(EvKind.safe, peer: i > 0 ? i : 0, msgId: e.msgId, hops: e.hops, attach: fromPayload(e.payload)));
      case rs.RadioEventKind.seek:
        _pending.add(MeshEv(EvKind.seek, msgId: e.msgId, hops: e.hops, attach: fromPayload(e.payload)));
      case rs.RadioEventKind.found:
        _say(tr.logFound(e.key.substring(0, 8), e.text.substring(0, 8)));
        _pending.add(MeshEv(EvKind.found, msgId: e.msgId, hops: e.hops));
      case rs.RadioEventKind.map:
        _pending.add(MeshEv(EvKind.map, msgId: e.msgId, hops: e.hops));
      case rs.RadioEventKind.delivered:
        _pending.add(MeshEv(EvKind.delivered, msgId: e.msgId));
      case rs.RadioEventKind.read:
        _pending.add(MeshEv(EvKind.read, msgId: e.msgId));
      case rs.RadioEventKind.handed:
        _pending.add(MeshEv(EvKind.handed, msgId: e.msgId, module: _isModule(e.link)));
      case rs.RadioEventKind.sosHelp:
        _pending.add(MeshEv(EvKind.sosHelp, msgId: e.msgId, hops: e.hops));
      case rs.RadioEventKind.sosContact:
        // Antwort auf meinen Notruf von einem Unbekannten: gehoert zu meinem Notruf
        if (_peerIndex(e.key) < 0) _addSosContact(e.key, _contacts.first.key);
      case rs.RadioEventKind.loraStatus:
        final n = _nearby[e.link];
        if (n != null) {
          _nearby[e.link] = n.withLora(LoraState.packed(e.msgId));
          _pending.add(const MeshEv(EvKind.changed));
        }
      case rs.RadioEventKind.groupMessage:
        _pending.add(MeshEv(EvKind.message,
            group: e.group,
            from: e.key,
            msgId: e.msgId,
            text: e.text,
            hops: e.hops,
            timeS: e.timeS.toInt(),
            attach: fromPayload(e.payload),
            wrap: wrapOf(e.payload),
            timer: _timer(e.payload)));
      case rs.RadioEventKind.groupRenumbered:
        _pending.add(MeshEv(EvKind.renumbered, group: e.group, msgId: e.msgId, hops: e.timeS.toInt()));
      case rs.RadioEventKind.linkContact:
        if (_peerIndex(e.key) < 0) {
          final i = _addUnseen(_byKey(e.key, viaLink: true));
          _pending.add(MeshEv(EvKind.linked, peer: i));
        }
      case rs.RadioEventKind.groupChanged:
        _pending.add(MeshEv(EvKind.group, group: e.group));
      case rs.RadioEventKind.groupRemoved:
        final i = _peerIndex(e.key);
        _say(tr.logGroupRemoved(i > 0 ? _contacts[i].handle : e.key.substring(0, 8)));
        _pending.add(MeshEv(EvKind.groupRemoved, group: e.group, from: e.key));
      case rs.RadioEventKind.linkRate:
        final n = _nearby[e.link];
        if (n != null) {
          _nearby[e.link] = n.withRate(e.msgId);
          _pending.add(const MeshEv(EvKind.changed));
        }
    }
  }

  static int? _timer(Payload? p) => p?.kind == PayloadKind.timer ? p!.ttl ?? 0 : null;

  /// Nach einer eigenen Nachricht: raus damit und sofort sichern.
  void _own() {
    _flush();
    unawaited(persist());
  }

  /// Gesammelte Rahmen an die Verbindungen geben. `touched`: der Aufruf kam
  /// von einer Aktion (senden, lesen, abstimmen ...), der Zustand hat sich
  /// also geaendert.
  void _flush({bool touched = true}) {
    if (touched) _dirty = true;
    final now = _clock();
    _hold.removeWhere((_, t) => !now.isBefore(t));
    final all = [..._held, ...radio.takeChunks()];
    _held.clear();
    for (final c in all) {
      if (_hold.containsKey(c.link)) {
        _held.add(c);
        continue;
      }
      _txFrames++;
      _txBytes += c.data.length;
      ble.send(c.link, c.data);
    }
    final n = net;
    if (n != null && radio.netIsUp()) {
      for (final m in radio.netTake(nowS: BigInt.from(now.millisecondsSinceEpoch ~/ 1000))) {
        n.publish(m);
      }
    }
  }

  // ---------------------------------------------------------- Internet (14b)

  @override
  bool get netOn => _netOn;

  @override
  void setNetOn(bool on) {
    _netOn = on;
    kv.write('net', on ? '1' : '0');
    _applyNet();
  }

  @override
  bool get netMobile => _netMobile;

  @override
  void setNetMobile(bool on) {
    _netMobile = on;
    kv.write('netMobile', on ? '1' : '0');
    _applyBulk();
  }

  @override
  ({int up, int total})? get netState {
    final n = net;
    return n == null ? null : (up: n.up, total: n.total);
  }

  @override
  List<(String, RelayState)> get relays => net?.relays ?? const [];

  @override
  void setArea(double lat, double lon) {
    radio.netArea(lat: lat, lon: lon);
    if (radio.netIsUp()) _netSubscribe();
  }

  /// Relays verbinden oder trennen: an nur, wenn eingeschaltet und kein Schutzmodus.
  void _applyNet() {
    final n = net;
    if (n == null) return;
    final want = _netOn && _protect == Protect.normal;
    if (want && !n.running) {
      _applyBulk();
      n.start();
      _say(tr.logNetOn);
    } else if (!want && n.running) {
      radio.netDown();
      unawaited(n.stop());
      _say(tr.logNetOff);
    }
    _pending.add(const MeshEv(EvKind.changed));
  }

  /// Fotos und Sprache: im WLAN immer, ueber Mobilfunk nur wenn erlaubt.
  void _applyBulk() => radio.netBulk(on_: _netLink != NetLink.mobile || _netMobile);

  void _onNetLink(NetLink l) {
    final was = _netLink;
    _netLink = l;
    _applyBulk();
    if (was == NetLink.none && l != NetLink.none) net?.kick();
  }

  void _onNetChange() {
    final n = net!;
    if (n.up > 0 && n.running) {
      if (!radio.netIsUp()) {
        radio.netUp(nowMs: _now);
        _netSubscribe();
      }
    } else if (radio.netIsUp()) {
      radio.netDown();
    }
    _say(tr.logNet(n.up, n.total));
    _pending.add(const MeshEv(EvKind.changed));
    _flush(touched: false);
    onWake?.call();
  }

  /// Abo bei den Relays: je Kontakt und Gruppe eine Marke, die meiner Nachbarn
  /// ohne Internet und das Gebiet. Ab dem letzten Empfang, fuer neue Marken einen
  /// Tag zurueck (so lange halten die Relays die Ereignisse).
  void _netSubscribe() {
    final nowS = _clock().millisecondsSinceEpoch ~/ 1000;
    final since = math.max(nowS - 86400, _netSeen - 600);
    final tags = radio.netTags(nowMs: _now);
    _netRev = radio.netRev();
    net?.subscribe(tags, since, nowS - 86400);
  }

  void _onNetEvent(String content, String reply, int createdS) {
    if (createdS > _netSeen) _netSeen = createdS;
    radio.netReceive(content: content, reply: reply, nowMs: _now);
    _dirty = true;
    for (final e in radio.takeEvents()) {
      _onRadio(e);
    }
    _flush(touched: false);
    onWake?.call();
  }

  // --------------------------------------------------------------- BLE -> App

  /// Daten oder Zustand vom Funk: verarbeiten und den Store wecken (er schlaeft sonst bis [nextDue]).
  void _onBle(BleEvent e) {
    _onBleEvent(e);
    onWake?.call();
  }

  void _onBleEvent(BleEvent e) {
    switch (e) {
      case BleStateChanged(:final state):
        _state = state;
        _say('bluetooth: ${state.name}');
        _pending.add(const MeshEv(EvKind.changed));
      case BleFound(:final device, :final name, :final rssi):
        // Verschuettete: Signal immer mitschreiben, auch wenn schon verbunden
        if (name != null && isBuriedAdv(name)) {
          _devAdv[device] = name;
          _signals.putIfAbsent(name, () => BuriedSignal(name)).add(_clock(), rssi);
          if (_search) _pending.add(const MeshEv(EvKind.changed));
        }
        if (_linkDevice.containsValue(device)) return;
        // schon verbunden, nur unter anderem Namen
        final same = _same[device];
        if (same != null && _nearby.values.any((n) => n.key == same && WlanTransport.isLink(n.link) == !_isBleDevice(device))) return;
        // iPhone im Hintergrund wirbt ohne Namen: trotzdem verbinden (seltener);
        // wer wer ist, sagt danach das HELLO, doppelte Verbindungen fallen weg
        if (name != null && !radio.shouldConnect(peerAdvName: name)) return;
        final last = _attempt[device];
        final now = _clock();
        if (last != null && now.difference(last).inSeconds < (name == null ? 30 : 8)) return;
        _attempt[device] = now;
        // Verschuettete werben in Grossbuchstaben (og-core link::adv_name_buried)
        _say(name == null
            ? tr.logConnecting(device.length > 8 ? device.substring(0, 8) : device)
            : isBuriedAdv(name)
                ? tr.logBuriedSeen(name, rssi)
                : tr.logConnecting(name));
        ble.connect(device).catchError((Object _) {});
      case BleLinkUp(:final link, :final chunk, :final device, :final central):
        _up.add(link);
        if (central) _centralLinks.add(link);
        if (device != null) _linkDevice[link] = device;
        // Wer angenommen hat (Peripheral), wartet kurz: die Gegenseite meldet die
        // Verbindung oft erst nach der ersten Benachrichtigung.
        if (!central) _hold[link] = _clock().add(const Duration(milliseconds: 400));
        radio.linkUp(link: link, chunk: chunk, shared: MeshtasticTransport.isLink(link), nowMs: _now);
        _say(tr.logLink(link, central, chunk));
        _pending.add(const MeshEv(EvKind.changed));
        _flush();
      case BleLinkDown(:final link):
        _up.remove(link);
        _centralLinks.remove(link);
        _linkDevice.remove(link);
        _hold.remove(link);
        _held.removeWhere((c) => c.link == link);
        radio.linkDown(link: link);
        _say(tr.logLinkDown(link));
        _pending.add(const MeshEv(EvKind.changed));
      case BleData(:final link, :final data):
        radio.onChunk(link: link, data: data, nowMs: _now);
        _dirty = true;
      case BleRssi(:final link, :final rssi):
        radio.setRssi(link: link, rssi: rssi);
        _signals[_devAdv[_linkDevice[link]]]?.add(_clock(), rssi);
        final n = _nearby[link];
        if (n != null) {
          _nearby[link] = n.withRssi(rssi);
          _pending.add(const MeshEv(EvKind.changed));
        }
      case BleLog(:final text):
        _say(text);
    }
  }
}

/// Zwei (oder mehr) Geraete im Speicher verbunden, ohne Funk. Fuer Tests.
class LoopbackAir {
  final _devices = <_LoopBle>[];

  /// Signalstaerke zwischen zwei Geraeten (Kennungen `dev0`, `dev1` ...), sonst -60 dBm.
  int Function(String from, String to)? rssiOf;
  int _nextLink = 1;

  BleTransport device() {
    final d = _LoopBle(this, 'dev${_devices.length}');
    _devices.add(d);
    return d;
  }

  final _apart = <(String, String)>{};

  /// Alle sehen alle (Werbung), ausser getrennte Paare.
  void announceAll() {
    for (final a in _devices) {
      for (final b in _devices) {
        if (a != b && a.running && b.running && !b.hidden && !_apart.contains((a.id, b.id))) {
          a.ctl.add(BleFound(b.id, b.name, rssiOf?.call(a.id, b.id) ?? -60));
        }
      }
    }
  }

  /// Zwei Handys ausser Reichweite bringen.
  void separate(LiveBackend a, LiveBackend b) {
    final x = a.ble as _LoopBle, y = b.ble as _LoopBle;
    _apart
      ..add((x.id, y.id))
      ..add((y.id, x.id));
    disconnect(x, y);
  }

  void _connect(_LoopBle from, String toId) {
    final to = _devices.firstWhere((d) => d.id == toId);
    final la = _nextLink++, lb = _nextLink++;
    from.peers[la] = (to, lb);
    to.peers[lb] = (from, la);
    to.ctl.add(BleLinkUp(lb, 182));
    from.ctl.add(BleLinkUp(la, 182, device: toId, central: true));
  }

  void disconnect(BleTransport a, BleTransport b) {
    final x = a as _LoopBle, y = b as _LoopBle;
    for (final e in x.peers.entries.where((e) => e.value.$1 == y).toList()) {
      x.peers.remove(e.key);
      y.peers.remove(e.value.$2);
      x.ctl.add(BleLinkDown(e.key));
      y.ctl.add(BleLinkDown(e.value.$2));
    }
  }
}

class _LoopBle implements BleTransport {
  _LoopBle(this.air, this.id);
  final LoopbackAir air;
  final String id;
  final ctl = StreamController<BleEvent>.broadcast();
  final peers = <int, (_LoopBle, int)>{};
  String? name;
  bool running = false, lowPower = false, hidden = false, fast = false, balanced = false;

  @override
  Stream<BleEvent> get events => ctl.stream;

  @override
  Future<void> start(String name) async {
    this.name = name;
    running = true;
    ctl.add(const BleStateChanged(BleState.on));
  }

  @override
  Future<void> advertise(String name, {bool lowPower = false, bool hidden = false, bool fast = false, bool balanced = false}) async {
    this.name = name;
    this.lowPower = lowPower;
    this.hidden = hidden;
    this.fast = fast;
    this.balanced = balanced;
  }

  @override
  Future<void> stop() async => running = false;

  @override
  Future<void> connect(String device) async => air._connect(this, device);

  @override
  Future<void> disconnect(int link) async {
    // nur diese eine Verbindung, eine zweite zum selben Geraet bleibt
    final p = peers.remove(link);
    if (p == null) return;
    p.$1.peers.remove(p.$2);
    ctl.add(BleLinkDown(link));
    p.$1.ctl.add(BleLinkDown(p.$2));
  }

  @override
  Future<void> send(int link, Uint8List data) async {
    final p = peers[link];
    if (p != null) p.$1.ctl.add(BleData(p.$2, Uint8List.fromList(data)));
  }
}
