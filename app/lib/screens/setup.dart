import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';

/// Auswahl beim ersten Start: Kontinent -> Land -> Bundesland, dann Kartenprofil.
/// Welt ist immer dabei; je naeher am eigenen Ort, desto genauer.
const regions = <String, Map<String, List<String>>>{
  'europa': {
    'deutschland': ['hessen', 'bayern', 'berlin', 'nrw', 'sachsen', 'hamburg', 'bw', 'niedersachsen'],
    'oesterreich': ['wien', 'tirol', 'steiermark', 'salzburg'],
    'schweiz': ['zuerich', 'bern', 'graubuenden', 'tessin'],
    'frankreich': ['ile-de-france', 'bretagne', 'provence', 'elsass'],
  },
  'afrika': {
    'kenia': ['nairobi', 'mombasa', 'rift valley'],
    'marokko': ['casablanca', 'marrakesch', 'tanger'],
    'suedafrika': ['western cape', 'gauteng', 'kwazulu-natal'],
  },
  'asien': {
    'japan': ['tokio', 'osaka', 'hokkaido'],
    'indien': ['delhi', 'maharashtra', 'kerala'],
  },
  'nordamerika': {
    'usa': ['kalifornien', 'texas', 'new york', 'colorado'],
    'kanada': ['ontario', 'quebec', 'british columbia'],
  },
  'suedamerika': {
    'brasilien': ['sao paulo', 'rio', 'amazonas'],
    'chile': ['santiago', 'patagonien'],
  },
  'ozeanien': {
    'australien': ['nsw', 'victoria', 'queensland'],
    'neuseeland': ['auckland', 'canterbury'],
  },
};

/// MB fuer [welt, kontinent, land, bundesland] je Profil.
const profiles = <String, List<int>>{
  'sparsam': [4, 8, 20, 25],
  'normal': [4, 15, 45, 60],
  'detail': [4, 25, 90, 150],
};

const profileInfo = {
  'sparsam': 'grenzen, staedte, hauptstrassen',
  'normal': 'dazu alle strassen, wege, gewaesser',
  'detail': 'dazu gebaeude, hoehenlinien, pois',
};

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.onDone});
  /// Mit dem gewaehlten Namen.
  final ValueChanged<String> onDone;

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
        cont = 'europa';
        country = 'deutschland';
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

  @override
  void dispose() {
    _name.dispose();
    _dl?.cancel();
    super.dispose();
  }

  Widget chips(List<String> items, String? sel, ValueChanged<String> on) {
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
                child: Text(i == sel ? '> $i' : i, style: ogStyle(12, i == sel ? Og.bright : Og.mid)),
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
          DecodeText('> einrichtung / offline-karten', style: ogStyle(14, a, bold: true)),
          const SizedBox(height: 4),
          Text('welt ist immer dabei. je naeher an dir, desto genauer.', style: ogStyle(11, Og.dim)),
          const SizedBox(height: 10),
          HatchPanel(
            title: '0 dein name',
            child: TextField(
              controller: _name,
              maxLength: 24,
              style: ogStyle(14, Og.bright),
              cursorColor: a,
              decoration: InputDecoration(
                isDense: true,
                counterText: '',
                hintText: 'z. b. anna (nicht eindeutig, das ist ok)',
                hintStyle: ogStyle(12, Og.faint),
                prefixText: '> ',
                prefixStyle: ogStyle(14, a),
                border: InputBorder.none,
              ),
            ),
          ),
          OgButton('[ gps: standort bestimmen ]', onTap: gps, semantic: 'Standort per GPS bestimmen'),
          HatchPanel(
            title: '1 kontinent',
            child: chips(regions.keys.toList(), cont, (v) => setState(() {
                  cont = v;
                  country = state = null;
                })),
          ),
          if (cont != null)
            HatchPanel(
              title: '2 land',
              child: chips(regions[cont]!.keys.toList(), country, (v) => setState(() {
                    country = v;
                    state = null;
                  })),
            ),
          if (country != null)
            HatchPanel(
              title: '3 region',
              child: chips(regions[cont]![country]!, state, (v) => setState(() => state = v)),
            ),
          if (ready)
            HatchPanel(
              title: '4 profil',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  chips(profiles.keys.toList(), profile, (v) => setState(() => profile = v)),
                  const SizedBox(height: 8),
                  Text(profileInfo[profile]!, style: ogStyle(11, Og.dim)),
                  const SizedBox(height: 8),
                  for (final (i, name) in ['welt', cont!, country!, state!].indexed)
                    Text('${name.padRight(14)} ${'#' * (mb[i] / 10).ceil()} ${mb[i]} mb',
                        style: ogStyle(11, i == 3 ? a : Og.text)),
                  const SizedBox(height: 4),
                  Text('summe ~$total mb · spaeter mehr nachladen, auch per wlan von handy zu handy',
                      style: ogStyle(10, Og.dim)),
                ],
              ),
            ),
          if (ready && progress < 0)
            OgButton('[ herunterladen · $total mb ]', onTap: download, filled: true),
          if (progress >= 0) ...[
            Text('[${'#' * (progress * 30).round()}${'.' * (30 - (progress * 30).round())}] ${(progress * 100).round()}%',
                style: ogStyle(12, a)),
            const SizedBox(height: 8),
          ],
          if (progress >= 1) OgButton('[ fertig ]', onTap: _done, filled: true),
          const SizedBox(height: 8),
          if (progress < 0) Center(child: TextButton(onPressed: _done, child: Text('ueberspringen', style: ogStyle(11, Og.dim)))),
        ],
      ),
    );
  }
}
