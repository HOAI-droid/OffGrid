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
      : maps = maps ?? MapsService(store: defaultPackStore(), source: defaultTileSource(), kv: kv);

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
    s.maps[MapsService.packId(p)] = (MapsService.describe(p, stand), p.bytes);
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
    await _store?.backend.persist();
  }

  @override
  void dispose() {
    _life?.dispose();
    super.dispose();
  }

  Future<bool> get setupDone async => await kv.read('setup') != null;

  Future<void> init() async {
    lang = Lang.byCode(await kv.read('lang'));
    setLang(lang ?? deviceLang());
    await loadLook();
    // aeltere Versionen kannten einen Demo-Modus; die Einstellung ist bedeutungslos
    if (await kv.read('mode') != null) await kv.write('mode', '');
    await _open();
    await maps.init(links: netLinks?.call());
    if (await kv.read('shakeWipe') == '1') await setShakeWipe(true);
    bgFunk = await kv.read('bg') != '0';
    calcCode = await kv.read('calcCode');
    calc = calcCode != null && await kv.read('calc') == '1';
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
    await kv.write('calcCode', code);
    await kv.write('calc', '1');
    _bgText = '#';
    _syncBg();
    notifyListeners();
  }

  /// Eingabe im Rechner vor "=": stimmt sie, geht es zurueck in die App.
  Future<bool> tryUnlock(String typed) async {
    if (!calc || typed != calcCode) return false;
    calc = false;
    await kv.write('calc', '');
    _bgText = '#';
    _syncBg();
    notifyListeners();
    return true;
  }

  /// Echten Funk oeffnen. Fehlt Bluetooth (Browser, ausgeschaltet, keine
  /// Berechtigung), laeuft der Kern trotzdem: Nachrichten warten, bis eine
  /// Verbindung da ist, und [Backend.radioIssue] sagt, was fehlt.
  Future<void> _open() async {
    final b = await LiveBackend.open(
        ble: ble ?? NoRadio(),
        wlan: wlan,
        mt: mt,
        kv: kv,
        secret: secret,
        relayConnect: relayConnect,
        netLinks: netLinks?.call(),
        // Browser: localStorage fasst nur wenige MB
        storeLimit: kIsWeb ? webStoreLimit : null);
    _store = ChatStore(b, store: kv)
      // laufender Notruf: alle 5 min frische Position und Akku
      ..locate = () async {
        final f = await device.locate();
        return f == null ? null : (lat: f.lat, lon: f.lon, acc: f.accM);
      }
      ..battery = (() async => (await device.sensors()).battery)
      ..onAnimate = ((on) => OgClock.instance.paused = !on)
      ..onNotify = background.notify;
    await _store!.load();
    unawaited(background.allowNotifications());
  }

  /// Nach [wipe] gesetzt: die App beginnt wieder mit der Einrichtung.
  bool wiped = false;

  /// Schnell-Loeschen: Schluessel, Kontakte, Chats, Einstellungen sofort weg;
  /// danach eine neue Identitaet, als waere die App frisch installiert.
  Future<void> wipe() async {
    busy = true;
    await stopShare();
    final old = _store;
    old?.openChat(null);
    _watched?.removeListener(_syncBg);
    _watched = null;
    await old?.backend.dispose();
    old?.dispose();
    _store = null;
    await maps.wipe();
    await kv.clear();
    await secret.clear();
    lang = null;
    setLang(deviceLang());
    shakeWipe = false;
    _shakeSub?.cancel();
    _shakeSub = null;
    bgFunk = true;
    calc = false;
    calcCode = null;
    await _open();
    _watch();
    wiped = true;
    busy = false;
    notifyListeners();
  }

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
    final p = jsonDecode(await kv.read('profile') ?? '{}') as Map<String, dynamic>;
    p['name'] = n;
    p['ls'] ??= me.logoStyle;
    p['lv'] ??= me.logoVariant;
    await kv.write('profile', jsonEncode(p));
    notifyListeners();
  }
}
