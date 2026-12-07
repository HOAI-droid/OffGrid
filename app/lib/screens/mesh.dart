import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import 'shell.dart';

/// Mesh-Uebersicht: Nachbarn, Hops, Funk-Last.
class MeshScreen extends StatelessWidget {
  const MeshScreen({super.key, required this.store});
  final ChatStore store;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final c = store.backend.contacts;
    final st = store.backend.stats;
    String n(int i) => c.length > i ? c[i].name : '?';
    return Column(
      children: [
        OgHeader('> mesh', right: Text(store.backend.engine, style: ogStyle(11, Og.dim))),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              HatchPanel(
                title: 'topologie (demo)',
                child: Frames(builder: (context, f) {
                  final p = '.oO@Oo.'[f % 7];
                  return Text(
                    '''
   [${n(0)}]
    |  \\
   ble  ble
    |     \\
  [${n(1)}]  [${n(3)}]
    |       |
   lora    lora   $p
    |       |
 [${n(2)}]  [${n(4)}]''',
                    style: ogStyle(12, a, height: 1.2),
                  );
                }),
              ),
              HatchPanel(
                title: 'funk',
                child: Text(
                  'rahmen gesendet  ${st.txFrames}\n'
                  'bytes gesendet   ${st.txBytes}\n'
                  'zwischengespeichert ${st.stored} b\n'
                  'kopf 10 b · hinweis 2 b · tag 16 b',
                  style: ogStyle(12, Og.text, height: 1.4),
                ),
              ),
              Text('funk ist in schritt 2 noch simuliert. ble folgt in schritt 3.', style: ogStyle(10, Og.dim)),
            ],
          ),
        ),
      ],
    );
  }
}
