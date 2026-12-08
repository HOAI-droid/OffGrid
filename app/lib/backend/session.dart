import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException, rootBundle;
import 'package:og_ble/og_ble.dart';

import '../l10n/strings.dart';
import '../net/share_native.dart';
import '../net/share_server.dart';
import '../net/wlan.dart';
import 'backend.dart';
import 'device.dart';
import 'live_backend.dart';
import 'rust_backend.dart';
import 'storage.dart';

enum Mode { demo, funk }

/// Haelt den aktiven [ChatStore] und wechselt zwischen Demo und echtem Funk.
class Session extends ChangeNotifier {
  Session({required this.kv, required this.secret, required this.ble, required this.device, this.wlan, this.rust = true})
      : autoTick = true;

  /// Neue Stores ticken selbst (Tests: nein, sonst bleibt ein Timer offen).
  final bool autoTick;

  /// Feste Sitzung (Tests, Vorschau ohne Rust).
  Session.fixed(ChatStore s, {Device? device, KeyValueStore? kv, SecretStore? secret})
      : kv = kv ?? MemStore(),
        device = device ?? FakeDevice(),
        secret = secret ?? MemSecret(),
        autoTick = false,
        ble = null,
        wlan = null,
        rust = false,
        _store = s,
        mode = Mode.demo;

  final KeyValueStore kv;
  final SecretStore secret;
  final BleTransport? ble;

  /// WLAN von Handy zu Handy (nicht im Browser).
  final WlanTransport? wlan;

  /// GPS, Kamera, Mikrofon, Sensoren.
  final Device device;

  /// Ist die Rust-Bibliothek geladen?
  final bool rust;

  ChatStore? _store;

  /// Gewaehlte Sprache; null = wie das Geraet.
  Lang? lang;
  Mode mode = Mode.funk;
  String? error;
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
        // Gaeste kommen nur im Funk-Modus ins Mesh; sonst versucht die Seite es spaeter wieder
        final w = wlan;
        if (mode == Mode.funk && store.backend.live && w != null) {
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
  bool get canFunk => rust && ble != null;

  Future<bool> get setupDone async => await kv.read('setup') != null;

  Future<void> init() async {
    lang = Lang.byCode(await kv.read('lang'));
    setLang(lang ?? deviceLang());
    final m = await kv.read('mode');
    mode = m == 'demo' || !canFunk ? Mode.demo : Mode.funk;
    await _open();
    if (await kv.read('shakeWipe') == '1') await setShakeWipe(true);
  }

  Future<void> _open() async {
    error = null;
    if (mode == Mode.funk && canFunk) {
      try {
        final b = await LiveBackend.open(ble: ble!, wlan: wlan, kv: kv, secret: secret);
        _store = ChatStore(b, store: kv);
        await _store!.load();
        return;
      } catch (e) {
        error = tr.radioUnavailable('$e');
        mode = Mode.demo;
      }
    }
    _store = ChatStore(rust ? RustBackend() : FakeBackend(), autoTick: autoTick);
  }

  Future<void> switchTo(Mode m) async {
    if (m == mode || busy) return;
    busy = true;
    notifyListeners();
    final old = _store;
    old?.openChat(null);
    await old?.backend.dispose();
    old?.dispose();
    mode = m;
    await kv.write('mode', m.name);
    await _open();
    busy = false;
    notifyListeners();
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
    await old?.backend.dispose();
    old?.dispose();
    _store = null;
    await kv.clear();
    await secret.clear();
    lang = null;
    setLang(deviceLang());
    shakeWipe = false;
    _shakeSub?.cancel();
    _shakeSub = null;
    await _open();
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
