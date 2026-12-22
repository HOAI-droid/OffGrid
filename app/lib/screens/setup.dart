import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/device.dart';
import '../backend/session.dart';
import '../l10n/strings.dart';
import '../map/maps.dart';
import 'maps.dart';
import 'shell.dart' show OgHeader, StatusRow;
import 'transfer.dart' show RestorePanel;

/// Einrichtung beim ersten Start auf einer Seite: Sprache, Name, Logo-Stil und
/// (freiwillig) eine Offline-Karte fuer die eigene Gegend.
class SetupScreen extends StatefulWidget {
  const SetupScreen({
    super.key,
    required this.onDone,
    this.lang,
    this.onLang,
    this.maps,
    this.device,
    this.logo = 0,
    this.onLogo,
    this.bleOk = true,
    this.session,
  });

  /// Mit dem gewaehlten Namen.
  final ValueChanged<String> onDone;

  /// Gewaehlte Sprache (null = wie das Geraet) und Umschalten.
  final Lang? lang;
  final ValueChanged<Lang?>? onLang;

  /// Karte fuer die eigene Gegend laden (nur wenn Karten geladen werden koennen).
  final MapsService? maps;
  final Device? device;

  /// Logo-Stil und Umschalten auf den naechsten.
  final int logo;
  final ValueChanged<int>? onLogo;
  final bool bleOk;

  /// Zum Einspielen einer Sicherung (Umzug auf dieses Handy).
  final Session? session;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _name = TextEditingController();
  final _map = GlobalKey<MapChooserState>();
  late int _logo = widget.logo;
  bool _restore = false;

  Future<void> _done() async {
    await _map.currentState?.start();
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
    final fs = MediaQuery.textScalerOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StatusRow([('BLE:${widget.bleOk ? 'OK' : '!'}', widget.bleOk ? Og.mid : Og.red), (tr.statusSetup, Og.mid)]),
        MediaQuery.removePadding(context: context, removeTop: true, child: OgHeader(tr.setupTitle, upper: false)),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(OgSp.lg, 20, OgSp.lg, 20 + MediaQuery.paddingOf(context).bottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(tr.setupWelcome, style: ogStyle(13, Og.text)),
                if (widget.onLang != null)
                  HatchPanel(
                    title: '[ ${tr.langHead} ]',
                    upper: false,
                    padding: const EdgeInsets.fromLTRB(14, 5, 14, 8),
                    child: LangPicker(lang: widget.lang, onPick: widget.onLang!, mark: 'X'),
                  ),
                HatchPanel(
                  title: '[ ${tr.nameHead} ]',
                  upper: false,
                  top: 26,
                  padding: const EdgeInsets.fromLTRB(14, 5, 14, 9),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('${tr.inputLabel} ', style: ogStyle(13, Og.text)),
                          Expanded(
                            child: OgInput(
                              controller: _name,
                              hint: tr.nameHint,
                              maxLength: 24,
                              onSubmitted: (_) => FocusScope.of(context).unfocus(),
                            ),
                          ),
                        ],
                      ),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: '${tr.keyLine} '),
                            TextSpan(
                              text: 'Ed25519 OK',
                              style: TextStyle(color: a),
                            ),
                          ],
                        ),
                        style: ogStyle(13, Og.text),
                      ),
                      if (widget.onLogo != null)
                        Row(
                          children: [
                            Text('${tr.logoLine} ', style: ogStyle(13, Og.text)),
                            Flexible(
                              child: Semantics(
                                button: true,
                                label: tr.logoStyle,
                                child: InkWell(
                                  onTap: () {
                                    setState(() => _logo = (_logo + 1) % tr.logoNames.length);
                                    widget.onLogo!(_logo);
                                  },
                                  child: Container(
                                    height: 48,
                                    alignment: Alignment.centerLeft,
                                    child: Container(
                                      height: fs.scale(OgType.body) + 17,
                                      padding: const EdgeInsets.symmetric(horizontal: 9),
                                      decoration: BoxDecoration(
                                        color: Og.panel,
                                        border: Border.all(color: Og.frame, width: 1.2),
                                      ),
                                      child: Align(
                                        widthFactor: 1,
                                        child: Text('[ ${tr.logoNames[_logo]} ◆ ]', style: ogStyle(13, Og.text)),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                if ((widget.maps?.available ?? false) && widget.device != null)
                  HatchPanel(
                    title: '[ ${tr.mapHead} ]',
                    upper: false,
                    top: 26,
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
                    child: MapChooser(key: _map, maps: widget.maps!, device: widget.device!, embedded: true),
                  ),
                const SizedBox(height: 20),
                OgButton(tr.finish, onTap: _done, filled: true, minHeight: 37),
                if (widget.session != null) ...[
                  OgButton(tr.setupRestore, selected: _restore, onTap: () => setState(() => _restore = !_restore)),
                  if (_restore)
                    HatchPanel(
                      title: '[ ${tr.restoreTitle} ]',
                      upper: false,
                      top: 14,
                      padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
                      child: RestorePanel(session: widget.session!, setup: true),
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Sprachwahl: "wie das handy" oder eine feste Sprache; die Wahl als `> [x]`.
class LangPicker extends StatelessWidget {
  const LangPicker({super.key, required this.lang, required this.onPick, this.mark = 'x'});
  final Lang? lang;
  final ValueChanged<Lang?> onPick;
  final String mark;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      OgTick(tr.languageAuto, lang == null, arrow: true, mark: mark, onTap: () => onPick(null)),
      for (final l in Lang.values) OgTick(l.label, lang == l, arrow: true, mark: mark, onTap: () => onPick(l)),
    ],
  );
}
