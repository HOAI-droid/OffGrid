import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/device.dart';
import '../l10n/strings.dart';
import '../map/maps.dart';
import 'maps.dart';
import 'shell.dart' show OgHeader;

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
    Widget page(String title, List<Widget> children) => Column(
      children: [
        OgHeader(title),
        Expanded(
          child: SafeArea(
            top: false,
            child: ListView(padding: const EdgeInsets.all(14), children: children),
          ),
        ),
      ],
    );
    if (_mapStep) {
      return page(tr.setupMapTitle, [
        Text(tr.setupMapInfo, style: ogStyle(11, Og.dim)),
        const SizedBox(height: 10),
        MapChooser(maps: widget.maps!, device: widget.device!, onStarted: _done),
        const SizedBox(height: 8),
        OgButton(tr.mapsSkip, onTap: _done),
      ]);
    }
    return page(tr.setupTitle, [
      Text(tr.setupInfo, style: ogStyle(11, Og.dim)),
      if (widget.onLang != null)
        HatchPanel(
          title: tr.language,
          child: LangPicker(lang: widget.lang, onPick: widget.onLang!),
        ),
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
    ]);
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
    // wie in der Vorlage: Ankreuzliste, zweispaltig, die Wahl mit "> [x]"
    Widget row(Lang? l, String label) {
      final sel = l == lang;
      return Semantics(
        button: true,
        selected: sel,
        child: InkWell(
          onTap: () => onPick(l),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.centerLeft,
            child: Text(
              '${sel ? '>' : ' '} [${sel ? 'x' : ' '}] $label',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ogStyle(12, sel ? a : Og.text),
            ),
          ),
        ),
      );
    }

    final items = [row(null, tr.languageAuto), for (final l in Lang.values) row(l, l.label)];
    final half = (items.length + 1) ~/ 2;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: items.sublist(0, half)),
        ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: items.sublist(half)),
        ),
      ],
    );
  }
}
