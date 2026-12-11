import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../art/logos.dart';
import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../backend/session.dart';
import 'setup.dart';
import 'shell.dart';
import '../l10n/strings.dart';

class MeScreen extends StatefulWidget {
  const MeScreen({super.key, required this.store, this.session});
  final ChatStore store;

  /// Fuer die Sprachwahl; ohne Sitzung (Vorschau) keine Sprachwahl.
  final Session? session;

  @override
  State<MeScreen> createState() => _MeScreenState();
}

class _MeScreenState extends State<MeScreen> {
  Contact get me => widget.store.backend.contacts.first;
  late int style = me.logoStyle;
  late int variant = me.logoVariant;

  /// Logo/Name an den Kern geben (geht per HELLO an Nachbarn).
  void _apply({String? name}) => widget.store.setProfile(name ?? me.name, style, variant);

  Future<void> _rename(Color a) async {
    final c = TextEditingController(text: me.name);
    final n = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Og.bg,
        shape: RoundedRectangleBorder(side: BorderSide(color: a.o(.5))),
        title: Text('> ${tr.name}', style: ogStyle(14, a, bold: true)),
        content: TextField(
          controller: c,
          autofocus: true,
          maxLength: 24,
          style: ogStyle(14, Og.bright),
          cursorColor: a,
          onSubmitted: (v) => Navigator.pop(context, v),
          decoration: const InputDecoration(border: InputBorder.none, counterText: ''),
        ),
        actions: [OgButton('ok', onTap: () => Navigator.pop(context, c.text), filled: true, minHeight: 40)],
      ),
    );
    if (n != null && n.trim().isNotEmpty) setState(() => _apply(name: n.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final set = OgScope.of(context);
    final a = set.accent;
    return Column(
      children: [
        OgHeader('${tr.meTitle}: ${me.handle}'),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Center(child: LogoView(style: style, variant: variant, fontSize: 7)),
              const SizedBox(height: 6),
              Center(
                child: Semantics(
                  button: true,
                  label: tr.renameSem,
                  child: InkWell(
                    onTap: () => _rename(a),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: DecodeText('${me.handle} ~', style: ogStyle(16, Og.bright, bold: true)),
                    ),
                  ),
                ),
              ),
              Center(child: Text(me.fingerprint, style: ogStyle(11, Og.dim))),
              const SizedBox(height: 4),
              Center(
                child: Text(
                    techInfo
                        ? tr.logoInfo(tr.logoNames[style], variant.toRadixString(16))
                        : tr.logoShort(tr.logoNames[style]),
                    style: ogStyle(10, Og.faint)),
              ),
              HatchPanel(
                title: tr.logoStyle,
                child: GridView.count(
                  crossAxisCount: 4,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: 1.1,
                  children: [
                    for (var k = 0; k < logoStyles.length; k++)
                      Semantics(
                        button: true,
                        selected: k == style,
                        label: '${tr.logoStyle} ${tr.logoNames[k]}',
                        child: InkWell(
                          onTap: () => setState(() {
                            style = k;
                            _apply();
                          }),
                          child: Container(
                            margin: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: k == style ? a.o(.08) : null,
                              border: Border.all(color: k == style ? a : a.o(.15)),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Expanded(child: FittedBox(child: LogoView(style: k, variant: variant, cols: 25, rows: 15, fontSize: 5))),
                                Text(tr.logoNames[k], style: ogStyle(9, k == style ? Og.bright : Og.mid)),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Row(children: [
                Expanded(
                  child: OgButton(tr.newVariant,
                      onTap: () => setState(() {
                        variant = (variant * 2654435761 + 12345) & 0xfff;
                        _apply();
                      })),
                ),
              ]),
              HatchPanel(
                title: tr.appearance,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      for (final (i, e) in Og.accents.entries.indexed)
                        Semantics(
                          button: true,
                          selected: e.value == a,
                          label: tr.accentSem(tr.accentNames[i]),
                          child: InkWell(
                            onTap: () => set.accent = e.value,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                              decoration: BoxDecoration(border: Border.all(color: e.value.o(e.value == a ? 1 : .35))),
                              child: Text(tr.accentNames[i], style: ogStyle(11, e.value)),
                            ),
                          ),
                        ),
                    ]),
                    const SizedBox(height: 6),
                    _Toggle(tr.animation, set.animate, (v) => set.animate = v),
                    _Toggle(tr.scanlines, set.scanlines, (v) => set.scanlines = v),
                    if (widget.session case final ses?) ...[
                      _Toggle(tr.bigText, ses.bigText, ses.setBigText),
                      _Toggle(tr.normalCaseToggle, ses.cased, ses.setCased),
                      _Toggle(tr.techToggle, ses.tech, ses.setTech),
                    ],
                  ],
                ),
              ),
              if (widget.session case final ses?)
                HatchPanel(
                  title: tr.language,
                  child: LangPicker(lang: ses.lang, onPick: ses.setLanguage),
                ),
              HatchPanel(
                title: tr.helpTitle,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final e in tr.help.entries)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text.rich(
                          TextSpan(children: [
                            TextSpan(text: '${e.key}  ', style: ogStyle(12, a, bold: true)),
                            TextSpan(text: e.value, style: ogStyle(11, Og.mid)),
                          ]),
                          style: const TextStyle(height: 1.35),
                        ),
                      ),
                  ],
                ),
              ),
              if (widget.session case final ses? when ses.background.supported)
                HatchPanel(
                  title: tr.bgTitle,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Toggle(tr.bgToggle, ses.bgFunk, ses.setBgFunk),
                      Text(tr.bgInfo, style: ogStyle(10, Og.dim)),
                    ],
                  ),
                ),
              if (widget.store.backend.netState != null)
                HatchPanel(
                  title: tr.netTitle,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Toggle(tr.netToggle, widget.store.netOn, widget.store.setNetOn),
                      if (widget.store.netOn) _Toggle(tr.netMobileToggle, widget.store.netMobile, widget.store.setNetMobile),
                      Text(tr.netInfo, style: ogStyle(10, Og.dim)),
                      if (widget.store.netOn && widget.store.protect != Protect.normal) ...[
                        const SizedBox(height: 4),
                        Text(tr.netProtectOff, style: ogStyle(10, Og.amber)),
                      ],
                    ],
                  ),
                ),
              HatchPanel(
                title: tr.enduranceTitle,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Toggle(tr.enduranceToggle, widget.store.endurance, widget.store.setEndurance),
                    Text(tr.enduranceInfo, style: ogStyle(10, Og.dim)),
                  ],
                ),
              ),
              HatchPanel(
                title: tr.protectTitle,
                child: ProtectPanel(store: widget.store, session: widget.session),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle(this.label, this.value, this.onChanged);
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    return Semantics(
      toggled: value,
      label: label,
      child: InkWell(
        onTap: () => onChanged(!value),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(vertical: 6),
          alignment: Alignment.centerLeft,
          child: Text('[${value ? 'x' : ' '}] $label', style: ogStyle(12, value ? a : Og.mid)),
        ),
      ),
    );
  }
}

/// Schutzmodus: normal / leise / unsichtbar, dazu Schnell-Loeschen.
class ProtectPanel extends StatelessWidget {
  const ProtectPanel({super.key, required this.store, this.session});
  final ChatStore store;
  final Session? session;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final mode = store.protect;
    const colors = [null, Og.amber, Og.red];
    final ses = session;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: OgButton(tr.protectModes[i],
                    color: mode == i ? colors[i] ?? a : Og.text, selected: mode == i, minHeight: 34, fontSize: 11, onTap: () => store.setProtect(i)),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Text(tr.protectInfo[mode], style: ogStyle(11, Og.text)),
        const SizedBox(height: 4),
        Text(tr.protectWarn, style: ogStyle(10, Og.dim)),
        if (mode == Protect.quiet) ...[
          _Toggle(tr.protectBlink, store.quietBlink, store.setQuietBlink),
          Text(tr.protectBlinkInfo, style: ogStyle(10, Og.dim)),
        ],
        if (ses != null) ...[
          const SizedBox(height: 10),
          CalcStart(session: ses),
          const SizedBox(height: 8),
          _Toggle(tr.wipeShake, ses.shakeWipe, ses.setShakeWipe),
          Semantics(
            button: true,
            label: tr.wipeBtn,
            child: GestureDetector(
              onLongPress: ses.wipe,
              child: OgButton(tr.wipeBtn, color: Og.red, minHeight: 40, onTap: () {}),
            ),
          ),
          const SizedBox(height: 4),
          Text(tr.wipeInfo, style: ogStyle(10, Og.dim)),
        ],
      ],
    );
  }
}

/// Taschenrechner-Modus einschalten: Code waehlen (4-8 Ziffern), starten.
class CalcStart extends StatefulWidget {
  const CalcStart({super.key, required this.session});
  final Session session;

  @override
  State<CalcStart> createState() => _CalcStartState();
}

class _CalcStartState extends State<CalcStart> {
  bool open = false;
  final code = TextEditingController();
  String? error;

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OgButton(tr.calcBtn, color: a, minHeight: 38, selected: open, onTap: () => setState(() => open = !open)),
        if (open) ...[
          const SizedBox(height: 6),
          Text(tr.calcInfo, style: ogStyle(10, Og.dim)),
          TextField(
            controller: code,
            maxLength: 8,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: ogStyle(14, Og.bright),
            cursorColor: a,
            decoration: InputDecoration(
              isDense: true,
              prefixText: '> ',
              prefixStyle: ogStyle(14, a),
              hintText: tr.calcCodeHint,
              hintStyle: ogStyle(12, Og.faint),
              border: InputBorder.none,
              counterText: '',
            ),
          ),
          if (error != null) Text(error!, style: ogStyle(11, Og.red)),
          OgButton(tr.calcStart, color: a, minHeight: 38, onTap: () {
            if (!Session.validCode(code.text)) {
              setState(() => error = tr.calcBadCode);
              return;
            }
            widget.session.startCalc(code.text);
          }),
        ],
      ],
    );
  }
}
