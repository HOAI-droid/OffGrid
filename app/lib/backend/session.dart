import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener, AppLifecycleState;
import 'package:flutter/services.dart' show PlatformException, rootBundle;
import 'package:og_ble/og_ble.dart';

import '../ascii/theme.dart' show OgClock, photoLook, techInfo;
import '../l10n/strings.dart';
import '../map/maps.dart';
import '../map/pack.dart' show MapPack;
import '../net/share_native.dart';
import '../net/share_server.dart';
import '../net/meshtastic.dart';
import '../net/no_radio.dart';
import '../net/relays.dart';
import '../net/wlan.dart';
import '../src/rust/api/transfer.dart' as rt;
import 'background.dart';
import 'backend.dart';
import 'device.dart';
import 'live_backend.dart';
import 'storage.dart';

/// Haelt den aktiven [ChatStore] mit dem echten Funk.
class Session extends ChangeNotifier {
  Session(
      {required this.kv,
      required this.secret,
      required this.ble,
      required this.device,
      this.wlan,
      this.mt,
      this.relayConnect,
      this.netLinks,
      MapsService? maps,
      this.background = const NoBackground()})
      : maps = maps ?? MapsService(store: defaultPackStore(), source: defaultTileSource(), kv: kv, convert: convertAside);

  /// Feste Sitzung (Tests, Vorschau ohne Rust).
  Session.fixed(ChatStore s,
      {Device? device, KeyValueStore? kv, SecretStore? secret, Background? background, MapsService? maps})
      : kv = kv ?? MemStore(),
        maps = maps ?? MapsService(store: null, source: null, kv: MemStore()),
        background = background ?? const NoBackground(),
        device = device ?? FakeDevice(),
        secret = secret ?? MemSecret(),
        ble = null,
        wlan = null,
        mt = null,
        relayConnect = null,
        netLinks = null,
        _store = s {
    _watch();
  }

  final KeyValueStore kv;

  /// Offline-Karten (Kartenpakete laden und verwalten).
  final MapsService maps;

  /// Internet-Weg: Websocket zu den Relays (null: kein Internet) und Art
  /// der Netzverbindung (WLAN/Mobilfunk).
  final RelayConnect? relayConnect;
  final Stream<NetLink> Function()? netLinks;

  /// Im Hintergrund weiterfunken (Android-Vordergrund-Dienst).
  final Background background;
  final SecretStore secret;
  final BleTransport? ble;

  /// WLAN von Handy zu Handy (nicht im Browser).
  final WlanTransport? wlan;

  /// Meshtastic-Funkgeraet per Bluetooth (nicht im Browser).
  final MeshtasticTransport? mt;

  /// GPS, Kamera, Mikrofon, Sensoren.
  final Device device;

  ChatStore? _store;

  /// Gewaehlte Sprache; null = wie das Geraet.
  Lang? lang;
  bool busy = false;

  ChatStore get store => _store!;

  /// Kern und Daten sind geladen (vorher und waehrend des Schnell-Loeschens nicht).
  bool get ready => _store != null;

  /// "App weitergeben": Webserver fuer andere Handys (laeuft, bis er gestoppt wird).
  ShareServer? share;

  /// Eigenes WLAN (Android), falls gestartet.
  ({String ssid, String password})? hotspot;

  Future<ShareServer> startShare() async {
    final s = share ??= ShareServer(
      asset: (name) async {
        try {
          return (await rootBundle.load('assets/guest/$name')).buffer.asUint8List();
        } catch (_) {
          return null;
        }
      },
      apk: ShareNative.apkPath,
      onGuest: (ws, from) {
        // Gaeste kommen nur mit echtem Funk ins Mesh; sonst versucht die Seite es spaeter wieder
        final w = wlan;
        if (store.backend.live && w != null) {
          w.attachWebSocket(ws, from: from);
        } else {
          ws.close();
        }
      },
    );
    await s.start();
    notifyListeners();
    return s;
  }

  /// Kartenpaket fuer Handys in der Naehe freigeben (ueber "App weitergeben");
  /// liefert die eigenen Adressen.
  Future<List<String>> offerMap(MapPack p, String stand) async {
    final s = await startShare();
    s.maps[MapsService.packId(p)] = (MapsService.describe(p, stand), p);
    return s.urls();
  }

  /// Wo andere Handys ihre Karten anbieten koennten: WLAN-Nachbarn und die
  /// ueblichen Hotspot-/Router-Adressen im eigenen Netz.
  List<String> mapHosts() {
    final b = store.backend;
    return {
      ...b.lanHosts,
      for (final a in b.wlanAddresses)
        if (RegExp(r'^(\d+\.\d+\.\d+)\.\d+$').firstMatch(a) case final m?) '${m[1]}.1',
    }.where((h) => !b.wlanAddresses.contains(h)).toList();
  }

  Future<void> stopShare() async {
    await share?.stop();
    share = null;
    if (hotspot != null) await ShareNative.stopHotspot();
    hotspot = null;
    notifyListeners();
  }

  /// Eigenes WLAN starten; null bei Erfolg, sonst der Grund.
  Future<String?> startHotspot() async {
    try {
      hotspot = await ShareNative.startHotspot();
      notifyListeners();
      return null;
    } catch (e) {
      return e is PlatformException ? (e.message ?? e.code) : '$e';
    }
  }

  /// Getragene Nachrichten im Browser hoechstens so viele Bytes.
  static const webStoreLimit = 512 * 1024;

  /// Geht die App in den Hintergrund oder wird beendet: Zustand sichern.
  AppLifecycleListener? _life;

  Future<void> onLifecycle(AppLifecycleState s) async {
    // sichtbar: schneller Takt und Funk; sonst sparsam, Animationen aus
    if (s == AppLifecycleState.resumed) {
      _store?.foreground = true;
      unawaited(background.clearNotifications());
    }
    if (s == AppLifecycleState.hidden || s == AppLifecycleState.paused) _store?.foreground = false;
    if (s == AppLifecycleState.resumed || s == AppLifecycleState.inactive) return;
    await _store?.flush();
    await _store?.backend.persist();
  }

  @override
  void dispose() {
    _life?.dispose();
    super.dispose();
  }

  Future<bool> get setupDone async => await kv.read('setup') != null;

  /// Was die Oberflaeche sofort braucht (Sprache, Schrift, Taschenrechner):
  /// nur ein paar kleine Dateien, ohne Funk-Kern. Danach ist [prepared] wahr.
  Future<void> prepare() async {
    // beim Schnell-Loeschen beendet worden: jetzt zu Ende bringen
    if (await kv.read('wiping') == '1') {
      _fresh = true;
      await _quiet('schluessel', secret.clear);
      await _quiet('daten', kv.clear);
    }
    lang = Lang.byCode(await kv.read('lang'));
    setLang(lang ?? deviceLang());
    await loadLook();
    bgFunk = await kv.read('bg') != '0';
    calc = await kv.read('calc') == '1';
    try {
      calcCode = await _readCode().timeout(const Duration(seconds: 3));
      // ohne Code kaeme niemand mehr hinein
      if (calcCode == null) calc = false;
    } catch (e) {
      // Schluesselbund gerade gesperrt: getarnt bleiben, [tryUnlock] liest noch einmal
      debugPrint('code: ${e.runtimeType}');
    }
    prepared = true;
    notifyListeners();
  }

  /// Der Code liegt im Schluesselbund; aeltere Versionen hatten ihn in einer Datei.
  Future<String?> _readCode() async {
    final old = await kv.read('calcCode');
    if (old == null) return secret.readCode();
    if (old.isNotEmpty) await _saveCode(old);
    return old.isEmpty ? null : old;
  }

  Future<void> _saveCode(String code) async {
    try {
      await secret.writeCode(code);
      await kv.remove('calcCode');
    } catch (e) {
      // lieber in der Datei als ausgesperrt
      debugPrint('code: ${e.runtimeType}');
      await kv.write('calcCode', code);
    }
  }

  bool prepared = false;

  /// Beim naechsten Oeffnen eine neue Identitaet anlegen (Schnell-Loeschen).
  bool _fresh = false;

  /// Schreibzugriff des laufenden Zustands (siehe [GatedStore]).
  GatedStore? _gate;

  Future<void> init() async {
    if (!prepared) await prepare();
    // aeltere Versionen kannten einen Demo-Modus; die Einstellung ist bedeutungslos
    if (await kv.read('mode') != null) await kv.write('mode', '');
    final cleanMaps = _fresh;
    await _open();
    await maps.init(links: netLinks?.call());
    if (cleanMaps) await _quiet('karten', maps.wipe);
    if (await kv.read('shakeWipe') == '1') await setShakeWipe(true);
    _watch();
    _life ??= AppLifecycleListener(onStateChange: onLifecycle);
  }

  // ------------------------------------------------------------ hintergrund

  /// Im Hintergrund weiterfunken (Standard: an, nur im Funk-Modus).
  bool bgFunk = true;
  ChatStore? _watched;
  String? _bgText;

  Future<void> setBgFunk(bool on) async {
    bgFunk = on;
    await kv.write('bg', on ? '1' : '0');
    _syncBg();
    notifyListeners();
  }

  /// Dem aktuellen Store zuhoeren (Benachrichtigung aktuell halten).
  void _watch() {
    if (!identical(_watched, _store)) {
      _watched?.removeListener(_syncBg);
      _watched = _store;
      _watched?.addListener(_syncBg);
    }
    _syncBg();
  }

  void _syncBg() {
    final st = _store;
    final on = bgFunk && background.supported && st != null && st.backend.live;
    // im Taschenrechner-Modus nichts Verraeterisches in der Benachrichtigung
    final text = !on
        ? null
        : calc
            ? ''
            : st.buried != null
                ? tr.bgBuried
                : tr.bgText(st.backend.nearby.length);
    if (text == _bgText) return;
    _bgText = text;
    background.set(on, title: calc ? tr.calcTitle : 'OffGrid', text: text ?? '');
  }

  // ------------------------------------------------------------ taschenrechner

  /// Taschenrechner-Modus: die App sieht aus wie ein Rechner, bis der Code kommt.
  bool calc = false;
  String? calcCode;

  /// Gueltiger Code: 4-8 Ziffern.
  static bool validCode(String c) => RegExp(r'^[0-9]{4,8}$').hasMatch(c);

  Future<void> startCalc(String code) async {
    if (!validCode(code)) return;
    calcCode = code;
    calc = true;
    await _saveCode(code);
    await kv.write('calc', '1');
    unawaited(background.clearNotifications());
    _bgText = '#';
    _syncBg();
    // laufender Standort: auch dessen Benachrichtigung darf nichts verraten
    _store?.live.listen(again: true);
    notifyListeners();
  }

  /// Eingabe im Rechner vor "=": stimmt sie, geht es zurueck in die App.
  Future<bool> tryUnlock(String typed) async {
    if (!calc) return false;
    try {
      calcCode ??= await _readCode();
    } catch (e) {
      debugPrint('code: ${e.runtimeType}');
    }
    if (calcCode == null || typed != calcCode) return false;
    calc = false;
    await kv.write('calc', '');
    _bgText = '#';
    _syncBg();
    _store?.live.listen(again: true);
    notifyListeners();
    return true;
  }

  /// Echten Funk oeffnen. Fehlt Bluetooth (Browser, ausgeschaltet, keine
  /// Berechtigung), laeuft der Kern trotzdem: Nachrichten warten, bis eine
  /// Verbindung da ist, und [Backend.radioIssue] sagt, was fehlt.
  Future<void> _open() async {
    final gate = _gate = GatedStore(kv);
    final b = await LiveBackend.open(
        ble: ble ?? NoRadio(),
        wlan: wlan,
        mt: mt,
        kv: gate,
        secret: secret,
        fresh: _fresh,
        relayConnect: relayConnect,
        netLinks: netLinks?.call(),
        // Browser: localStorage fasst nur wenige MB
        storeLimit: kIsWeb ? webStoreLimit : null);
    _fresh = false;
    final st = ChatStore(b, store: b.kv)
      // laufender Notruf: alle 5 min frische Position und Akku
      ..locate = () async {
        final f = await device.locate();
        return f == null ? null : (lat: f.lat, lon: f.lon, acc: f.accM);
      }
      ..battery = (() async => (await device.sensors()).battery)
      ..onAnimate = ((on) => OgClock.instance.paused = !on)
      ..onNotify = _notify;
    st.live.track = () => device
        .track(title: calc ? tr.calcTitle : 'OffGrid', text: calc ? '' : tr.liveTitle)
        .map((f) => (lat: f.lat, lon: f.lon, acc: f.accM));
    await st.load();
    _store = st;
    unawaited(background.allowNotifications());
  }

  /// Als Taschenrechner getarnt: keine Mitteilungen, sie wuerden alles verraten.
  Future<void> _notify(String thread, String title, String text) async {
    if (!calc) await background.notify(thread, title, text);
  }

  /// Nach [wipe] gesetzt: die App beginnt wieder mit der Einrichtung.
  bool wiped = false;

  /// So lange wartet das Schnell-Loeschen hoechstens auf einen einzelnen Schritt.
  @visibleForTesting
  static Duration wipeStep = const Duration(seconds: 3);

  /// Schritt beim Loeschen: haengt oder scheitert er, geht es trotzdem weiter.
  static Future<void> _quiet(String what, Future<void> Function() f) async {
    try {
      await f().timeout(wipeStep);
    } catch (e) {
      debugPrint('loeschen, $what: ${e.runtimeType}');
    }
  }

  Future<void>? _wiping;

  /// Schnell-Loeschen: Schluessel, Kontakte, Chats, Einstellungen sofort weg;
  /// danach eine neue Identitaet, als waere die App frisch installiert.
  Future<void> wipe() => _wiping ??= _wipe().whenComplete(() => _wiping = null);

  Future<void> _wipe() async {
    busy = true;
    // Zuerst das Wichtige: Schluessel und Daten. Funk, WLAN und Karten koennen
    // haengen und duerfen das Loeschen nicht aufhalten.
    _gate?.closed = true;
    _fresh = true;
    _shakeSub?.cancel();
    _shakeSub = null;
    // wird die App mittendrin beendet, macht der naechste Start weiter
    await _quiet('merker', () => kv.write('wiping', '1'));
    await _quiet('schluessel', secret.clear);
    await _quiet('daten', kv.clear);
    final old = _store;
    old?.openChat(null);
    _watched?.removeListener(_syncBg);
    _watched = null;
    _store = null;
    // sofort nichts mehr zeigen
    notifyListeners();
    await _quiet('mitteilungen', background.clearNotifications);
    await _quiet('weitergeben', stopShare);
    if (old != null) await _quiet('funk', old.backend.dispose);
    old?.dispose();
    await _quiet('karten', maps.wipe);
    // Nachzuegler (Einstellungen, Karten), die eben noch geschrieben wurden
    await _quiet('schluessel', secret.clear);
    await _quiet('daten', kv.clear);
    lang = null;
    setLang(deviceLang());
    shakeWipe = false;
    bgFunk = true;
    calc = false;
    calcCode = null;
    await _open();
    _watch();
    wiped = true;
    busy = false;
    notifyListeners();
  }

  // -------------------------------------------------------- kontakt-link

  /// Kontakt-Link aus einer anderen App; wartet, bis ihn die Oberflaeche zeigt
  /// (Einrichtung fertig, Taschenrechner offen).
  String? pendingLink;

  /// Adresse, mit der die App geoeffnet wurde. Nur Kontakt-Links zaehlen.
  void openUri(Uri u) {
    if (u.scheme != linkScheme || u.toString().length > 2000) return;
    pendingLink = u.toString();
    notifyListeners();
  }

  static const linkScheme = 'offgrid';

  /// Die Seite im Internet, die den Link an die App weitergibt. Der Teil hinter
  /// dem `#` bleibt im Browser und kommt nie bei einem Server an.
  static const linkPage = 'https://hoai-droid.github.io/OffGrid/k/#';

  // ----------------------------------------------------------- sicherung

  /// Einstellungen, die mit umziehen. Nicht dabei: Taschenrechner-Code,
  /// Schutzmodus und was nur zu diesem Geraet gehoert.
  static const _moves = ['lang', 'bigText', 'cased', 'tech', 'photoLook', 'bg', 'shakeWipe', 'net', 'netMobile', 'protect', 'quietBlink'];
  static const _people = ['profile', 'contacts', 'verified', 'gone', 'chatlist', 'chatset'];

  /// Alles, was zu mir gehoert, mit [password] verschluesselt.
  Future<Uint8List> makeBackup(String password) async {
    final st = store, kv = st.store!;
    await st.flush();
    final key = await secret.read();
    if (key == null) throw const IdentityLost();
    final files = <String, String>{};
    for (final k in [..._people, ..._moves]) {
      if (await kv.read(k) case final v? when v.isNotEmpty) files[k] = v;
    }
    files.addAll(st.backupFiles());
    final plain = utf8.encode(jsonEncode({
      'v': 1,
      'made': DateTime.now().millisecondsSinceEpoch,
      'secret': base64Encode(key),
      'files': files,
      'state': base64Encode(st.backend.backupState()),
    }));
    return rt.backupSeal(password: password, plain: plain);
  }

  /// Sicherung oeffnen und pruefen. Wirft [rt.BackupError].
  static Future<Backup> readBackup(String password, Uint8List data) async {
    final plain = await rt.backupOpen(password: password, data: data);
    try {
      final j = jsonDecode(utf8.decode(plain)) as Map<String, dynamic>;
      if (j['v'] != 1) throw rt.BackupError.tooNew;
      final b = Backup(
        made: DateTime.fromMillisecondsSinceEpoch(j['made'] as int),
        secret: base64Decode(j['secret'] as String),
        files: (j['files'] as Map<String, dynamic>).cast<String, String>(),
        state: j['state'] as String,
      );
      if (b.secret.length != 32) throw const FormatException('secret');
      // jeder Eintrag muss ein bekannter sein: die Namen werden zu Dateien
      if (b.files.keys.any((k) => !_people.contains(k) && !_moves.contains(k) && !RegExp(r'^chat\.[0-9A-Za-z_-]+$').hasMatch(k))) {
        throw const FormatException('files');
      }
      return b;
    } on rt.BackupError {
      rethrow;
    } catch (_) {
      throw rt.BackupError.notABackup;
    }
  }

  /// Dieses Handy wird zu dem aus der Sicherung; was hier war, ist danach weg.
  /// Wird die App mittendrin beendet, faengt der naechste Start leer an (wie
  /// nach dem Schnell-Loeschen), und man kann es noch einmal versuchen.
  Future<void> restore(Backup b) async {
    if (busy) return;
    busy = true;
    restored = false;
    try {
      _gate?.closed = true;
      _shakeSub?.cancel();
      _shakeSub = null;
      final old = _store;
      old?.openChat(null);
      _watched?.removeListener(_syncBg);
      _watched = null;
      _store = null;
      notifyListeners();
      await _quiet('mitteilungen', background.clearNotifications);
      if (old != null) await _quiet('funk', old.backend.dispose);
      old?.dispose();
      await kv.write('wiping', '1');
      await secret.clear();
      await kv.clear();
      await kv.write('wiping', '1');
      await secret.write(b.secret);
      final sealed = LiveBackend.sealedFor(kv, b.secret);
      for (final e in b.files.entries) {
        await sealed.write(e.key, e.value);
      }
      await kv.write('state', b.state);
      await kv.write('setup', '1');
      await kv.remove('wiping');
      restored = true;
    } finally {
      // misslungen: leer und mit neuer Identitaet weiter statt halb
      _fresh = !restored;
      calc = false;
      calcCode = null;
      if (restored) {
        lang = Lang.byCode(await kv.read('lang'));
        setLang(lang ?? deviceLang());
        await loadLook();
        bgFunk = await kv.read('bg') != '0';
        shakeWipe = false;
      }
      await _open();
      if (!restored) await kv.remove('wiping');
      if (restored && await kv.read('shakeWipe') == '1') await setShakeWipe(true);
      _watch();
      wiped = !restored;
      busy = false;
      notifyListeners();
    }
  }

  /// Das letzte [restore] hat geklappt.
  bool restored = false;

  /// 5x kraeftig schuetteln loescht alles (abschaltbar, Standard aus).
  bool shakeWipe = false;
  StreamSubscription<double>? _shakeSub;

  Future<void> setShakeWipe(bool on) async {
    shakeWipe = on;
    await kv.write('shakeWipe', on ? '1' : '');
    _shakeSub?.cancel();
    _shakeSub = null;
    if (on) {
      final c = ShakeCounter();
      _shakeSub = device.shakes().listen((g) {
        if (c.add(DateTime.now(), g)) wipe();
      });
    }
    notifyListeners();
  }

  /// Sprache umstellen (null = wie das Geraet).
  Future<void> setLanguage(Lang? l) async {
    lang = l;
    setLang(l ?? deviceLang());
    await kv.write('lang', l?.name ?? '');
    notifyListeners();
  }

  /// Grosse Schrift (125 %); sonst Systemschrift bis hoechstens 125 %.
  bool bigText = false;

  /// Schrift und Schreibung wie zuletzt eingestellt.
  Future<void> loadLook() async {
    bigText = await kv.read('bigText') == '1';
    setNormalCase(await kv.read('cased') == '1');
    techInfo = await kv.read('tech') == '1';
    photoLook.load(await kv.read('photoLook'));
  }

  /// Vorgaben fuer neue Fotos merken (Seite "sprache & audio").
  Future<void> savePhotoLook() => kv.write('photoLook', photoLook.save());

  Future<void> setBigText(bool on) async {
    bigText = on;
    await kv.write('bigText', on ? '1' : '');
    notifyListeners();
  }

  /// Normale Gross-/Kleinschreibung statt durchgehend klein.
  bool get cased => normalCase;

  Future<void> setCased(bool on) async {
    setNormalCase(on);
    await kv.write('cased', on ? '1' : '');
    notifyListeners();
  }

  /// Technische Angaben zeigen (siehe [techInfo]).
  bool get tech => techInfo;

  Future<void> setTech(bool on) async {
    techInfo = on;
    await kv.write('tech', on ? '1' : '');
    notifyListeners();
  }

  /// Ende der Ersteinrichtung: Name merken (Logo bleibt).
  Future<void> finishSetup(String name) async {
    await kv.write('setup', '1');
    final n = name.trim();
    if (n.isEmpty) return;
    final me = store.backend.contacts.first;
    store.backend.setProfile(n, me.logoStyle, me.logoVariant);
    notifyListeners();
  }
}

/// Eine geoeffnete Sicherung.
class Backup {
  const Backup({required this.made, required this.secret, required this.files, required this.state});
  final DateTime made;
  final Uint8List secret;

  /// Name der Datei → Inhalt (Klartext).
  final Map<String, String> files;

  /// Zustand des Funk-Kerns (Base64).
  final String state;

  /// Name und Zahl der Kontakte und Chats, fuer die Rueckfrage vor dem Einspielen.
  String get name => _json('profile') is Map<String, dynamic> ? '${(_json('profile') as Map<String, dynamic>)['name'] ?? ''}' : '';
  int get contacts => _json('contacts') is List<dynamic> ? (_json('contacts') as List<dynamic>).length : 0;
  int get chats => files.keys.where((k) => k.startsWith('chat.')).length;

  Object? _json(String k) {
    try {
      return jsonDecode(files[k] ?? 'null');
    } on FormatException {
      return null;
    }
  }
}
