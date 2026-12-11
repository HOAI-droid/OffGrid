import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/device.dart';
import '../l10n/strings.dart';
import '../map/maps.dart';
import 'maps.dart';

/// Einrichtung beim ersten Start: Sprache und Name, danach (ueberspringbar)
/// eine Offline-Karte fuer die eigene Gegend.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.onDone, this.lang, this.onLang, this.maps, this.device});
  /// Mit dem gewaehlten Namen.
  final ValueChanged<String> onDone;

  /// Gewaehlte Sprache (null = wie das Geraet) und Umschalten.
  final Lang? lang;
  final ValueChanged<Lang?>? onLang;

  /// Danach (ueberspringbar): Karte fuer die eigene Gegend laden.
  final MapsService? maps;
  final Device? device;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _name = TextEditingController();

  /// Nach dem Namen: Kartenschritt (nur wenn Karten geladen werden koennen).
  bool _mapStep = false;

  void _done() {
    if (!_mapStep && (widget.maps?.available ?? false) && widget.device != null) {
      setState(() => _mapStep = true);
      return;
    }
    widget.onDone(_name.text);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    if (_mapStep) {
      return SafeArea(
        child: ListView(padding: const EdgeInsets.all(14), children: [
          DecodeText(tr.setupMapTitle, style: ogStyle(14, a, bold: true)),
          const SizedBox(height: 4),
          Text(tr.setupMapInfo, style: ogStyle(11, Og.dim)),
          const SizedBox(height: 10),
          MapChooser(maps: widget.maps!, device: widget.device!, onStarted: _done),
          const SizedBox(height: 8),
          OgButton(tr.mapsSkip, onTap: _done),
        ]),
      );
    }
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
              onSubmitted: (_) => _done(),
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
          const SizedBox(height: 8),
          OgButton(tr.done, onTap: _done, filled: true),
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
