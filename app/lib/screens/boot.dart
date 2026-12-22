import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../l10n/strings.dart';
import '../version.dart';

const _logo = r'''
  ___  ___ ___  ___     _    _
 / _ \| __| __|/ __|_ _(_)__| |
| (_) | _|| _|| (_ | '_| / _` |
 \___/|_| |_|  \___|_| |_\__,_|''';

/// Startbildschirm: Logo, Boot-Protokoll, Eingang.
class BootScreen extends StatefulWidget {
  const BootScreen({super.key, required this.engine, required this.onEnter});

  /// null: Kern und Daten laden noch; die Zeilen laufen erst danach.
  final String? engine;
  final VoidCallback onEnter;

  @override
  State<BootScreen> createState() => _BootScreenState();
}

class _BootScreenState extends State<BootScreen> {
  late final int _start = OgClock.instance.frame.value;
  late int _ready = _start;

  @override
  void didUpdateWidget(BootScreen old) {
    super.didUpdateWidget(old);
    if (old.engine == null && widget.engine != null) _ready = OgClock.instance.frame.value;
  }

  /// "label ........ wert", rechtsbuendig auf 37 Zeichen.
  static String _row(String label, String value) => '$label ${'.' * (35 - label.length - value.length).clamp(3, 40)} $value';

  List<String> get lines => [
        _row(widget.engine ?? '', tr.ok),
        _row(tr.bootKeys, tr.ok),
        _row(tr.bootPack, tr.ok),
        _row('mesh: ble · wlan · lora', tr.bootReady),
        _row('store & forward 24h', tr.bootOn),
        tr.bootSlogan,
      ];

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final anim = OgScope.of(context).animate;
    return Frames(builder: (context, f) {
      final k = anim ? f - _ready : 999;
      final shown = widget.engine == null ? 0 : (k / 6).floor().clamp(0, lines.length);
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
              Text('${tr.tagline} · v$appVersion', style: ogStyle(13, Og.mid)),
              const SizedBox(height: 24),
              for (var i = 0; i < shown; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text('> ${lines[i]}', maxLines: 1, softWrap: false, style: ogStyle(13, i == lines.length - 1 ? a : Og.text))),
                ),
              if (shown < lines.length) Text(f % 6 < 3 ? '_' : ' ', style: ogStyle(11, a)),
              const Spacer(),
              if (shown == lines.length)
                OgButton('[ enter ]', onTap: widget.onEnter, filled: true, minHeight: 37, semantic: tr.startApp),
            ],
          ),
        ),
      );
    });
  }
}
