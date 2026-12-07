import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';

const _logo = r'''
  ___  ___ ___  ___     _    _
 / _ \| __| __|/ __|_ _(_)__| |
| (_) | _|| _|| (_ | '_| / _` |
 \___/|_| |_|  \___|_| |_\__,_|''';

/// Startbildschirm: Logo, Boot-Protokoll, Eingang.
class BootScreen extends StatefulWidget {
  const BootScreen({super.key, required this.engine, required this.onEnter});
  final String engine;
  final VoidCallback onEnter;

  @override
  State<BootScreen> createState() => _BootScreenState();
}

class _BootScreenState extends State<BootScreen> {
  late final int _start = OgClock.instance.frame.value;

  List<String> get lines => [
        'og-core ${widget.engine} .......... ok',
        'schluessel ed25519/x25519 ..... ok',
        'og-pack 1 (kontext-mix) ....... ok',
        'mesh: ble · wlan · lora ....... bereit',
        'store & forward 24h ........... an',
        'kein netz? kein problem.',
      ];

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final anim = OgScope.of(context).animate;
    return Frames(builder: (context, f) {
      final k = anim ? f - _start : 999;
      final shown = (k / 6).floor().clamp(0, lines.length);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              Text(decode(_logo, f, _start, speed: 6, animate: anim),
                  style: ogStyle(13, a, bold: true, height: 1.1).copyWith(shadows: [Shadow(color: a, blurRadius: 8)])),
              const SizedBox(height: 8),
              Text('messenger ohne netz · v0.1', style: ogStyle(11, Og.dim)),
              const SizedBox(height: 24),
              for (var i = 0; i < shown; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text('> ${lines[i]}', style: ogStyle(11, i == lines.length - 1 ? a : Og.mid)),
                ),
              if (shown < lines.length) Text(f % 6 < 3 ? '_' : ' ', style: ogStyle(11, a)),
              const Spacer(),
              if (shown == lines.length)
                OgButton('[ enter ]', onTap: widget.onEnter, filled: true, semantic: 'App starten'),
            ],
          ),
        ),
      );
    });
  }
}
