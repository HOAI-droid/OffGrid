import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import 'shell.dart';

const _world = r'''
        _,--._           ___,---.__
   ,--''      `--.  __,-'           `-._
  (    nord-      ) /    europa  asien  `.
   `.  amerika  ,' (   .                  )
     `--.  ,---'    `-' afrika    _,----'
        |  \          \       ,  /
        \ sued-        \    ,'  (  .-.
         \ amerika      `--'     `' ozeanien
          `.  /
            `'                           ''';

/// Platzhalter: Offline-Karte (Schritt 4: Kartenpakete, Braille-Renderer).
class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    return Column(
      children: [
        const OgHeader('> karte'),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Frames(
                  builder: (context, f) => Text(
                    _world.replaceFirst('europa', f % 10 < 5 ? 'europa' : 'EUROPA'),
                    style: ogStyle(11, a, height: 1.15),
                  ),
                ),
              ),
              HatchPanel(
                title: 'kartenpakete',
                child: Text(
                  'welt          4 mb   da\n'
                  'europa       15 mb   da\n'
                  'deutschland  45 mb   da\n'
                  'hessen       60 mb   da\n'
                  '\n'
                  '[ pakete nachladen ]  [ per wlan teilen ]',
                  style: ogStyle(12, Og.text, height: 1.4),
                ),
              ),
              Text('zoombare braille-karte und gps folgen in schritt 4.', style: ogStyle(10, Og.dim)),
            ],
          ),
        ),
      ],
    );
  }
}
