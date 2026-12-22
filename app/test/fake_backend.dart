// Ersatz-Backend nur fuer Tests und Screenshots: feste Kontakte, feste Zeiten,
// keine Funkverbindung. Wird nicht mit der App ausgeliefert.
import 'package:offgrid/backend/backend.dart';
import 'package:offgrid/net/relays.dart';

/// Ersatz ohne Rust: gleiche Abfolge (unterwegs -> zugestellt -> gelesen -> Antwort),
/// feste Zeiten, Groessen grob geschaetzt (Faktor 0.4 wie og-pack im Mittel).
class FakeBackend extends Backend {
  int _now = 0, _id = 0x100, _rid = 0x8000, _frames = 0;
  final _todo = <(int, MeshEv)>[];

  @override
  final contacts = [..._people];

  @override
  void removeContact(int peer) {
    contacts.removeAt(peer);
    for (var i = peer; i < contacts.length; i++) {
      contacts[i] = contacts[i].copyWith(index: i);
    }
  }

  @override
  void setBlocked(int peer, bool on) => contacts[peer] = contacts[peer].copyWith(blocked: on);

  static const _people = [
    Contact(index: 0, name: 'ich', handle: 'ich#5a21', fingerprint: '5a21 77c0 19de 04b2', logoStyle: 0, logoVariant: 0xa21, hops: 0),
    Contact(index: 1, name: 'ben', handle: 'ben#b31c', fingerprint: 'b31c 0e4a 92f1 6d03', logoStyle: 8, logoVariant: 0x31c, hops: 1),
    Contact(index: 2, name: 'anna', handle: 'anna#9b6e', fingerprint: '9b6e 4c1a e7d2 3b90', logoStyle: 6, logoVariant: 0xb6e, hops: 2),
    Contact(index: 3, name: 'cara', handle: 'cara#2e77', fingerprint: '2e77 a0b9 15c4 8f2e', logoStyle: 7, logoVariant: 0xe77, hops: 1),
    Contact(index: 4, name: 'camp', handle: 'camp#5a21', fingerprint: '5a21 d3e8 6b07 c4a1', logoStyle: 11, logoVariant: 0xa21, hops: 2),
  ];

  @override
  String get engine => 'fake';

  /// Fuer Tests: was dem Funk fehlt, ob jemand in Reichweite ist, wie oft "beheben".
  RadioIssue? issue;
  bool link = true;

  /// false: Nachrichten kommen nie an (keine Quittung, keine Antwort).
  bool deliver = true;
  int fixes = 0;

  @override
  RadioIssue? get radioIssue => issue;

  /// Fuer Tests: Geraete in Reichweite.
  List<Nearby> around = const [];

  @override
  List<Nearby> get nearby => around;

  @override
  bool get connected => link;

  @override
  Future<void> fixRadio() async => fixes++;

  /// Funk-Zustand aendern und (wie der echte Kern) eine Aenderung melden.
  void setRadio({RadioIssue? issue, required bool link}) {
    this.issue = issue;
    this.link = link;
    _todo.add((_now, const MeshEv(EvKind.changed)));
  }

  @override
  int packedSize(String text) => text.isEmpty ? 0 : (text.length * .4).ceil() + 1;

  int _queue(int peer, MeshEv? reply) {
    final id = ++_id;
    final hops = contacts[peer].hops;
    _frames += hops;
    if (link) _todo.add((_now + 100, MeshEv(EvKind.handed, msgId: id)));
    if (!deliver) return id;
    _todo
      ..add((_now + 400 * hops, MeshEv(EvKind.delivered, peer: peer, msgId: id)))
      ..add((_now + 1500, MeshEv(EvKind.typing, peer: peer)))
      ..add((_now + 2000, MeshEv(EvKind.read, peer: peer, msgId: id)));
    if (reply != null) _todo.add((_now + 3500, reply));
    return id;
  }

  @override
  Sent sendText(int peer, String text, {Extra wrap = const Extra()}) {
    wraps.add(wrap);
    final id = _queue(peer, MeshEv(EvKind.message, peer: peer, msgId: ++_rid, text: 'ok, verstanden', hops: contacts[peer].hops));
    final p = packedSize(text);
    return Sent(msgId: id, textBytes: text.length, packedBytes: p, wireBytes: 28 + 2 + p);
  }

  @override
  Sent sendAttach(int peer, Attach a, {Extra wrap = const Extra()}) {
    wraps.add(wrap);
    attached.add((peer, '', a));
    final hops = contacts[peer].hops;
    final reply = switch (a.kind) {
      AttachKind.poll => MeshEv(EvKind.message, peer: peer, msgId: ++_rid, hops: hops, attach: Attach.vote(a.num, peer % a.options.length)),
      AttachKind.vote => null,
      AttachKind.live => a.choice == 0 && a.mode == 0 && knowsLive
          ? MeshEv(EvKind.message, peer: peer, msgId: ++_rid, hops: hops, attach: Attach(AttachKind.live, num: a.num, choice: 2))
          : null,
      AttachKind.phrases => MeshEv(EvKind.message, peer: peer, msgId: ++_rid, hops: hops, attach: Attach.phrases(const [(82, null)])),
      _ => MeshEv(EvKind.message, peer: peer, msgId: ++_rid, text: 'ok, verstanden', hops: hops),
    };
    final id = _queue(peer, reply);
    final bytes = switch (a.kind) {
      AttachKind.image => 4 + a.data.length,
      AttachKind.voice => 1 + a.data.length,
      AttachKind.poll => 4 + packedSize([a.text, ...a.options].join(' ')),
      AttachKind.phrases => phraseBytes(a.phrases),
      _ => 12,
    };
    return Sent(msgId: id, textBytes: 0, packedBytes: bytes, wireBytes: 29 + bytes);
  }

  /// Gesendete Inhalte: Kontakt oder Gruppe.
  final attached = <(int, String, Attach)>[];

  /// false: der andere hat eine Version ohne geteilten Standort.
  bool knowsLive = true;

  /// Zusatz (Antwort, selbst loeschen) der gesendeten Nachrichten.
  final wraps = <Extra>[];

  @override
  Sent sendTimer(int peer, int minutes) => Sent(msgId: _queue(peer, null), textBytes: 0, packedBytes: 5, wireBytes: 33);

  /// Abgebrochene Nachrichten.
  final cancelled = <int>[];

  @override
  void cancel(int msgId) => cancelled.add(msgId);

  // Kontakt-Link: Karten im Klartext `name-schluessel`
  int _invite = 1;

  @override
  String myCard({bool renew = false}) {
    if (renew) _invite++;
    return 'AVohd8AZ3gSyb3hKq0c1QmZ0ZXN0ZXN0ZXN0ZXN0ZXN0ZXN0ZXN0ZXN0ZXN0ZXN0ZXN0ZXN0ICAgICAgaWNo$_invite';
  }

  @override
  LinkCard? readCard(String text) {
    final m = RegExp(r'#([a-z]+)-([0-9a-f]{4})').firstMatch(text);
    if (m == null) return null;
    final (n, k) = (m[1]!, m[2]!);
    return LinkCard(key: k, name: n, handle: '$n#$k', fingerprint: '$k 41d0 8e55 c0a7', logoStyle: 3, logoVariant: 0x3a7, code: '$n-$k');
  }

  @override
  int linkContact(LinkCard c) {
    final i = contacts.length;
    contacts.add(
      Contact(
        index: i,
        key: c.key,
        name: c.name,
        handle: c.handle,
        fingerprint: c.fingerprint,
        logoStyle: c.logoStyle,
        logoVariant: c.logoVariant,
        hops: 1,
      ),
    );
    linkWaiting.add(c.key);
    return i;
  }

  @override
  final linkWaiting = <String>{};

  @override
  int sendSos(double lat, double lon, double accM, int code, {int? battery}) {
    sosSent.add((lat: lat, lon: lon, battery: battery));
    return ++_id;
  }

  /// Gesendete Notrufe (fuer Tests).
  final sosSent = <({double lat, double lon, int? battery})>[];

  /// Notrufe aus "dem Kern" (fuer Tests und Vorschau, von aussen gefuellt).
  final sosInfos = <SosInfo>[];

  @override
  List<SosInfo> get sosList => sosInfos;

  /// Gesendete "ich komme" (Schluessel, Minuten).
  final comings = <(String, int)>[];

  @override
  void sendComing(String sosKey, int etaMin, {({double lat, double lon})? at}) => comings.add((sosKey, etaMin));

  /// Zuletzt gesetzter Verschuettet-Modus (fuer Tests).
  bool buried = false;

  @override
  void setBuried(bool on) => buried = on;

  /// Suchmodus an? (fuer Tests)
  bool searching = false;

  @override
  void setSearch(bool on) => searching = on;

  /// Signale fuer Tests und Vorschau, von aussen gefuellt.
  final signals = <BuriedSignal>[];

  @override
  List<BuriedSignal> get buriedNearby => [...signals]..sort((a, b) => (b.rssi ?? -999).compareTo(a.rssi ?? -999));

  @override
  String? buriedAdvName(String key) => key.length < 6 ? null : 'OG${key.substring(0, 6).toUpperCase()}';

  final _founds = <FoundReport>[];

  @override
  void sendFound(String key) {
    if (_founds.any((f) => f.found == key)) return;
    _founds.insert(0, FoundReport(found: key, finder: 'me', timeS: _t0 + _now ~/ 1000));
    _frames++;
  }

  @override
  List<FoundReport> get founds => List.unmodifiable(_founds);

  int _protect = Protect.normal;

  @override
  int get protect => _protect;

  @override
  void setProtect(int mode) => _protect = mode;

  // Internet-Weg: 3 von 5 Relays verbunden
  bool _net = true, _netMobile = true;

  @override
  bool get netOn => _net;

  @override
  void setNetOn(bool on) => _net = on;

  @override
  bool get netMobile => _netMobile;

  @override
  void setNetMobile(bool on) => _netMobile = on;

  @override
  bool get online => _net && _protect == Protect.normal;

  @override
  ({int up, int total})? get netState => (up: _net ? 3 : 0, total: 5);

  @override
  List<(String, RelayState)> get relays => [
    for (final (i, u) in defaultRelays.indexed)
      (
        u,
        !_net
            ? RelayState.off
            : i < 3
            ? RelayState.up
            : RelayState.failed,
      ),
  ];

  bool _blink = false;

  @override
  bool get quietBlink => _blink;

  @override
  void setQuietBlink(bool on) => _blink = on;

  final _points = <MapPoint>[
    const MapPoint(id: 0x51, kind: MarkKinds.water, lat: 50.1150, lon: 8.6950, timeS: _t0 - 5400, yes: 4, lastYesS: _t0 - 1200),
    const MapPoint(id: 0x52, kind: MarkKinds.flood, lat: 50.1040, lon: 8.6720, timeS: _t0 - 3000, yes: 2),
    const MapPoint(id: 0x53, kind: MarkKinds.meeting, lat: 50.1185, lon: 8.6790, timeS: _t0 - 7200, yes: 7, no: 1, yesKnown: 2),
    const MapPoint(id: 0x54, kind: MarkKinds.blocked, lat: 50.1090, lon: 8.6880, timeS: _t0 - 60000, yes: 1, no: 3),
  ];

  @override
  List<MapPoint> get mapPoints => List.unmodifiable(_points);

  @override
  int sendMark(int kind, double lat, double lon) {
    final id = 0x100 + _points.length;
    _points.insert(0, MapPoint(id: id, kind: kind, lat: lat, lon: lon, timeS: _t0 + _now ~/ 1000, mine: 1));
    _frames++;
    return id;
  }

  @override
  void voteMark(int id, bool yes) {
    final i = _points.indexWhere((p) => p.id == id);
    if (i < 0) return;
    final p = _points[i];
    var (y, n) = (p.yes, p.no);
    if (p.mine == 1) y--;
    if (p.mine == 0) n--;
    if (yes) {
      y++;
    } else {
      n++;
    }
    _points[i] = MapPoint(
      id: p.id,
      kind: p.kind,
      lat: p.lat,
      lon: p.lon,
      timeS: p.timeS,
      yes: y,
      no: n,
      yesKnown: p.yesKnown,
      mine: yes ? 1 : 0,
      lastYesS: yes ? _t0 + _now ~/ 1000 : p.lastYesS,
    );
    _frames++;
  }

  // wie im Demo-Mesh: anna ist sicher (2 personen), camp nordtor ist eine unterkunft
  final _safes = <Attach>[
    const Attach(AttachKind.safe, text: 'camp nordtor', num: 2, choice: 14, timeS: _t0 - 900, key: 'c4a1d3e8'),
    const Attach(AttachKind.safe, text: 'anna', num: 0, choice: 2, timeS: _t0 - 1800, key: '9b6e4c1a'),
  ];

  /// 2026-12-07 12:40 UTC (Uhr der Tests)
  static const _t0 = 1796647200;

  /// Alltag: keine Sicherheitsmeldungen im Netz (keine Lage in der Chatliste).
  bool calm = false;

  @override
  List<Attach> get safes => calm ? const [] : List.unmodifiable(_safes);

  @override
  int sendSafe(int status, int people, String name, {({double lat, double lon})? at}) {
    _safes
      ..removeWhere((a) => a.key == 'me')
      ..insert(
        0,
        Attach(
          AttachKind.safe,
          text: name,
          num: status,
          choice: people,
          lat: at?.lat ?? 0,
          lon: at?.lon ?? 0,
          accM: at == null ? 0 : 1000,
          timeS: _t0 + _now ~/ 1000,
          key: 'me',
        ),
      );
    _frames++;
    return ++_id;
  }

  @override
  int sendSeek(String query) {
    final q = query.trim().toLowerCase();
    if (q.length < 2) throw ArgumentError('suche');
    _frames++;
    // passende Meldungen kommen als Antwort zurueck
    for (final a in _safes) {
      if (a.key != 'me' && a.text.toLowerCase().contains(q)) {
        final peer = contacts.indexWhere((c) => c.name == a.text);
        _todo.add((_now + 1200, MeshEv(EvKind.safe, peer: peer < 0 ? 0 : peer, msgId: ++_rid, hops: 2, attach: a)));
      }
    }
    return ++_id;
  }

  /// Ereignis von aussen einspeisen (Tests, Vorschau).
  void inject(MeshEv e, {int afterMs = 0}) => _todo.add((_now + afterMs, e));

  @override
  void markRead(int msgId) {}

  // ---------------------------------------------------------------- gruppen
  // Mitglieder quittieren: nach 0,4 s haben es alle, nach 2 s hat das erste gelesen.

  final _groups = <GroupInfo>[];
  final _gReceipts = <(String, int), List<GroupReceipt>>{};
  final _gSeq = <String, int>{};
  final _later = <(int, void Function())>[];
  int _gid = 0;

  /// Gelesen-Meldungen (Gruppe, Absender, bis Nummer), fuer Tests.
  final groupReads = <(String, String, int)>[];

  /// Ich (Schluessel leer wie [contacts].first) oder Kontakt i als Mitglied.
  GroupMember member(int i, {bool admin = false}) {
    final c = contacts[i];
    return GroupMember(
      key: i == 0 ? '' : 'k$i',
      name: c.name,
      handle: c.handle,
      logoStyle: c.logoStyle,
      logoVariant: c.logoVariant,
      admin: admin,
    );
  }

  /// Gruppe von aussen anlegen (Tests, Vorschau).
  String addGroup(String name, List<int> members, {bool admin = false}) {
    final id = (++_gid).toRadixString(16).padLeft(32, '0');
    _groups.add(
      GroupInfo(
        id: id,
        name: name,
        founder: members.first == 0 ? '' : 'k${members.first}',
        admin: admin,
        members: [for (final (n, i) in members.indexed) member(i, admin: n == 0 || (i == 0 && admin))],
      ),
    );
    return id;
  }

  void _setGroup(String id, GroupInfo Function(GroupInfo g) f) {
    final i = _groups.indexWhere((g) => g.id == id);
    if (i >= 0) _groups[i] = f(_groups[i]);
    _todo.add((_now, MeshEv(EvKind.group, group: id)));
  }

  GroupInfo _with(GroupInfo g, List<GroupMember> members) =>
      GroupInfo(id: g.id, name: g.name, founder: g.founder, admin: g.admin, members: members);

  @override
  List<GroupInfo> get groups => List.unmodifiable(_groups);

  @override
  String groupCreate(String name) => addGroup(name, [0], admin: true);

  @override
  Sent groupInvite(String group, int peer) {
    final id = _queue(peer, null);
    // angenommen: kommt als Mitglied dazu
    if (deliver) {
      _later.add((_now + 1500, () => _setGroup(group, (g) => _with(g, [...g.members, member(peer)]))));
    }
    return Sent(msgId: id, textBytes: 0, packedBytes: 80, wireBytes: 108);
  }

  @override
  String groupJoin(Attach invite) {
    if (_groups.any((g) => g.id == invite.key)) return invite.key;
    _groups.add(GroupInfo(id: invite.key, name: invite.text, founder: 'k1', members: [member(1, admin: true), member(0)]));
    return invite.key;
  }

  Sent _gSend(String group, int bytes) {
    final seq = (_gSeq[group] ?? 0) + 1;
    _gSeq[group] = seq;
    _frames++;
    final others = [
      for (final m in _groups.firstWhere((g) => g.id == group).members)
        if (m.key.isNotEmpty) m.key,
    ];
    _gReceipts[(group, seq)] = [for (final k in others) GroupReceipt(key: k, delivered: false, read: false)];
    if (deliver) {
      _later
        ..add((
          _now + 400,
          () {
            _gReceipts[(group, seq)] = [for (final k in others) GroupReceipt(key: k, delivered: true, read: false)];
            _todo.add((_now, MeshEv(EvKind.group, group: group)));
          },
        ))
        ..add((
          _now + 2000,
          () {
            _gReceipts[(group, seq)] = [for (final (i, k) in others.indexed) GroupReceipt(key: k, delivered: true, read: i == 0)];
            _todo.add((_now, MeshEv(EvKind.group, group: group)));
          },
        ));
    }
    return Sent(msgId: seq, textBytes: 0, packedBytes: bytes, wireBytes: 144 + bytes);
  }

  @override
  Sent groupSendText(String group, String text, {Extra wrap = const Extra()}) {
    wraps.add(wrap);
    return _gSend(group, packedSize(text) + 1);
  }

  @override
  Sent groupSendAttach(String group, Attach a, {Extra wrap = const Extra()}) {
    attached.add((0, group, a));
    // Zwischenstaende haben keine Nummer
    return a.kind == AttachKind.live && a.mode > 0 ? const Sent(msgId: 0, textBytes: 0, packedBytes: 18, wireBytes: 162) : _gSend(group, 12);
  }

  @override
  Sent groupSendTimer(String group, int minutes) => _gSend(group, 5);

  @override
  void groupLeave(String group) => _groups.removeWhere((g) => g.id == group);

  @override
  void groupRemove(String group, String member) => _setGroup(
    group,
    (g) => _with(g, [
      for (final m in g.members)
        if (m.key != member) m,
    ]),
  );

  @override
  void groupMakeAdmin(String group, String member) => _setGroup(
    group,
    (g) => _with(g, [
      for (final m in g.members)
        m.key == member
            ? GroupMember(key: m.key, name: m.name, handle: m.handle, logoStyle: m.logoStyle, logoVariant: m.logoVariant, admin: true)
            : m,
    ]),
  );

  @override
  void groupMarkRead(String group, String from, int seq) => groupReads.add((group, from, seq));

  @override
  List<GroupReceipt> groupReceipts(String group, int seq) => _gReceipts[(group, seq)] ?? const [];

  @override
  List<MeshEv> step(int ms) {
    _now += ms;
    final run = _later.where((e) => e.$1 <= _now).toList();
    _later.removeWhere((e) => e.$1 <= _now);
    for (final r in run) {
      r.$2();
    }
    final due = _todo.where((e) => e.$1 <= _now).toList();
    _todo.removeWhere((e) => e.$1 <= _now);
    return [for (final e in due) e.$2];
  }

  @override
  Stats get stats => Stats(txFrames: _frames, txBytes: _frames * 60);
}
