import 'package:material_ui/material_ui.dart';

import 'ascii/theme.dart';
import 'backend/backend.dart';
import 'backend/rust_backend.dart';
import 'screens/boot.dart';
import 'screens/setup.dart';
import 'screens/shell.dart';
import 'src/rust/frb_generated.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Backend backend;
  try {
    await RustLib.init();
    backend = RustBackend();
  } catch (e) {
    // ohne kompilierte Rust-Bibliothek (z. B. Vorschau): Ersatz
    debugPrint('og-core nicht geladen, nutze FakeBackend: $e');
    backend = FakeBackend();
  }
  runApp(OffGridApp(store: ChatStore(backend)));
}

enum Stage { boot, setup, app }

class OffGridApp extends StatefulWidget {
  const OffGridApp({super.key, required this.store, this.stage = Stage.boot, this.settings});
  final ChatStore store;
  final Stage stage;
  final OgSettings? settings;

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
  }

  @override
  Widget build(BuildContext context) {
    return OgScope(
      settings: settings,
      child: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => MaterialApp(
          title: 'OffGrid',
          debugShowCheckedModeBanner: false,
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
          builder: (context, child) => Stack(children: [
            child!,
            if (settings.scanlines) const IgnorePointer(child: Scanlines()),
          ]),
          home: Scaffold(
            resizeToAvoidBottomInset: true,
            body: switch (stage) {
              Stage.boot => BootScreen(
                  engine: widget.store.backend.engine,
                  onEnter: () => setState(() => stage = Stage.setup),
                ),
              Stage.setup => SetupScreen(onDone: () => setState(() => stage = Stage.app)),
              Stage.app => Shell(store: widget.store),
            },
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
    final p = Paint()..color = const Color(0x0F000000);
    for (var y = 0.0; y < size.height; y += 3) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
