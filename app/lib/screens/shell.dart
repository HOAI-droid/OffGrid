import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../backend/backend.dart';
import '../backend/session.dart';
import 'buried.dart';
import 'chat.dart';
import 'chats.dart';
import 'map.dart';
import 'me.dart';
import 'mesh.dart';
import 'sos.dart';
import '../l10n/strings.dart';

/// Haupt-Rahmen: Inhalt oben, Navigationsleiste unten – immer sichtbar,
/// auch im geoeffneten Chat.
class Shell extends StatefulWidget {
  const Shell({super.key, required this.session});
  final Session session;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  bool _locating = false;

  /// Bei neuem Notruf einmal die eigene Position holen (fuer die Entfernung).
  void _locateFor(ChatStore s) {
    if (_locating || s.here != null) return;
    _locating = true;
    widget.session.device.locate().then((f) {
      if (f != null) s.here = (lat: f.lat, lon: f.lon, acc: f.accM);
      _locating = false;
      if (mounted) setState(() {});
    });
  }

  void go(int t) {
    setState(() => tab = t);
    if (t != 0) widget.session.store.openChat(null);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.session.store;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        // Verschuettet-Modus: nur der dunkle Bildschirm, keine Leiste
        if (s.buried != null) return BuriedScreen(store: s, device: widget.session.device);
        // ein Chat wurde von woanders geoeffnet (z. B. aus "in der naehe")
        if (s.open != null && tab != 0) tab = 0;
        if (s.mapFocus != null && tab != 1) tab = 1;
        final Widget body = switch (tab) {
          0 when s.open != null => ChatScreen(store: s, peer: s.open!, device: widget.session.device, onBack: () => s.openChat(null)),
          0 => ChatsScreen(
              store: s,
              onFindPeople: () => go(2),
              onNotfall: (page) {
                s.notfallPage = page;
                go(4);
              }),
          1 => MapScreen(store: s, device: widget.session.device, session: widget.session),
          2 => MeshScreen(session: widget.session),
          3 => MeScreen(store: s, session: widget.session),
          _ => SosScreen(store: s, device: widget.session.device, onCancel: () => go(0)),
        };
        final alert = tab == 4 ? null : s.sos.where((a) => !a.mine && !a.seen && !a.ended).lastOrNull;
        if (alert != null) _locateFor(s);
        final seek = tab == 4 || alert != null ? null : s.seekingMe;
        // mit Internet gehen Nachrichten trotzdem raus: keine Warnleiste
        final issue = s.backend.online ? null : s.backend.radioIssue;
        final banners = [
          if (alert != null) SosBanner(alert: alert, store: s, onTap: () => go(4)),
          if (seek != null)
            SeekBanner(
                query: seek.query,
                onTap: () {
                  s.notfallPage = 1;
                  go(4);
                }),
          if (s.enduranceHint && alert == null)
            EnduranceHintBanner(onOn: () => s.setEndurance(true), onDismiss: s.dismissEnduranceHint)
          else if (s.endurance)
            const EnduranceBar(),
        ];
        return Column(
          children: [
            if (issue != null) RadioBar(issue: issue, onFix: s.backend.fixRadio),
            // nur der oberste Balken haelt Abstand zur Statusleiste
            if (issue != null && banners.isNotEmpty)
              MediaQuery.removePadding(context: context, removeTop: true, child: Column(children: banners))
            else
              ...banners,
            Expanded(
                child: issue == null && banners.isEmpty
                    ? body
                    : MediaQuery.removePadding(context: context, removeTop: true, child: body)),
            NavBar(tab: tab, onTap: go),
          ],
        );
      },
    );
  }
}

class NavBar extends StatelessWidget {
  const NavBar({super.key, required this.tab, required this.onTap});
  final int tab;
  final ValueChanged<int> onTap;


  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final items = tr.tabs;
    return Container(
      decoration: BoxDecoration(color: Og.bg, border: Border(top: BorderSide(color: a.o(.33)))),
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: tab == i,
                child: InkWell(
                  onTap: () => onTap(i),
                  child: Container(
                    height: 56,
                    alignment: Alignment.center,
                    color: tab == i ? a.o(.08) : null,
                    child: Text(tab == i ? '[${items[i]}]' : items[i],
                        style: ogStyle(11, tab == i ? a : Og.mid, bold: tab == i)),
                  ),
                ),
              ),
            ),
          Semantics(
            button: true,
            label: tr.sosSemantic,
            child: InkWell(
              onTap: () => onTap(4),
              child: Container(
                width: 58,
                height: 56,
                alignment: Alignment.center,
                color: tab == 4 ? Og.red : Og.red.o(.12),
                child: Text(normalCase ? '!SOS' : '!sos', style: ogStyle(12, tab == 4 ? Og.bg : Og.red, bold: true)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kopfzeile eines Bildschirms im Terminal-Stil.
class OgHeader extends StatelessWidget {
  const OgHeader(this.title, {super.key, this.right, this.leading});
  final String title;
  final Widget? right, leading;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    return Container(
      padding: EdgeInsets.fromLTRB(12, MediaQuery.paddingOf(context).top + 10, 12, 8),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: a.o(.2)))),
      child: Row(
        children: [
          ?leading,
          Expanded(child: Text(title, style: ogStyle(14, a, bold: true))),
          ?right,
        ],
      ),
    );
  }
}

/// Roter Balken oben bei einem neuen Notruf.
class SosBanner extends StatelessWidget {
  const SosBanner({super.key, required this.alert, required this.store, required this.onTap});
  final SosAlert alert;
  final ChatStore store;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        liveRegion: true,
        label: tr.sosReceived,
        child: InkWell(
          onTap: onTap,
          child: Frames(
            builder: (context, f) => Container(
              width: double.infinity,
              color: f % 10 < 5 ? Og.red : Og.red.o(.8),
              padding: EdgeInsets.fromLTRB(12, MediaQuery.paddingOf(context).top + 6, 12, 6),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('!! SOS  ${sosWho(alert, store)} · ${tr.sosCodes[alert.attach.num.clamp(0, tr.sosCodes.length - 1)]}',
                    style: ogStyle(13, Og.bg, bold: true)),
                Text('${sosWhere(alert, store)} · ${tr.hops(alert.hops)} · ${tr.tap}', style: ogStyle(11, Og.bg)),
              ]),
            ),
          ),
        ),
      );
}

/// Roter Balken oben auf jeder Seite, solange der Funk nicht senden kann:
/// sagt warum und bietet (wo moeglich) einen Knopf zur Abhilfe.
class RadioBar extends StatelessWidget {
  const RadioBar({super.key, required this.issue, required this.onFix});
  final RadioIssue issue;
  final Future<void> Function() onFix;

  @override
  Widget build(BuildContext context) {
    final fix = tr.radioFixes[issue.index];
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        width: double.infinity,
        // Fehler rot; im Browser "bitte waehlen" gelb (kein Fehler, ein Schritt)
        color: issue == RadioIssue.pick ? Og.amber : Og.red,
        padding: EdgeInsets.fromLTRB(12, MediaQuery.paddingOf(context).top + 8, 8, 8),
        child: Row(children: [
          Expanded(child: Text(tr.radioIssues[issue.index], style: ogStyle(13, Og.bg, bold: true, height: 1.3))),
          if (fix.isNotEmpty) ...[
            const SizedBox(width: 8),
            Semantics(
              button: true,
              child: InkWell(
                onTap: onFix,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44, minWidth: 64),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: Og.bg, border: Border.all(color: Og.bg)),
                  child: Text(fix, style: ogStyle(13, issue == RadioIssue.pick ? Og.amber : Og.red, bold: true)),
                ),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

/// Schmale Zeile: der Durchhalte-Modus laeuft.
class EnduranceBar extends StatelessWidget {
  const EnduranceBar({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
        label: tr.enduranceOn,
        child: Container(
          width: double.infinity,
          color: Og.amber.o(.15),
          padding: EdgeInsets.fromLTRB(12, MediaQuery.paddingOf(context).top + 2, 12, 2),
          child: Text('~ ${tr.enduranceOn}', style: ogStyle(10, Og.amber)),
        ),
      );
}

/// Gelber Balken bei knappem Akku: Durchhalte-Modus einschalten? (kommt einmal je Ladung)
class EnduranceHintBanner extends StatelessWidget {
  const EnduranceHintBanner({super.key, required this.onOn, required this.onDismiss});
  final VoidCallback onOn, onDismiss;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        container: true,
        child: Container(
          width: double.infinity,
          color: Og.amber,
          padding: EdgeInsets.fromLTRB(12, MediaQuery.paddingOf(context).top + 8, 4, 8),
          child: Row(children: [
            Expanded(child: Text(tr.enduranceHint, style: ogStyle(13, Og.bg, bold: true, height: 1.3))),
            const SizedBox(width: 8),
            Semantics(
              button: true,
              child: InkWell(
                onTap: onOn,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44, minWidth: 64),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  color: Og.bg,
                  child: Text(tr.switchOn, style: ogStyle(13, Og.amber, bold: true)),
                ),
              ),
            ),
            Semantics(
              button: true,
              label: tr.close,
              child: InkWell(
                onTap: onDismiss,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
                  alignment: Alignment.center,
                  child: Text('x', style: ogStyle(14, Og.bg, bold: true)),
                ),
              ),
            ),
          ]),
        ),
      );
}

/// Gelber Balken: jemand sucht nach meinem Namen. Antippen fuehrt zu "ich bin in sicherheit".
class SeekBanner extends StatelessWidget {
  const SeekBanner({super.key, required this.query, required this.onTap});
  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        liveRegion: true,
        label: tr.seekingYou(query),
        child: InkWell(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            color: Og.amber,
            padding: EdgeInsets.fromLTRB(12, MediaQuery.paddingOf(context).top + 6, 12, 6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('?? ${tr.seekingYou(query)}', style: ogStyle(13, Og.bg, bold: true)),
              Text(tr.seekingYouAct, style: ogStyle(11, Og.bg)),
            ]),
          ),
        ),
      );
}
