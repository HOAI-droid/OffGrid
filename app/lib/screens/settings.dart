import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../backend/session.dart';
import '../l10n/strings.dart';
import '../map/map_scene.dart';
import '../map/raster.dart';
import 'map.dart' show markSymbol, pointColor;
import 'me.dart' show CalcStart;
import 'mesh.dart' show TechPanels, WlanPanel;
import 'pages.dart';
import 'setup.dart' show LangPicker;
import 'shell.dart';

/// Alle Einstellungen in fuenf Gruppen; rechts steht, was gerade gilt.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.session, this.from});
  final Session session;

  /// Von welchem Reiter aus geoeffnet; dorthin geht es zurueck.
  final String? from;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([session, session.maps]),
    builder: (context, _) {
      final s = session.store, b = s.backend, t = transportsOf(b);
      final accent = OgScope.of(context).accent;
      final color = tr.accentNames[Og.accents.values.toList().indexOf(accent).clamp(0, tr.accentNames.length - 1)];
      String on(bool v) => v ? tr.valOn : tr.valOff;
      Widget row(String label, SubPage p, [String? value]) => OgLink(label, trailing: value, onTap: () => Shell.open(context, p));
      Widget group(String title, List<Widget> rows) => HatchPanel(
        title: title,
        top: 24,
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
      );
      return SubScreen(
        title: tr.settingsTitle,
        lined: true,
        trail: '> ${from ?? tr.tabs[3].substring(2)} > ${tr.settingsTitle}',
        children: [
          group(tr.grpGeneral, [
            row(tr.setLang, SubPage.lang, session.lang?.label ?? tr.languageAuto),
            row(tr.appearance, SubPage.look, color),
            row(tr.setPower, SubPage.power),
          ]),
          group(tr.grpSecurity, [
            row(tr.setCalc, SubPage.calc, on(session.calc)),
            OgLink(tr.setShake, trailing: on(session.shakeWipe), onTap: () => session.setShakeWipe(!session.shakeWipe)),
            if (session.shakeWipe) Text(tr.wipeInfo, style: ogMeta(Og.red)),
            row(tr.pageBackup, SubPage.backup),
          ]),
          group(tr.grpConnect, [
            if (b.netState != null) row(tr.netTitle, SubPage.net, on(s.netOn)),
            row(tr.pageLora, SubPage.lora, t.lora ? tr.connected : tr.notConnected),
            if (session.wlan != null) row(tr.wifi, SubPage.wlan, on(t.wlan)),
          ]),
          group(tr.grpMaps, [
            row(tr.pageMaps, SubPage.maps, session.maps.available ? tr.mapsCount(session.maps.packs.length) : null),
            row(tr.pageLegend, SubPage.legend),
          ]),
          group(tr.grpMore, [
            if (!kIsWeb) row(tr.setShare, SubPage.share),
            row(tr.pageMedia, SubPage.audio),
            row(tr.techTitle, SubPage.tech),
            row(tr.helpTitle, SubPage.help),
          ]),
        ],
      );
    },
  );
}

class LangPage extends StatelessWidget {
  const LangPage({super.key, required this.session});
  final Session session;

  @override
  Widget build(BuildContext context) => SubScreen(
    title: tr.setLang,
    lined: true,
    children: [
      HatchPanel(
        title: tr.langSelector,
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
        child: LangPicker(lang: session.lang, onPick: session.setLanguage),
      ),
    ],
  );
}

/// Farbe, Animationen, Schriftgroesse, Schreibung.
class LookPage extends StatelessWidget {
  const LookPage({super.key, required this.session});
  final Session session;

  @override
  Widget build(BuildContext context) {
    final set = OgScope.of(context), ses = session;
    return SubScreen(
      title: tr.appearance,
      lined: true,
      children: [
        HatchPanel(
          title: tr.appearance,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 14,
                children: [
                  for (final (i, e) in Og.accents.entries.indexed)
                    Semantics(
                      button: true,
                      selected: e.value == set.accent,
                      label: tr.accentSem(tr.accentNames[i]),
                      child: InkWell(
                        onTap: () => set.accent = e.value,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 40),
                          child: Align(
                            widthFactor: 1,
                            heightFactor: 1,
                            child: Text('[${e.value == set.accent ? '■' : ' '}] ${tr.accentNames[i]}', style: ogStyle(13, e.value)),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              OgTick(tr.animation, set.animate, onTap: () => set.animate = !set.animate),
              OgTick(tr.scanlines, set.scanlines, onTap: () => set.scanlines = !set.scanlines),
              OgTick(tr.bigText, ses.bigText, onTap: () => ses.setBigText(!ses.bigText)),
              OgTick(tr.normalCaseToggle, ses.cased, onTap: () => ses.setCased(!ses.cased)),
            ],
          ),
        ),
      ],
    );
  }
}

class CalcPage extends StatelessWidget {
  const CalcPage({super.key, required this.session});
  final Session session;

  @override
  Widget build(BuildContext context) => SubScreen(
    title: tr.setCalc,
    lined: true,
    children: [
      HatchPanel(
        title: tr.setCalc,
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
        child: CalcStart(session: session, open: true),
      ),
    ],
  );
}

class NetPage extends StatelessWidget {
  const NetPage({super.key, required this.session});
  final Session session;

  @override
  Widget build(BuildContext context) {
    final s = session.store, b = s.backend;
    return SubScreen(
      title: tr.netTitle,
      lined: true,
      children: [
        HatchPanel(
          title: tr.netTitle,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OgTick(tr.netToggle, s.netOn, onTap: () => s.setNetOn(!s.netOn)),
              if (s.netOn) OgTick(tr.netMobileToggle, s.netMobile, onTap: () => s.setNetMobile(!s.netMobile)),
              Text(tr.netInfo, style: ogMeta(Og.mid)),
              if (b.netState case final n?)
                Text(b.netOn && b.protect == Protect.normal ? tr.netLine(n.up, n.total) : tr.netLineOff, style: ogMeta(Og.text)),
              if (s.netOn && s.protect != Protect.normal) Text(tr.netProtectOff, style: ogMeta(Og.amber)),
            ],
          ),
        ),
      ],
    );
  }
}

class WlanPage extends StatelessWidget {
  const WlanPage({super.key, required this.session});
  final Session session;

  @override
  Widget build(BuildContext context) => SubScreen(
    title: tr.wifi,
    lined: true,
    children: [WlanPanel(backend: session.store.backend)],
  );
}

class TechPage extends StatelessWidget {
  const TechPage({super.key, required this.session});
  final Session session;

  @override
  Widget build(BuildContext context) => SubScreen(
    title: tr.techTitle,
    lined: true,
    children: [
      const SizedBox(height: 14),
      Text(session.store.backend.status, style: ogMeta(Og.mid)),
      OgTick(tr.techToggle, session.tech, onTap: () => session.setTech(!session.tech)),
      TechPanels(store: session.store),
    ],
  );
}

/// Begriffe erklaert, zuerst die drei Schutzstufen.
class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  @override
  Widget build(BuildContext context) => SubScreen(
    title: tr.helpTitle,
    lined: true,
    children: [
      HatchPanel(
        title: tr.protectTitle,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < 3; i++) _Term(tr.protectModes[i], inCase(tr.protectPoints[i].join(' '))),
            Text(tr.protectWarn, style: ogMeta(Og.mid)),
          ],
        ),
      ),
      HatchPanel(
        title: tr.helpTitle,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final e in tr.help.entries) _Term(e.key, e.value)]),
      ),
    ],
  );
}

class _Term extends StatelessWidget {
  const _Term(this.word, this.text);
  final String word, text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$word  ',
            style: const TextStyle(color: Og.text),
          ),
          TextSpan(text: text),
        ],
      ),
      style: ogMeta(Og.mid),
    ),
  );
}

/// Was die Zeichen und Linien auf der Karte bedeuten.
class LegendPage extends StatelessWidget {
  const LegendPage({super.key});

  @override
  Widget build(BuildContext context) {
    Widget line(Widget mark, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 46,
            child: Align(alignment: Alignment.centerLeft, child: mark),
          ),
          Expanded(child: Text(text, style: ogStyle(13, Og.text))),
        ],
      ),
    );
    Widget sign(PoiSign s) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(border: Border.all(color: Color.lerp(Og.bg, s.color, .6)!)),
      child: Text(s.sign, style: ogStyle(13, s.color, bold: true, height: 1.2)),
    );
    Widget bar(Color c, double h) => Container(width: 32, height: h, color: c);
    Widget area(List<(MapPattern, Color)> looks, [Color? edge]) =>
        CustomPaint(size: const Size(40, 24), painter: _AreaSwatch(looks, edge, MediaQuery.devicePixelRatioOf(context)));
    Widget dashes(Color c, double w, double gap) => SizedBox(
      width: 32,
      child: Row(
        children: [
          for (var x = 0.0; x + w + gap <= 32; x += w + gap) ...[Container(width: w, height: 1.6, color: c), SizedBox(width: gap)],
        ],
      ),
    );
    final ways = [
      bar(MapColors.motorway, 5),
      bar(MapColors.primary, 4),
      bar(MapColors.secondary, 3),
      bar(MapColors.minor, 3),
      dashes(MapColors.path, 3, 2.8),
      dashes(MapColors.rail, 6, 2.6),
      area(const [(MapPattern.water, MapColors.water), (MapPattern.waterSigns, MapColors.waterSign)], MapColors.shore),
      area(const [(MapPattern.wood, MapColors.wood), (MapPattern.woodSigns, MapColors.woodSign)]),
      area(const [(MapPattern.house, MapColors.house)]),
    ];
    return SubScreen(
      title: tr.pageLegend,
      lined: true,
      children: [
        HatchPanel(
          title: tr.legendPlaces,
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
          child: Column(children: [for (final (i, s) in poiSigns.indexed) line(sign(s), tr.legendPoi[i])]),
        ),
        HatchPanel(
          title: tr.legendWays,
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
          child: Column(children: [for (final (i, w) in ways.indexed) line(w, tr.legendLines[i])]),
        ),
        HatchPanel(
          title: tr.legendMarks,
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              line(Text('[*]', style: ogStyle(13, OgScope.of(context).accent)), tr.youHere),
              line(Text('!!', style: ogStyle(13, Og.red)), 'SOS'),
              for (var k = 0; k < MarkKinds.count; k++) line(Text(markSymbol(k), style: ogStyle(13, pointColor(k))), tr.markKinds[k]),
              const SizedBox(height: 6),
              Text(tr.legendHow, style: ogMeta(Og.mid)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Muster einer Flaeche, genau wie auf der Karte.
class _AreaSwatch extends CustomPainter {
  const _AreaSwatch(this.looks, this.edge, this.dpr);
  final List<(MapPattern, Color)> looks;
  final Color? edge;
  final double dpr;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    for (final (p, c) in looks) {
      MapRaster.fill(canvas, r, p, c, (x) => x.drawRect(r, Paint()), dpr: dpr);
    }
    if (edge case final e?) {
      canvas.drawRect(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = e,
      );
    }
  }

  @override
  bool shouldRepaint(_AreaSwatch old) => old.dpr != dpr;
}
