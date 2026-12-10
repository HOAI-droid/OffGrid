import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../l10n/strings.dart';

/// Stand eines Kontakts in der Lage.
enum PersonState { ok, help, none }

/// Wie geht es einem Kontakt? Notruf oder "brauche Hilfe" → help, sonst
/// Sicherheitsmeldung → ok, sonst keine Meldung.
(PersonState, String) personState(ChatStore s, Contact p) {
  final call = s.openSos.where((a) => a.peer == p.index).lastOrNull;
  if (call != null) {
    return (PersonState.help, '${tr.notfallTabs[0]} · ${tr.sosCodes[call.attach.num.clamp(0, tr.sosCodes.length - 1)]}');
  }
  final safe = s.safes.where((a) => (p.key.isNotEmpty && a.key == p.key) || s.safePeer[a.key] == p.index).lastOrNull;
  if (safe != null) {
    final st = safe.num.clamp(0, tr.safeStatus.length - 1);
    final at = hhmm(DateTime.fromMillisecondsSinceEpoch(safe.timeS * 1000));
    return (st == tr.safeStatus.length - 1 ? PersonState.help : PersonState.ok, '${tr.safeStatus[st]} · $at');
  }
  final heard = s.of(p.index).where((m) => !m.out).lastOrNull;
  return (PersonState.none, heard == null ? tr.lageNoNews : '${tr.lageNoNews} · ${tr.lageLastHeard(hhmm(heard.at))}');
}

/// Lage oben in der Chatliste – nur wenn etwas los ist ([ChatStore.crisis]):
/// verbunden? Notruf in der Naehe? Geht es meinen Leuten gut? Dazu
/// "ich bin in sicherheit". Zeichen und Worte, nicht nur Farbe.
class LagePanel extends StatefulWidget {
  const LagePanel({super.key, required this.store, required this.onNotfall});
  final ChatStore store;

  /// Notfall-Seite oeffnen (0 = Notrufe, 1 = Sicher).
  final ValueChanged<int> onNotfall;

  @override
  State<LagePanel> createState() => _LagePanelState();
}

class _LagePanelState extends State<LagePanel> {
  bool _people = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.store, b = s.backend;
    final a = OgScope.of(context).accent;
    final peers = b.contacts.skip(1).toList();
    final states = {for (final p in peers) p.index: personState(s, p)};
    int count(PersonState x) => states.values.where((v) => v.$1 == x).length;
    final ok = count(PersonState.ok), help = count(PersonState.help), none = count(PersonState.none);
    final sos = s.openSos.length;
    final issue = b.online ? null : b.radioIssue;
    final near = b.nearby.length;

    final link = issue != null
        ? ('x', tr.radioIssues[issue.index], Og.red)
        : near > 0
            ? ('●', tr.lageLink(near), a)
            : b.connected
                ? ('●', tr.lageConnected, a)
                : ('~', tr.lageLink(0), Og.amber);
    final people = [
      if (ok > 0) tr.lageOk(ok),
      if (help > 0) tr.lageHelp(help),
      if (none > 0) tr.lageNone(none),
    ].join(' · ');
    final mine = s.mySafe;

    Widget line(String mark, String text, Color c, {VoidCallback? onTap, bool bold = false}) {
      final row = Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 22, child: Text(mark, style: ogStyle(12, c, bold: true))),
          Expanded(child: Text(text, style: ogStyle(12, c, bold: bold, height: 1.3))),
        ]),
      );
      if (onTap == null) return row;
      return Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 40), child: Align(alignment: Alignment.centerLeft, child: row)),
        ),
      );
    }

    final header = Semantics(
      button: true,
      expanded: s.lageOpen,
      child: InkWell(
        onTap: () => s.setLageOpen(!s.lageOpen),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Row(children: [
            Text('${s.lageOpen ? 'v' : '>'} ${tr.lageTitle}',
                style: s.lageOpen ? ogStyle(13, a, bold: true) : ogStyle(11, Og.mid)),
            const SizedBox(width: 10),
            // zugeklappt: leise, das Wichtigste in einer Zeile; nur "!!" ist rot
            if (!s.lageOpen) ...[
              if (sos > 0 || help > 0) Text('!! ', style: ogStyle(11, Og.red, bold: true)),
              Expanded(
                child: Text(
                  sos > 0 ? tr.lageSos(sos).split(' · ').first : help > 0 ? tr.lageHelp(help) : people,
                  overflow: TextOverflow.ellipsis,
                  style: ogStyle(11, Og.dim),
                ),
              ),
            ],
          ]),
        ),
      ),
    );

    final hot = s.lageOpen && (sos > 0 || help > 0);
    return Container(
      decoration: BoxDecoration(
        color: s.lageOpen ? (hot ? Og.red : a).o(.05) : null,
        border: Border(bottom: BorderSide(color: s.lageOpen ? (hot ? Og.red : a).o(.35) : a.o(.12))),
      ),
      padding: EdgeInsets.fromLTRB(12, 0, 12, s.lageOpen ? 8 : 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header,
          if (s.lageOpen) ...[
            line(link.$1, link.$2, link.$3),
            line(sos > 0 ? '!!' : '●', tr.lageSos(sos), sos > 0 ? Og.red : a,
                bold: sos > 0, onTap: sos > 0 ? () => widget.onNotfall(0) : null),
            if (peers.isNotEmpty)
              line(help > 0 ? '!!' : none > 0 ? '?' : '●', '${tr.lagePeople}: $people', help > 0 ? Og.red : none > 0 ? Og.amber : a,
                  onTap: () => setState(() => _people = !_people)),
            if (_people)
              for (final p in peers)
                Padding(
                  padding: const EdgeInsets.only(left: 22, bottom: 2),
                  child: Text('${p.name} · ${states[p.index]!.$2}',
                      style: ogStyle(11, switch (states[p.index]!.$1) {
                        PersonState.help => Og.red,
                        PersonState.none => Og.mid,
                        PersonState.ok => Og.text,
                      })),
                ),
            const SizedBox(height: 6),
            OgButton(
              mine == null
                  ? '[ ${tr.safeTitle} ]'
                  : tr.lageSafeDone(hhmm(DateTime.fromMillisecondsSinceEpoch(mine.timeS * 1000))),
              filled: mine == null,
              minHeight: 48,
              onTap: () => widget.onNotfall(1),
            ),
          ],
        ],
      ),
    );
  }
}
