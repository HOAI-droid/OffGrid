import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:og_ble/og_ble.dart';

import 'ascii/theme.dart';
import 'backend/background.dart';
import 'backend/device.dart';
import 'backend/session.dart';
import 'backend/storage.dart';
import 'backend/web_store.dart';
import 'l10n/strings.dart';
import 'net/bonjour.dart';
import 'net/meshtastic.dart';
import 'net/relays.dart';
import 'net/web_ble.dart';
import 'net/wlan.dart';
import 'screens/boot.dart';
import 'screens/calc.dart';
import 'screens/setup.dart';
import 'screens/shell.dart';
import 'src/rust/frb_generated.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Im Browser: Bluetooth nur ueber die Geraeteauswahl (Web Bluetooth), kein
  // WLAN; Speicher im localStorage
  final session = Session(
      kv: kIsWeb ? WebStore() : FileStore(),
      secret: KeychainSecret(),
      ble: kIsWeb ? WebBleTransport(browserGatt()!) : OgBle(),
      wlan: kIsWeb ? null : WlanTransport(discovery: BonjourDiscovery(), direct: OgDirectWifi()),
      mt: kIsWeb ? null : MeshtasticTransport(OgMeshtastic()),
      relayConnect: wsConnect,
      netLinks: _netLinks,
      device: PluginDevice(),
      background: PluginBackground());
  try {
    await RustLib.init();
    await session.init();
  } catch (e) {
    // ohne Funk-Kern keine App: lieber ehrlich anhalten als etwas vortaeuschen
    runApp(StartFailed(error: '$e'));
    return;
  }
  runApp(OffGridApp(session: session, setupDone: await session.setupDone));
}

/// WLAN/Kabel, Mobilfunk oder nichts (fuer "Fotos nur im WLAN").
Stream<NetLink> _netLinks() async* {
  final c = Connectivity();
  NetLink kind(List<ConnectivityResult> r) => r.contains(ConnectivityResult.wifi) || r.contains(ConnectivityResult.ethernet)
      ? NetLink.wifi
      : r.contains(ConnectivityResult.mobile)
          ? NetLink.mobile
          : r.contains(ConnectivityResult.none) || r.isEmpty
              ? NetLink.none
              : NetLink.wifi;
  try {
    yield kind(await c.checkConnectivity());
  } catch (_) {}
  yield* c.onConnectivityChanged.map(kind);
}

/// Der Funk-Kern liess sich nicht starten.
class StartFailed extends StatelessWidget {
  const StartFailed({super.key, required this.error});
  final String error;

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: Og.bg,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr.startFailed, style: ogStyle(16, Og.red, bold: true, height: 1.4)),
                const SizedBox(height: 12),
                Text(error, style: ogStyle(11, Og.dim)),
              ]),
            ),
          ),
        ),
      );
}

enum Stage { boot, setup, app }

class OffGridApp extends StatefulWidget {
  const OffGridApp({super.key, required this.session, this.stage = Stage.boot, this.settings, this.setupDone = false});
  final Session session;
  final Stage stage;
  final OgSettings? settings;
  final bool setupDone;

  @override
  State<OffGridApp> createState() => _OffGridAppState();
}

class _OffGridAppState extends State<OffGridApp> {
  late Stage stage = widget.stage;
  late final settings = widget.settings ?? OgSettings();

  @override
  void initState() {
    super.initState();
    OgClock.instance.start();
    widget.session.addListener(_onSession);
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSession);
    super.dispose();
  }

  /// Nach dem Schnell-Loeschen: zurueck zur Einrichtung.
  void _onSession() {
    if (!widget.session.wiped) return;
    widget.session.wiped = false;
    setState(() => stage = Stage.setup);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    return OgScope(
      settings: settings,
      child: ListenableBuilder(
        listenable: Listenable.merge([settings, s]),
        builder: (context, _) => MaterialApp(
          title: s.calc ? tr.calcTitle : 'OffGrid',
          debugShowCheckedModeBanner: false,
          // Texte der App: lib/l10n; hier nur fuer Systemtexte (Kopieren, Einfuegen ...)
          locale: Locale(tr.lang.name),
          supportedLocales: [for (final l in Lang.values) Locale(l.name)],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: ThemeData(
            brightness: Brightness.dark,
            scaffoldBackgroundColor: Og.bg,
            fontFamily: Og.font,
            colorScheme: ColorScheme.dark(primary: settings.accent, surface: Og.bg),
            textSelectionTheme: TextSelectionThemeData(
              cursorColor: settings.accent,
              selectionColor: settings.accent.o(.3),
              selectionHandleColor: settings.accent,
            ),
            splashFactory: NoSplash.splashFactory,
            highlightColor: settings.accent.o(.08),
          ),
          // Schrift: Systemeinstellung bis hoechstens 125 %, auf Wunsch fest 125 %
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: s.bigText ? bigTextScale : MediaQuery.of(context).textScaler.clamp(maxScaleFactor: 1.25),
            ),
            child: Stack(children: [
              child!,
              if (settings.scanlines && !s.calc) const IgnorePointer(child: Scanlines()),
            ]),
          ),
          home: Scaffold(
            resizeToAvoidBottomInset: true,
            // Taschenrechner-Modus verdeckt alles, bis der Code kommt. Die App bleibt
            // darunter (unsichtbar, ohne Animationen) und ist danach genau wie vorher.
            body: Stack(children: [
              Offstage(
                offstage: s.calc,
                child: TickerMode(
                  enabled: !s.calc,
                  child: switch (stage) {
              Stage.boot => BootScreen(
                  engine: s.store.backend.engine,
                  onEnter: () => setState(() => stage = widget.setupDone ? Stage.app : Stage.setup),
                ),
              Stage.setup => SetupScreen(
                  lang: s.lang,
                  onLang: s.setLanguage,
                  maps: s.maps,
                  device: s.device,
                  bleOk: s.store.backend.radioIssue == null,
                  logo: s.store.backend.contacts.first.logoStyle,
                  onLogo: (k) {
                    final me = s.store.backend.contacts.first;
                    s.store.setProfile(me.name, k, me.logoVariant);
                  },
                  onDone: (name) async {
                    await s.finishSetup(name);
                    setState(() => stage = Stage.app);
                  },
                ),
              Stage.app => Shell(session: s),
            },
                ),
              ),
              if (s.calc) CalculatorScreen(onCode: s.tryUnlock),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Feine Bildschirmzeilen wie bei einem alten Monitor.
class Scanlines extends StatelessWidget {
  const Scanlines({super.key});

  @override
  Widget build(BuildContext context) => SizedBox.expand(child: CustomPaint(painter: _ScanPainter()));
}

class _ScanPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0x0A000000);
    for (var y = 0.0; y < size.height; y += 3) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Einstellung "grosse Schrift": 125 %, mehr laesst das Layout nicht zu.
const bigTextScale = TextScaler.linear(1.25);
