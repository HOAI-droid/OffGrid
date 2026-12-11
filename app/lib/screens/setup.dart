import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../l10n/strings.dart';

/// Einrichtung beim ersten Start: Sprache und Name, fertig. Die Grundkarte
/// ist eingebaut; echte Kartenpakete kommen spaeter (siehe FAHRPLAN).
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

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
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
