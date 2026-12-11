// Erzeugt das Titelbild fuer die README (docs/img/banner.png) mit der echten
// ASCII-Engine der App.  Neu erzeugen:  flutter test test/banner_test.dart --update-goldens
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offgrid/art/logos.dart';
import 'package:offgrid/ascii/theme.dart';

const _title = r'''
  ___   _____  _____   ____  ____   ___  ____
 / _ \ |  ___||  ___| / ___||  _ \ |_ _||  _ \
| | | || |_   | |_   | |  _ | |_) | | | | | | |
| |_| ||  _|  |  _|  | |_| ||  _ <  | | | |_| |
 \___/ |_|    |_|     \____||_| \_\|___||____/''';

const _mesh = r'''
 [anna]~~ble~~[ben]~~lora~~[cara]
    \                        /
     ~~wlan~~[camp]~~ble~~~~
''';

void main() {
  testWidgets('banner', (t) async {
    final l = FontLoader(Og.font)
      ..addFont(rootBundle.load('assets/fonts/JetBrainsMono-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/JetBrainsMono-Light.ttf'))
    ..addFont(rootBundle.load('assets/fonts/JetBrainsMono-ExtraBold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/JetBrainsMono-Bold.ttf'));
    await l.load();
    t.view.physicalSize = const Size(1280, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = OgSettings()..animate = false;
    final a = s.accent;
    await t.pumpWidget(
      OgScope(
        settings: s,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Container(
            color: Og.bg,
            padding: const EdgeInsets.fromLTRB(56, 48, 40, 40),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _title,
                        style: ogStyle(22, a, bold: true, height: 1.1).copyWith(shadows: [Shadow(color: a, blurRadius: 14)]),
                      ),
                      const SizedBox(height: 22),
                      Text('> messenger ohne netz_', style: ogStyle(30, Og.bright, bold: true)),
                      const SizedBox(height: 14),
                      Text(
                        'handy zu handy über bluetooth, wlan und lora.\n'
                        'multihop-mesh · ende-zu-ende verschlüsselt ·\n'
                        'nachrichten warten bis zu 24 h im netz.',
                        style: ogStyle(19, Og.mid, height: 1.45),
                      ),
                      const Spacer(),
                      Text(_mesh, style: ogStyle(17, a.o(.75), height: 1.3)),
                      Text('ios · android · oberfläche komplett in ascii', style: ogStyle(15, Og.dim)),
                    ],
                  ),
                ),
                Column(
                  children: [
                    const SizedBox(height: 8),
                    const LogoView(style: 6, variant: 0xb6e, cols: 45, rows: 27, fontSize: 12.5),
                    const SizedBox(height: 10),
                    Text('anna#9b6e', style: ogStyle(16, Og.bright, bold: true)),
                    Text(
                      '>>> gelesen',
                      style: ogStyle(14, a).copyWith(shadows: [Shadow(color: a, blurRadius: 8)]),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await t.pump();
    await expectLater(find.byType(Container).first, matchesGoldenFile('../../docs/img/banner.png'));
  });
}
