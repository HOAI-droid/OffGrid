import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../art/wordmarks.dart';
import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../backend/session.dart';
import '../l10n/strings.dart';
import 'shell.dart';

/// Ich: Schriftzug des Logos, Schutzmodus, die drei wichtigsten Wege und das
/// Schnell-Loeschen. Alles andere steht in den Einstellungen.
class MeScreen extends StatelessWidget {
  const MeScreen({super.key, required this.store, this.session});
  final ChatStore store;

  /// Ohne Sitzung (Vorschau) keine Unterseiten, kein Loeschen.
  final Session? session;

  @override
  Widget build(BuildContext context) {
    final me = store.backend.contacts.first, ses = session;
    final logo = tr.logoNames[me.logoStyle];
    final info = '${me.fingerprint} · ${tr.logoShort(logo)}';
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
                  child: ProtectPanel(store: store),
                ),
                const SizedBox(height: 4),
                if (ses != null) ...[
                  LinkBox(tr.linkQr, onTap: () => Shell.open(context, SubPage.link)),
                  LinkBox(tr.pageName, trailing: logo, onTap: () => Shell.open(context, SubPage.name)),
                  LinkBox(tr.settingsTitle, onTap: () => Shell.open(context, SubPage.settings)),
                  // im Notfall muss es schnell gehen: nicht in den Einstellungen versteckt
                  const SizedBox(height: 28),
                  OgHoldButton(tr.wipeBtn, onHold: ses.wipe),
                  const SizedBox(height: 4),
                  Text(tr.wipeShort, textAlign: TextAlign.center, style: ogMeta(Og.mid)),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Eingerahmte Zeile, die eine Seite oeffnet: `| > einstellungen |`.
class LinkBox extends StatelessWidget {
  const LinkBox(this.label, {super.key, this.trailing, required this.onTap});
  final String label;
  final String? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 14),
    padding: const EdgeInsets.symmetric(horizontal: 14),
    decoration: BoxDecoration(border: Border.all(color: Og.frame, width: 1.2)),
    child: OgLink(label, trailing: trailing, onTap: onTap),
  );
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
        // normal: ein Satz genuegt; sonst genau sagen, was anders ist
        if (mode == Protect.normal)
          Text(inCase(tr.protectPoints[mode].first), style: ogMeta(Og.mid))
        else ...[
          Text('▶ ${ogUpper(tr.modeActive(tr.protectModes[mode]))}', style: ogStyle(13, a)),
          const SizedBox(height: 2),
          for (final p in tr.protectPoints[mode]) OgBullet(p),
          if (mode == Protect.quiet) OgTick(tr.protectBlink, store.quietBlink, onTap: () => store.setQuietBlink(!store.quietBlink)),
          const SizedBox(height: 6),
          Text(tr.protectWarn, style: ogMeta(Og.mid)),
        ],
      ],
    );
  }
}

/// Taschenrechner-Modus einschalten: Code waehlen (4-8 Ziffern), starten.
class CalcStart extends StatefulWidget {
  const CalcStart({super.key, required this.session, this.open = false});
  final Session session;

  /// Gleich mit Eingabefeld (eigene Seite), sonst erst nach dem Knopf.
  final bool open;

  @override
  State<CalcStart> createState() => _CalcStartState();
}

class _CalcStartState extends State<CalcStart> {
  late bool open = widget.open;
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
        if (!widget.open) OgButton(tr.calcBtn, selected: open, onTap: () => setState(() => open = !open)),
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
