import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart' show ogUpper;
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
            // oben die Statuszeile; alles darunter ohne Abstand zur Systemleiste
            StatusLine(session: widget.session),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: Column(children: [
                  if (issue != null) RadioBar(issue: issue, onFix: s.backend.fixRadio),
                  ...banners,
                  Expanded(child: body),
                ]),
              ),
            ),
            NavBar(tab: tab, onTap: go),
          ],
        );
      },
    );
  }
}

/// Navigation als eine Textzeile: `[1:chats] [2:karte] [3:mesh] [4:ich] [!sos]`;
/// die aktive Seite in der Akzentfarbe, SOS immer rot.
class NavBar extends StatelessWidget {
  const NavBar({super.key, required this.tab, required this.onTap});
  final int tab;
  final ValueChanged<int> onTap;

  /// "1 chats" -> "[1:chats]".
  static String label(String tab) => '[${tab.replaceFirst(' ', ':')}]';

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final items = tr.tabs;
    Widget item(int i, String text, Color color, {String? sem}) {
      final on = tab == i;
      return Semantics(
        button: true,
        selected: on,
        label: sem,
        child: InkWell(
          onTap: () => onTap(i),
          child: Container(
            height: 48,
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              // aktiv: GROSS in der Farbe; inaktiv klein
              child: Text(on ? ogUpper(text) : text,
                  maxLines: 1, softWrap: false, style: ogMicro(on || i == 4 ? color : Og.mid, bold: on)),
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: const BoxDecoration(color: Og.bg, border: Border(top: BorderSide(color: Og.line))),
      padding: EdgeInsets.fromLTRB(OgSp.sm, 0, OgSp.sm, MediaQuery.paddingOf(context).bottom),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) Expanded(flex: 9, child: item(i, label(items[i]), a)),
          Expanded(flex: 7, child: item(4, normalCase ? '[!SOS]' : '[!sos]', Og.red, sem: tr.sosSemantic)),
        ],
      ),
    );
  }
}

/// Statuszeile ganz oben: `OFFGRID · BLE:OK · WLAN:OK · 3 NACHBARN · AKKU 82%`.
/// Nur echte Werte; was nicht bekannt ist, fehlt.
class StatusLine extends StatefulWidget {
  const StatusLine({super.key, required this.session});
  final Session session;

  @override
  State<StatusLine> createState() => _StatusLineState();
}

class _StatusLineState extends State<StatusLine> {
  int? battery;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _read();
    _t = Timer.periodic(const Duration(minutes: 1), (_) => _read());
  }

  Future<void> _read() async {
    try {
      final r = await widget.session.device.sensors();
      if (mounted && r.battery != battery) setState(() => battery = r.battery);
    } catch (_) {
      // kein Akkuwert: Feld fehlt
    }
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.session.store.backend;
    final a = OgScope.of(context).accent;
    final ok = b.radioIssue == null;
    final wlan = b.wlanAddresses.isNotEmpty;
    final parts = <(String, Color)>[
      ('OFFGRID', Og.mid),
      ('BLE:${ok ? 'OK' : '!'}', ok ? a : Og.red),
      if (wlan) ('WLAN:OK', a),
      if (b.live) (tr.statusPeers(b.nearby.length), Og.mid),
      if (battery case final p?) (tr.statusBattery(p), p <= 15 ? Og.amber : Og.mid),
    ];
    return Container(
      width: double.infinity,
      height: MediaQuery.paddingOf(context).top + 32,
      decoration: const BoxDecoration(color: Og.bg, border: Border(bottom: BorderSide(color: Og.line))),
      padding: EdgeInsets.fromLTRB(OgSp.lg, MediaQuery.paddingOf(context).top, OgSp.lg, 0),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.center,
        child: Text.rich(
          TextSpan(children: [
            for (var i = 0; i < parts.length; i++) ...[
              if (i > 0) TextSpan(text: ' · ', style: ogMicro(Og.faint)),
              TextSpan(text: ogUpper(parts[i].$1), style: ogMicro(parts[i].$2)),
            ],
          ]),
          maxLines: 1,
          softWrap: false,
        ),
      ),
    );
  }
}

/// Kopfzeile eines Bildschirms als ASCII-Rahmen: `┌─ > titel ─────── rechts ─┐`,
/// darunter optional eine Zeile [sub] (Koordinaten, Zustand ...).
class OgHeader extends StatelessWidget {
  const OgHeader(this.title, {super.key, this.right, this.leading, this.sub, this.color});
  final String title;
  final Widget? right, leading, sub;

  /// Farbe nach Funktion (z. B. rot auf der Notruf-Seite); sonst Akzent.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final a = color ?? OgScope.of(context).accent;
    final danger = a == Og.red;
    Widget cut(Widget w) => Container(color: Og.bg, padding: const EdgeInsets.symmetric(horizontal: 6), child: w);
    return Container(
      padding: EdgeInsets.fromLTRB(OgSp.lg, MediaQuery.paddingOf(context).top + 10, OgSp.lg, 10),
      decoration: const BoxDecoration(color: Og.bg, border: Border(bottom: BorderSide(color: Og.line))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        CustomPaint(
          // Notfall: doppelte Linie (╔══ ! NOTFALL & SOS ══╗)
          painter: _FramePainter(danger ? Og.red : Og.borderOf(a), twice: danger),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                if (leading != null) cut(leading!),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: cut(Text(ogUpper(title.startsWith('> ') ? title.substring(2) : title),
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: ogTitle(a))),
                  ),
                ),
                if (right != null) cut(right!),
              ],
            ),
          ),
        ),
        if (sub != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 0, 0),
            child: DefaultTextStyle(style: ogMeta(Og.mid), child: sub!),
          ),
      ]),
    );
  }
}

/// Linie mitten durch die Kopfzeile, an den Enden kurz nach unten (┌ ┐).
class _FramePainter extends CustomPainter {
  _FramePainter(this.color, {this.twice = false});
  final Color color;
  final bool twice;

  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final y = s.height / 2;
    void frame(double d) => c.drawPath(
        Path()
          ..moveTo(.5 + d, y + 8)
          ..lineTo(.5 + d, y + d)
          ..lineTo(s.width - .5 - d, y + d)
          ..lineTo(s.width - .5 - d, y + 8),
        p);
    if (twice) {
      frame(-1.5);
      frame(1.5);
    } else {
      frame(0);
    }
  }

  @override
  bool shouldRepaint(_FramePainter o) => o.color != color || o.twice != twice;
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
              decoration: BoxDecoration(
                color: Color.alphaBlend(Og.red.o(f % 10 < 5 ? .22 : .16), Og.bg),
                border: Border(bottom: BorderSide(color: Og.red.o(.6))),
              ),
              padding: EdgeInsets.fromLTRB(12, MediaQuery.paddingOf(context).top + 6, 12, 6),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('!! SOS  ${sosWho(alert, store)} · ${tr.sosCodes[alert.attach.num.clamp(0, tr.sosCodes.length - 1)]}',
                    style: ogStyle(12, Og.red, bold: true)),
                Text('${sosWhere(alert, store)} · ${tr.hops(alert.hops)} · ${tr.tap}', style: ogStyle(11, Og.red.o(.85))),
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
        decoration: BoxDecoration(
          color: Color.alphaBlend((issue == RadioIssue.pick ? Og.amber : Og.red).o(.18), Og.bg),
          border: Border(bottom: BorderSide(color: (issue == RadioIssue.pick ? Og.amber : Og.red).o(.6))),
        ),
        padding: EdgeInsets.fromLTRB(12, MediaQuery.paddingOf(context).top + 8, 8, 8),
        child: Row(children: [
          Expanded(
              child: Text(tr.radioIssues[issue.index],
                  style: ogStyle(12, issue == RadioIssue.pick ? Og.amber : Og.red, bold: true, height: 1.3))),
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
                  decoration: BoxDecoration(border: Border.all(color: issue == RadioIssue.pick ? Og.amber : Og.red)),
                  child: Text(ogUpper(fix), style: ogStyle(12, issue == RadioIssue.pick ? Og.amber : Og.red)),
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
          decoration: BoxDecoration(
            color: Color.alphaBlend(Og.amber.o(.16), Og.bg),
            border: Border(bottom: BorderSide(color: Og.amber.o(.6))),
          ),
          padding: EdgeInsets.fromLTRB(12, MediaQuery.paddingOf(context).top + 8, 4, 8),
          child: Row(children: [
            Expanded(child: Text(tr.enduranceHint, style: ogStyle(12, Og.amber, height: 1.3))),
            const SizedBox(width: 8),
            Semantics(
              button: true,
              child: InkWell(
                onTap: onOn,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44, minWidth: 64),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(border: Border.all(color: Og.amber)),
                  child: Text(ogUpper(tr.switchOn), style: ogStyle(12, Og.amber)),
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
                  child: Text('x', style: ogStyle(14, Og.amber, bold: true)),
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
            decoration: BoxDecoration(
              color: Color.alphaBlend(Og.amber.o(.16), Og.bg),
              border: Border(bottom: BorderSide(color: Og.amber.o(.6))),
            ),
            padding: EdgeInsets.fromLTRB(12, MediaQuery.paddingOf(context).top + 6, 12, 6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('?? ${tr.seekingYou(query)}', style: ogStyle(12, Og.amber, bold: true)),
              Text(tr.seekingYouAct, style: ogStyle(11, Og.amber.o(.85))),
            ]),
          ),
        ),
      );
}
