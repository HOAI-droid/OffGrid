import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:og_ble/og_ble.dart';

import 'ascii/theme.dart';
import 'ascii/widgets.dart' show OgHoldButton;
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

void main() {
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
  // Kontakt-Links aus anderen Apps: vor der Oberflaeche anmelden, sonst haelt
  // sie die Adresse fuer eine ihrer Seiten
  WidgetsBinding.instance.addObserver(LinkObserver(session.openUri));
  if (Uri.tryParse(PlatformDispatcher.instance.defaultRouteName) case final u?) session.openUri(u);
  if (kIsWeb && Uri.base.fragment.startsWith('k=')) {
    session.openUri(Uri.parse('${Session.linkScheme}://k/${Uri.base.fragment.substring(2)}'));
  }
  // sofort zeichnen, dahinter laden: sonst bleibt der Bildschirm so lange leer
  runApp(OffGridApp(session: session, load: () async {
    if (!RustLib.instance.initialized) await RustLib.init();
    await session.init();
  }));
}

/// Adressen, mit denen eine andere App OffGrid oeffnet (`offgrid://k/...`).
class LinkObserver with WidgetsBindingObserver {
  LinkObserver(this.onUri);
  final void Function(Uri u) onUri;

  @override
  Future<bool> didPushRouteInformation(RouteInformation routeInformation) async {
    final u = routeInformation.uri;
    if (u.scheme != Session.linkScheme) return false;
    onUri(u);
    return true;
  }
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

/// Kern oder Daten liessen sich nicht laden: lieber ehrlich anhalten als etwas
/// vortaeuschen. [onWipe]: von vorn anfangen (wenn der eigene Schluessel fehlt).
class StartFailed extends StatelessWidget {
  const StartFailed({super.key, required this.error, this.onWipe});
  final String error;
  final VoidCallback? onWipe;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr.startFailed, style: ogStyle(16, Og.red, bold: true, height: 1.4)),
            const SizedBox(height: 12),
            Text(error, style: ogStyle(11, Og.dim)),
            if (onWipe != null) ...[
              const SizedBox(height: 24),
              OgHoldButton(tr.wipeBtn, onHold: onWipe!),
              Text(tr.wipeInfo, style: ogMeta(Og.mid)),
            ],
          ]),
        ),
      );
}

enum Stage { boot, setup, app }

class OffGridApp extends StatefulWidget {
  const OffGridApp({super.key, required this.session, this.load, this.stage = Stage.boot, this.settings, this.setupDone = false});
  final Session session;

  /// Kern und Daten laden, waehrend schon etwas zu sehen ist (null: ist fertig).
  final Future<void> Function()? load;
  final Stage stage;
  final OgSettings? settings;
  final bool setupDone;

  @override
  State<OffGridApp> createState() => _OffGridAppState();
}

class _OffGridAppState extends State<OffGridApp> {
  late Stage stage = widget.stage;
  late final settings = widget.settings ?? OgSettings();
  late bool _setupDone = widget.setupDone;
  late bool _loaded = widget.load == null;
  bool _loading = false;
  Object? _error;
  AppLifecycleListener? _life;

  @override
  void initState() {
    super.initState();
    OgClock.instance.start();
    widget.session.addListener(_onSession);
    if (widget.load != null) {
      // z. B. iPhone nach dem Einschalten noch nie entsperrt: der Schluessel ist
      // erst danach lesbar, also beim Oeffnen noch einmal versuchen
      _life = AppLifecycleListener(onResume: () {
        if (_error != null) _load();
      });
      _load();
    }
  }

  Future<void> _load() async {
    if (_loading) return;
    _loading = true;
    try {
      // Sprache und Taschenrechner zuerst: davon haengt ab, was man sehen darf
      if (!widget.session.prepared) await widget.session.prepare();
      await widget.load!();
      _setupDone = await widget.session.setupDone;
      _error = null;
      _loaded = true;
    } catch (e, st) {
      debugPrint('start: $e\n$st');
      _error = e;
    }
    _loading = false;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _life?.dispose();
    widget.session.removeListener(_onSession);
    super.dispose();
  }

  /// Nach dem Schnell-Loeschen: zurueck zur Einrichtung.
  void _onSession() {
    // Sicherung eingespielt: die Einrichtung ist damit erledigt
    if (widget.session.restored && stage != Stage.app) setState(() => stage = Stage.app);
    if (!widget.session.wiped) return;
    widget.session.wiped = false;
    setState(() {
      _error = null;
      _loaded = true;
      stage = Stage.setup;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    return OgScope(
      settings: settings,
      child: ListenableBuilder(
        listenable: Listenable.merge([settings, s]),
        builder: (context, _) {
          // noch unbekannt, ob der Taschenrechner alles verdeckt: nichts verraten
          final blank = !_loaded && _error == null && !s.prepared;
          return MaterialApp(
          title: blank ? '' : s.calc ? tr.calcTitle : 'OffGrid',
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
                  child: blank
                      ? const SizedBox.expand()
                      : _error != null && !s.busy
                          ? StartFailed(error: '$_error', onWipe: _error is IdentityLost ? s.wipe : null)
                          : switch (stage) {
              Stage.boot => BootScreen(
                  engine: _loaded && s.ready ? s.store.backend.engine : null,
                  onEnter: () => setState(() => stage = _setupDone ? Stage.app : Stage.setup),
                ),
              // waehrend des Schnell-Loeschens: nichts mehr zu sehen
              _ when !s.ready => const SizedBox.expand(),
              Stage.setup => SetupScreen(
                  lang: s.lang,
                  onLang: s.setLanguage,
                  maps: s.maps,
                  device: s.device,
                  session: widget.load == null ? null : s,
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
        );
        },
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
