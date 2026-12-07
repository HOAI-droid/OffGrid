import 'package:material_ui/material_ui.dart';

import '../art/logos.dart';
import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import 'shell.dart';

class MeScreen extends StatefulWidget {
  const MeScreen({super.key, required this.me});
  final Contact me;

  @override
  State<MeScreen> createState() => _MeScreenState();
}

class _MeScreenState extends State<MeScreen> {
  late int style = widget.me.logoStyle;
  late int variant = widget.me.logoVariant;

  @override
  Widget build(BuildContext context) {
    final set = OgScope.of(context);
    final a = set.accent;
    return Column(
      children: [
        const OgHeader('> ich'),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Center(child: LogoView(style: style, variant: variant, fontSize: 7)),
              const SizedBox(height: 6),
              Center(child: DecodeText(widget.me.handle, style: ogStyle(16, Og.bright, bold: true))),
              Center(child: Text(widget.me.fingerprint, style: ogStyle(11, Og.dim))),
              const SizedBox(height: 4),
              Center(
                child: Text('logo: ${logoStyles[style]} · v${variant.toRadixString(16)} · 2 b, einmal uebertragen',
                    style: ogStyle(10, Og.faint)),
              ),
              HatchPanel(
                title: 'logo-stil',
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
                        label: 'Logo-Stil ${logoStyles[k]}',
                        child: InkWell(
                          onTap: () => setState(() => style = k),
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
                                Text(logoStyles[k], style: ogStyle(9, k == style ? Og.bright : Og.mid)),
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
                  child: OgButton('[ # neue variante ]',
                      onTap: () => setState(() => variant = (variant * 2654435761 + 12345) & 0xfff)),
                ),
              ]),
              HatchPanel(
                title: 'darstellung',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      for (final e in Og.accents.entries)
                        Semantics(
                          button: true,
                          selected: e.value == a,
                          label: 'Akzentfarbe ${e.key}',
                          child: InkWell(
                            onTap: () => set.accent = e.value,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                              decoration: BoxDecoration(border: Border.all(color: e.value.o(e.value == a ? 1 : .35))),
                              child: Text(e.key, style: ogStyle(11, e.value)),
                            ),
                          ),
                        ),
                    ]),
                    const SizedBox(height: 6),
                    _Toggle('animation', set.animate, (v) => set.animate = v),
                    _Toggle('scanlines', set.scanlines, (v) => set.scanlines = v),
                  ],
                ),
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
          height: 44,
          alignment: Alignment.centerLeft,
          child: Text('[${value ? 'x' : ' '}] $label', style: ogStyle(12, value ? a : Og.mid)),
        ),
      ),
    );
  }
}
