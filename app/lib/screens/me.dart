import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../art/wordmarks.dart';
import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../backend/session.dart';
import '../l10n/strings.dart';
import 'attach_ui.dart' show ogDialog;
import 'mesh.dart' show TransportLine;
import 'pages.dart' show transportsOf;
import 'shell.dart';

/// Ich: Schriftzug des Logos, Schutzmodus, Notfall-Befehle, Schluessel;
/// darunter die Einstellungen und die Unterseiten.
class MeScreen extends StatefulWidget {
  const MeScreen({super.key, required this.store, this.session});
  final ChatStore store;

  /// Ohne Sitzung (Vorschau) keine Sprachwahl, kein Loeschen.
  final Session? session;

  @override
  State<MeScreen> createState() => _MeScreenState();
}

class _MeScreenState extends State<MeScreen> {
  Contact get me => widget.store.backend.contacts.first;

  Future<void> _rename() async {
    final c = TextEditingController(text: me.name);
    final n = await ogDialog<String>(
      context,
      tr.name,
      (context, set) => SizedBox(
        width: 326,
        child: OgInput(controller: c, autofocus: true, maxLength: 24, onSubmitted: (v) => Navigator.pop(context, v)),
      ),
      actions: (context) => [OgButton('ok', bare: true, color: OgScope.of(context).accent, onTap: () => Navigator.pop(context, c.text))],
    );
    // das Logo bleibt, der Name geht per HELLO an die Nachbarn
    if (n != null && n.trim().isNotEmpty) setState(() => widget.store.setProfile(n.trim(), me.logoStyle, me.logoVariant));
  }

  @override
  Widget build(BuildContext context) {
    final set = OgScope.of(context);
    final a = set.accent;
    final s = widget.store, b = s.backend, ses = widget.session;
    final logo = tr.logoNames[me.logoStyle];
    final info = '${me.fingerprint} · ${tr.logoShort(logo)}';
    final fp = [
      for (final g in me.fingerprint.toUpperCase().split(' ')) ...[g.substring(0, g.length ~/ 2), g.substring(g.length ~/ 2)],
    ].join(':');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OgHeader('${ogUpper(tr.meTitle.replaceFirst('> ', ''))}: ${me.handle}', sub: Text(info)),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(OgSp.lg, 22, OgSp.lg, OgSp.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wordmark(logo),
                const SizedBox(height: 16),
                Text(info, textAlign: TextAlign.center, style: ogStyle(13, Og.mid)),
                HatchPanel(
                  title: tr.protectTitle,
                  top: 34,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                  child: ProtectPanel(store: s),
                ),
                if (ses != null)
                  HatchPanel(
                    title: tr.quickCmds,
                    upper: false,
                    top: 32,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 7),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        OgButton(tr.shakeBtn, selected: ses.shakeWipe, onTap: () => ses.setShakeWipe(!ses.shakeWipe)),
                        if (ses.shakeWipe) Text(tr.wipeInfo, style: ogMeta(Og.red)),
                        CalcStart(session: ses),
                      ],
                    ),
                  ),
                HatchPanel(
                  title: tr.identityTitle,
                  upper: false,
                  top: 30,
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TransportLine(transportsOf(b), offline: true),
                      const SizedBox(height: 5),
                      Text('Fingerprint: $fp', style: ogStyle(13, Og.text)),
                    ],
                  ),
                ),
                HatchPanel(
                  title: tr.moreTitle,
                  upper: false,
                  top: 30,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Column(
                    children: [
                      Semantics(
                        label: tr.renameSem,
                        child: OgLink('${tr.nameLabel} ${me.name}', onTap: _rename),
                      ),
                      if (ses != null) ...[
                        OgLink(tr.pageLink, onTap: () => Shell.open(context, SubPage.link)),
                        OgLink(tr.pageBackup, onTap: () => Shell.open(context, SubPage.backup)),
                        OgLink(tr.pageLogo, onTap: () => Shell.open(context, SubPage.audio)),
                        OgLink(tr.pagePower, onTap: () => Shell.open(context, SubPage.power)),
                        OgLink(tr.pageLora, onTap: () => Shell.open(context, SubPage.lora)),
                        OgLink(tr.pageMaps, onTap: () => Shell.open(context, SubPage.maps)),
                        if (!kIsWeb) OgLink(tr.pageShare, onTap: () => Shell.open(context, SubPage.share)),
                      ],
                    ],
                  ),
                ),
                HatchPanel(
                  title: tr.appearance,
                  upper: false,
                  top: 30,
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
                              selected: e.value == a,
                              label: tr.accentSem(tr.accentNames[i]),
                              child: InkWell(
                                onTap: () => set.accent = e.value,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(minHeight: 40),
                                  child: Align(
                                    widthFactor: 1,
                                    heightFactor: 1,
                                    child: Text('[${e.value == a ? '■' : ' '}] ${tr.accentNames[i]}', style: ogStyle(13, e.value)),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      OgTick(tr.animation, set.animate, onTap: () => set.animate = !set.animate),
                      OgTick(tr.scanlines, set.scanlines, onTap: () => set.scanlines = !set.scanlines),
                      if (ses != null) ...[
                        OgTick(tr.bigText, ses.bigText, onTap: () => ses.setBigText(!ses.bigText)),
                        OgTick(tr.normalCaseToggle, ses.cased, onTap: () => ses.setCased(!ses.cased)),
                        OgTick(tr.techToggle, ses.tech, onTap: () => ses.setTech(!ses.tech)),
                      ],
                    ],
                  ),
                ),
                if (b.netState != null)
                  HatchPanel(
                    title: tr.netTitle,
                    upper: false,
                    top: 30,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        OgTick(tr.netToggle, s.netOn, onTap: () => s.setNetOn(!s.netOn)),
                        if (s.netOn) OgTick(tr.netMobileToggle, s.netMobile, onTap: () => s.setNetMobile(!s.netMobile)),
                        Text(tr.netInfo, style: ogMeta(Og.mid)),
                        if (s.netOn && s.protect != Protect.normal) Text(tr.netProtectOff, style: ogMeta(Og.amber)),
                      ],
                    ),
                  ),
                HatchPanel(
                  title: tr.helpTitle,
                  upper: false,
                  top: 30,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final e in tr.help.entries)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '${e.key}  ',
                                  style: const TextStyle(color: Og.text),
                                ),
                                TextSpan(text: e.value),
                              ],
                            ),
                            style: ogMeta(Og.mid),
                          ),
                        ),
                    ],
                  ),
                ),
                if (ses != null) ...[
                  const SizedBox(height: 20),
                  OgHoldButton(tr.wipeBtn, onHold: ses.wipe),
                  Text(tr.wipeInfo, style: ogMeta(Og.mid)),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Name des Logo-Stils als grosser Schriftzug aus Textzeichen (gruen).
class Wordmark extends StatelessWidget {
  const Wordmark(this.name, {super.key});
  final String name;

  @override
  Widget build(BuildContext context) {
    final art = wordmarks[wordKey(name)];
    final style = ogStyle(13, OgScope.of(context).accent, height: 1.13);
    // ohne Schriftzug (unbekannter Name) der Name selbst
    return Semantics(
      label: name,
      image: true,
      excludeSemantics: true,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: art == null ? Text(name, style: ogHero(style.color!)) : Text(art, softWrap: false, style: style),
        ),
      ),
    );
  }
}

/// Schutzmodus: normal / leise / unsichtbar und was das heisst.
class ProtectPanel extends StatelessWidget {
  const ProtectPanel({super.key, required this.store});
  final ChatStore store;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final mode = store.protect;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 13),
              Expanded(
                flex: tr.protectModes[i].length + 4,
                // ruhende Tasten wie in der Vorlage: `[ NORMAL`
                child: OgButton(
                  mode == i ? tr.protectModes[i] : '[ ${tr.protectModes[i]}',
                  bare: mode != i,
                  color: mode == i ? a : Og.mid,
                  selected: mode == i,
                  onTap: () => store.setProtect(i),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Text('▶ ${ogUpper(tr.modeActive(tr.protectModes[mode]))}', style: ogStyle(13, a)),
        const SizedBox(height: 2),
        for (final p in tr.protectPoints[mode]) OgBullet(p),
        if (mode == Protect.quiet) OgTick(tr.protectBlink, store.quietBlink, onTap: () => store.setQuietBlink(!store.quietBlink)),
        const SizedBox(height: 6),
        Text(tr.protectWarn, style: ogMeta(Og.mid)),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OgButton(tr.calcBtn, selected: open, onTap: () => setState(() => open = !open)),
        if (open) ...[
          Text(tr.calcInfo, style: ogMeta(Og.mid)),
          OgInput(
            controller: code,
            hint: tr.calcCodeHint,
            maxLength: 8,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
          if (error != null) Text(error!, style: ogMeta(Og.red)),
          OgButton(
            tr.calcStart,
            color: OgScope.of(context).accent,
            onTap: () {
              if (!Session.validCode(code.text)) {
                setState(() => error = tr.calcBadCode);
                return;
              }
              widget.session.startCalc(code.text);
            },
          ),
        ],
      ],
    );
  }
}
