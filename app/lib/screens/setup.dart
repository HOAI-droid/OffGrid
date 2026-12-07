import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../l10n/strings.dart';

/// Auswahl beim ersten Start: Kontinent -> Land -> Region, dann Kartenprofil.
/// Welt ist immer dabei; je naeher am eigenen Ort, desto genauer.
/// Kontinente und Laender als Kennung (Anzeige ueber `tr.places`), Regionen
/// mit ihrem eigenen Namen.
const regions = <String, Map<String, List<String>>>{
  'europe': {
    'germany': ['hessen', 'bayern', 'berlin', 'nrw', 'sachsen', 'hamburg', 'baden-württemberg', 'niedersachsen'],
    'austria': ['wien', 'tirol', 'steiermark', 'salzburg'],
    'switzerland': ['zürich', 'bern', 'graubünden', 'ticino'],
    'france': ['île-de-france', 'bretagne', 'provence', 'alsace'],
    'spain': ['madrid', 'cataluña', 'andalucía', 'valencia'],
    'portugal': ['lisboa', 'porto', 'algarve', 'madeira'],
    'turkey': ['istanbul', 'ankara', 'izmir', 'hatay'],
  },
  'africa': {
    'kenya': ['nairobi', 'mombasa', 'rift valley'],
    'morocco': ['casablanca', 'marrakech', 'tanger'],
    'mozambique': ['maputo', 'sofala', 'nampula'],
    'south-africa': ['western cape', 'gauteng', 'kwazulu-natal'],
  },
  'asia': {
    'japan': ['tokyo', 'osaka', 'hokkaido'],
    'india': ['delhi', 'maharashtra', 'kerala'],
    'philippines': ['luzon', 'visayas', 'mindanao'],
  },
  'north-america': {
    'usa': ['california', 'texas', 'florida', 'new york'],
    'canada': ['ontario', 'québec', 'british columbia'],
    'mexico': ['ciudad de méxico', 'jalisco', 'yucatán'],
    'haiti': ['ouest', 'sud', 'nord'],
  },
  'south-america': {
    'brazil': ['são paulo', 'rio de janeiro', 'amazonas', 'rio grande do sul'],
    'chile': ['santiago', 'valparaíso', 'patagonia'],
  },
  'oceania': {
    'australia': ['nsw', 'victoria', 'queensland'],
    'new-zealand': ['auckland', 'canterbury'],
  },
};

/// MB fuer [welt, kontinent, land, region] je Profil.
const profiles = <String, List<int>>{
  'eco': [4, 8, 20, 25],
  'normal': [4, 15, 45, 60],
  'detail': [4, 25, 90, 150],
};

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.onDone, this.lang, this.onLang});
  /// Mit dem gewaehlten Namen.
  final ValueChanged<String> onDone;

  /// Gewaehlte Sprache (null = wie das Geraet) und Umschalten.
  final Lang? lang;
  final ValueChanged<Lang?>? onLang;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _name = TextEditingController();

  void _done() => widget.onDone(_name.text);

  String? cont, country, state;
  String profile = 'normal';
  double progress = -1;
  Timer? _dl;

  void gps() => setState(() {
        cont = 'europe';
        country = 'germany';
        state = 'hessen';
      });

  void download() {
    final total = profiles[profile]!.reduce((a, b) => a + b);
    setState(() => progress = 0);
    _dl = Timer.periodic(const Duration(milliseconds: 100), (t) {
      setState(() => progress = (progress + 4 / total * 10).clamp(0, 1));
      if (progress >= 1) t.cancel();
    });
  }

  String _place(String id) => tr.places[id] ?? id;

  @override
  void dispose() {
    _name.dispose();
    _dl?.cancel();
    super.dispose();
  }

  Widget chips(List<String> items, String? sel, ValueChanged<String> on, [String Function(String)? label]) {
    final a = OgScope.of(context).accent;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final i in items)
          Semantics(
            button: true,
            selected: i == sel,
            child: InkWell(
              onTap: () => on(i),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
                decoration: BoxDecoration(color: i == sel ? a.o(.14) : null, border: Border.all(color: i == sel ? a : a.o(.25))),
                child: Text(i == sel ? '> ${label?.call(i) ?? i}' : label?.call(i) ?? i, style: ogStyle(12, i == sel ? Og.bright : Og.mid)),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final mb = profiles[profile]!;
    final total = mb.reduce((x, y) => x + y);
    final ready = state != null;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          if (widget.onLang != null) ...[
            LangPicker(lang: widget.lang, onPick: widget.onLang!),
            const SizedBox(height: 10),
          ],
          DecodeText(tr.setupTitle, style: ogStyle(14, a, bold: true)),
          const SizedBox(height: 4),
          Text(tr.setupInfo, style: ogStyle(11, Og.dim)),
          const SizedBox(height: 10),
          HatchPanel(
            title: tr.yourName,
            child: TextField(
              controller: _name,
              maxLength: 24,
              style: ogStyle(14, Og.bright),
              cursorColor: a,
              decoration: InputDecoration(
                isDense: true,
                counterText: '',
                hintText: tr.nameHint,
                hintStyle: ogStyle(12, Og.faint),
                prefixText: '> ',
                prefixStyle: ogStyle(14, a),
                border: InputBorder.none,
              ),
            ),
          ),
          OgButton(tr.gpsBtn, onTap: gps, semantic: tr.gpsSem),
          HatchPanel(
            title: tr.continent,
            child: chips(regions.keys.toList(), cont, (v) => setState(() {
                  cont = v;
                  country = state = null;
                }), _place),
          ),
          if (cont != null)
            HatchPanel(
              title: tr.country,
              child: chips(regions[cont]!.keys.toList(), country, (v) => setState(() {
                    country = v;
                    state = null;
                  }), _place),
            ),
          if (country != null)
            HatchPanel(
              title: tr.region,
              child: chips(regions[cont]![country]!, state, (v) => setState(() => state = v)),
            ),
          if (ready)
            HatchPanel(
              title: tr.profile,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  chips(profiles.keys.toList(), profile, (v) => setState(() => profile = v), (k) => tr.profileNames[k] ?? k),
                  const SizedBox(height: 8),
                  Text(tr.profileInfo[profile]!, style: ogStyle(11, Og.dim)),
                  const SizedBox(height: 8),
                  for (final (i, name) in [tr.world, _place(cont!), _place(country!), state!].indexed)
                    Text('${name.padRight(14)} ${'#' * (mb[i] / 10).ceil()} ${mb[i]} mb',
                        style: ogStyle(11, i == 3 ? a : Og.text)),
                  const SizedBox(height: 4),
                  Text(tr.total(total),
                      style: ogStyle(10, Og.dim)),
                ],
              ),
            ),
          if (ready && progress < 0)
            OgButton(tr.download(total), onTap: download, filled: true),
          if (progress >= 0) ...[
            Text('[${'#' * (progress * 30).round()}${'.' * (30 - (progress * 30).round())}] ${(progress * 100).round()}%',
                style: ogStyle(12, a)),
            const SizedBox(height: 8),
          ],
          if (progress >= 1) OgButton(tr.done, onTap: _done, filled: true),
          const SizedBox(height: 8),
          if (progress < 0) Center(child: TextButton(onPressed: _done, child: Text(tr.skip, style: ogStyle(11, Og.dim)))),
        ],
      ),
    );
  }
}

/// Sprachwahl: "wie das handy" oder eine feste Sprache.
class LangPicker extends StatelessWidget {
  const LangPicker({super.key, required this.lang, required this.onPick});
  final Lang? lang;
  final ValueChanged<Lang?> onPick;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    Widget chip(Lang? l, String label) {
      final sel = l == lang;
      return Semantics(
        button: true,
        selected: sel,
        child: InkWell(
          onTap: () => onPick(l),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
            decoration: BoxDecoration(color: sel ? a.o(.14) : null, border: Border.all(color: sel ? a : a.o(.25))),
            child: Text(sel ? '> $label' : label, style: ogStyle(12, sel ? Og.bright : Og.mid)),
          ),
        ),
      );
    }

    return Wrap(spacing: 6, runSpacing: 6, children: [
      chip(null, tr.languageAuto),
      for (final l in Lang.values) chip(l, l.label),
    ]);
  }
}
