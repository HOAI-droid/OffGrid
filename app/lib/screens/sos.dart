import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';

/// Notruf: lange druecken, damit es nicht aus Versehen ausloest.
class SosScreen extends StatefulWidget {
  const SosScreen({super.key, required this.onCancel});
  final VoidCallback onCancel;

  @override
  State<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends State<SosScreen> {
  bool armed = false;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecodeText('!! notruf', style: ogStyle(18, Og.red, bold: true)),
            const SizedBox(height: 6),
            Text('geht an alle im mesh, mit position, signiert. hoechste prioritaet, groesste reichweite.',
                style: ogStyle(11, Og.mid)),
            const Spacer(),
            Center(
              child: Semantics(
                button: true,
                label: 'Notruf senden, lange druecken',
                child: GestureDetector(
                  onLongPress: () => setState(() => armed = true),
                  child: Frames(builder: (context, f) {
                    final r = armed ? 1.0 : .55 + .45 * ((f % 10) / 10);
                    return Container(
                      width: 200,
                      height: 200,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Og.red.o(r), width: 2),
                        color: armed ? Og.red : Og.red.o(.08),
                      ),
                      child: Text(armed ? 'gesendet\n(demo)' : 'S O S\n\nlange\ndruecken',
                          textAlign: TextAlign.center, style: ogStyle(16, armed ? Og.bg : Og.red, bold: true)),
                    );
                  }),
                ),
              ),
            ),
            const Spacer(),
            OgButton('[ abbrechen ]', onTap: widget.onCancel, color: Og.red),
          ],
        ),
      ),
    );
  }
}
