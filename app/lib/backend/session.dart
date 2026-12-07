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
  Session({required this.kv, required this.secret, required this.ble, required this.device, this.wlan, this.rust = true});

  /// Feste Sitzung (Tests, Vorschau ohne Rust).
  Session.fixed(ChatStore s, {Device? device})
      : kv = MemStore(),
        device = device ?? FakeDevice(),
        secret = MemSecret(),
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
    _store = ChatStore(rust ? RustBackend() : FakeBackend());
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
