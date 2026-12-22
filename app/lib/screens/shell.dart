import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../backend/session.dart';
import '../l10n/strings.dart';
import '../version.dart';
import 'attach_ui.dart' show inMinutes;
import 'buried.dart';
import 'chat.dart';
import 'chats.dart';
import 'find.dart';
import 'map.dart';
import 'me.dart';
import 'maps.dart';
import 'mesh.dart';
import 'pages.dart';
import 'settings.dart';
import 'sos.dart';
import 'transfer.dart';

/// Unterseiten mit eigener Kopfzeile; die Navigation unten bleibt.
enum SubPage {
  power,
  audio,
  lora,
  share,
  contact,
  maps,
  mapFind,
  link,
  backup,
  find,
  settings,
  lang,
  look,
  calc,
  net,
  wlan,
  tech,
  help,
  legend,
  name,
}

/// Haupt-Rahmen: Statuszeile, Inhalt, Navigationsleiste – immer sichtbar,
/// auch im geoeffneten Chat und auf Unterseiten.
class Shell extends StatefulWidget {
  const Shell({super.key, required this.session});
  final Session session;

  /// Unterseite oeffnen bzw. (null) zurueck zur vorigen.
  static void open(BuildContext context, SubPage? p) =>
      (context is StatefulElement && context.state is _ShellState
              ? context.state as _ShellState
              : context.findAncestorStateOfType<_ShellState>())
          ?.openSub(p);

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;

  /// Offene Unterseiten, die oberste zuletzt (ich > einstellungen > karten).
  /// Die Nummer merkt sich beim Zurueckgehen, wie weit gerollt war.
  final subs = <(SubPage, int)>[];
  SubPage? get sub => subs.lastOrNull?.$1;
  int _opened = 0;

  bool _locating = false, _wasBuried = false;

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
    final s = widget.session.store;
    // nochmal auf [!sos]: zurueck auf die Hauptseite des Notfall-Bereichs
    if (t == 4 && tab == 4) s.notfallPage = 0;
    setState(() {
      s.mapLoadAt = null;
      tab = t;
      subs.clear();
    });
    if (t != 0) s.openChat(null);
  }

  void openSub(SubPage? p) => setState(() {
    if (p == null && sub == SubPage.maps) widget.session.store.mapLoadAt = null;
    if (p != null) {
      if (sub != p) subs.add((p, _opened++));
    } else if (subs.isNotEmpty) {
      subs.removeLast();
    }
  });

  void _jump(int t) {
    widget.session.store.mapLoadAt = null;
    tab = t;
    subs.clear();
  }

  /// Zurueck-Taste/-Geste: erst Unterseite, dann Chat, dann erste Seite.
  void _back() {
    final s = widget.session.store;
    if (sub != null) {
      openSub(null);
    } else if (s.open != null) {
      s.openChat(null);
    } else if (tab == 4 && s.notfallPage != 0 && s.buried == null) {
      go(4);
    } else if (tab != 0) {
      go(0);
    }
  }

  @override
  void initState() {
    super.initState();
    if (!widget.session.restored) return;
    widget.session.restored = false;
    WidgetsBinding.instance.addPostFrameCallback((_) => _say(tr.restoreDone));
  }

  void _say(String t) {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        backgroundColor: Og.bg,
        content: Text(t, style: ogStyle(13, OgScope.of(context).accent)),
      ),
    );
  }

  /// Ein Kontakt-Link aus einer anderen App; im Taschenrechner-Modus erst nach dem Code.
  void _takeLink(Session ses) {
    final l = ses.pendingLink;
    if (l == null || ses.calc) return;
    ses.pendingLink = null;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final e = await addByLink(context, ses, l);
      if (e != null) _say(e);
    });
  }

  @override
  Widget build(BuildContext context) {
    final ses = widget.session, s = ses.store;
    _takeLink(ses);
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final buried = s.buried != null;
        // Verschuettet-Modus: liegt auf der Notfall-Seite, alles schwarz
        if (buried && !_wasBuried) _jump(4);
        _wasBuried = buried;
        // ein Chat wurde von woanders geoeffnet (z. B. aus "in der naehe")
        if (s.open != null && tab != 0) _jump(0);
        if (s.mapFocus != null && tab != 1) _jump(1);
        final dark = buried && tab == 4;
        final Widget page = switch (sub) {
          SubPage.settings => SettingsPage(session: ses, from: tab < 4 ? tr.tabs[tab].substring(2) : null),
          SubPage.lang => LangPage(session: ses),
          SubPage.look => LookPage(session: ses),
          SubPage.calc => CalcPage(session: ses),
          SubPage.net => NetPage(session: ses),
          SubPage.wlan => WlanPage(session: ses),
          SubPage.tech => TechPage(session: ses),
          SubPage.help => const HelpPage(),
          SubPage.legend => const LegendPage(),
          SubPage.name => NamePage(store: s),
          SubPage.power => PowerPage(session: ses),
          SubPage.audio => AudioPage(session: ses),
          SubPage.lora => LoraPage(session: ses),
          SubPage.share => SharePage(session: ses),
          SubPage.link => LinkPage(session: ses),
          SubPage.backup => BackupPage(session: ses),
          SubPage.find => FindPage(store: s),
          SubPage.maps => MapsScreen(
            maps: ses.maps,
            device: ses.device,
            onSend: (ctx, p) => sendMapDialog(ctx, ses, p),
            hosts: ses.mapHosts,
            at: s.mapLoadAt ?? (tab == 1 && s.here != null ? (lat: s.here!.lat, lon: s.here!.lon) : null),
            areaOnly: s.mapLoadAt != null,
          ),
          SubPage.mapFind => MapFindPage(
            store: s,
            maps: ses.maps,
            onPick: (p) {
              s.found = p;
              openSub(null);
              s.showOnMap(p.lat, p.lon);
            },
            onLoad: (at) {
              s.mapLoadAt = at ?? (s.here == null ? null : (lat: s.here!.lat, lon: s.here!.lon));
              openSub(SubPage.maps);
            },
          ),
          SubPage.contact when s.open != null && !ChatStore.isGroup(s.open!) => ContactPage(session: ses, peer: s.open!),
          _ => switch (tab) {
            0 when s.open != null => ChatScreen(store: s, peer: s.open!, device: ses.device, onBack: () => s.openChat(null)),
            0 => ChatsScreen(
              store: s,
              onLink: () => openSub(SubPage.link),
              onFind: () => openSub(SubPage.find),
              onFindPeople: () => go(2),
              onNotfall: (page) {
                s.notfallPage = page;
                go(4);
                s.notfallPage = page;
              },
            ),
            1 => MapScreen(store: s, device: ses.device, session: ses),
            2 => MeshScreen(session: ses),
            3 => MeScreen(store: s, session: ses),
            _ when dark => BuriedScreen(store: s, device: ses.device),
            _ => SosScreen(store: s, device: ses.device, onCancel: () => go(0)),
          },
        };
        final body = subs.isEmpty ? page : KeyedSubtree(key: PageStorageKey('sub${subs.last.$2}'), child: page);
        final alert = tab == 4 ? null : s.sos.where((a) => !a.mine && !a.seen && !a.ended).lastOrNull;
        if (alert != null) _locateFor(s);
        final seek = tab == 4 || alert != null ? null : s.seekingMe;
        // mit Internet gehen Nachrichten trotzdem raus: keine Warnleiste
        final issue = s.backend.online ? null : s.backend.radioIssue;
        final banners = [
          if (issue != null && !dark) RadioBar(issue: issue, onFix: s.backend.fixRadio),
          if (alert != null)
            SosBanner(
              alert: alert,
              store: s,
              onTap: () {
                s.notfallPage = SosScreen.toAlerts;
                go(4);
              },
            ),
          if (seek != null)
            SeekBanner(
              query: seek.query,
              onTap: () {
                go(4);
                s.notfallPage = 1;
              },
            ),
          if (s.enduranceHint && alert == null && !dark)
            EnduranceHintBanner(onOn: () => s.setEndurance(true), onDismiss: s.dismissEnduranceHint)
          else if (s.endurance && !dark)
            const EnduranceBar(),
        ];
        return PopScope(
          canPop: sub == null && s.open == null && tab == 0,
          onPopInvokedWithResult: (did, _) {
            if (!did) _back();
          },
          child: ColoredBox(
            color: dark ? Colors.black : Og.bg,
            child: Column(
              children: [
                // oben die Statuszeile; alles darunter ohne Abstand zur Systemleiste
                StatusLine(session: ses),
                Expanded(
                  child: MediaQuery.removePadding(
                    context: context,
                    removeTop: true,
                    removeBottom: true,
                    child: HeaderBanners(banners: banners, child: body),
                  ),
                ),
                NavBar(tab: tab, onTap: go),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Meldungen (SOS, Funk aus ...) stehen wie in der Vorlage direkt unter der
/// Kopfzeile; [OgHeader] holt sie sich hier ab.
class HeaderBanners extends InheritedWidget {
  const HeaderBanners({super.key, required this.banners, required super.child});
  final List<Widget> banners;

  static List<Widget> of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<HeaderBanners>()?.banners ?? const [];

  @override
  bool updateShouldNotify(HeaderBanners o) => true;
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
    Widget item(int i, String text, {String? sem}) => Semantics(
      button: true,
      selected: tab == i,
      label: sem,
      child: InkWell(
        onTap: () => onTap(i),
        child: Container(
          height: 48,
          constraints: const BoxConstraints(minWidth: 48),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            text,
            maxLines: 1,
            softWrap: false,
            style: ogMicro(
              i == 4
                  ? Og.red
                  : tab == i
                  ? a
                  : Og.text,
            ),
          ),
        ),
      ),
    );
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Og.line, width: 1.2)),
      ),
      padding: EdgeInsets.fromLTRB(OgSp.sm, 0, OgSp.sm, MediaQuery.paddingOf(context).bottom),
      width: double.infinity,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < items.length; i++) item(i, label(items[i])),
            item(4, normalCase ? '[!SOS]' : '[!sos]', sem: tr.sosSemantic),
          ],
        ),
      ),
    );
  }
}

/// Eine Zeile `OFFGRID v1.0.0 · BLE:OK · ...`, mittig, darunter die Trennlinie.
class StatusRow extends StatelessWidget {
  const StatusRow(this.parts, {super.key});
  final List<(String, Color)> parts;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Container(
      width: double.infinity,
      height: top + MediaQuery.textScalerOf(context).scale(OgType.status) * 1.2 + 17,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Og.line, width: 1.2)),
      ),
      padding: EdgeInsets.fromLTRB(OgSp.md, top, OgSp.md, 0),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(text: 'OFFGRID v$appVersion'),
              for (final (t, c) in parts) ...[
                const TextSpan(text: ' · '),
                TextSpan(
                  text: ogUpper(t),
                  style: TextStyle(color: c),
                ),
              ],
            ],
          ),
          maxLines: 1,
          softWrap: false,
          style: ogMicro(Og.mid),
        ),
      ),
    );
  }
}

/// Statuszeile ganz oben: `OFFGRID v1.0.0 · BLE:OK · 3 PEERS · AKKU: 82%`.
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
    final lora = transportsOf(b).lora;
    return StatusRow([
      ('BLE:${ok ? 'OK' : '!'}', ok ? Og.mid : Og.red),
      if (lora) ('LORA:CONNECTED', a) else (tr.statusPeers(b.nearby.where((n) => !n.module).length), Og.mid),
      if (battery case final p?) (tr.statusBattery(p), p <= 15 ? Og.amber : Og.mid),
    ]);
  }
}

/// Aussehen der Kopfzeile, wie in den Bildvorlagen.
enum HeaderStyle {
  /// `┌── TITEL ───────┐` in der Akzentfarbe, darunter eine graue Zeile.
  frame,

  /// `> mesh & nodes` gross und weiss.
  big,

  /// `── TITEL ─────` und darunter `> titel` grau.
  lined,
}

/// Kopfzeile eines Bildschirms zwischen zwei Trennlinien.
class OgHeader extends StatelessWidget {
  const OgHeader(
    this.title, {
    super.key,
    this.style = HeaderStyle.frame,
    this.sub,
    this.right,
    this.action,
    this.actionWidth = 84,
    this.onBack,
    this.color,
    this.upper = true,
  });
  final String title;
  final HeaderStyle style;

  /// Graue Zeile unter dem Titel.
  final Widget? sub;

  /// Kurzer Text auf der Titellinie (`── z12 ──`).
  final String? right;

  /// Antippbares rechts in der Unterzeile und wie viel Platz es braucht.
  final Widget? action;
  final double actionWidth;

  /// Zeigt `<` vor dem Titel.
  final VoidCallback? onBack;

  /// Farbe nach Funktion (rot auf der Notruf-Seite, dort doppelte Linie).
  final Color? color;
  final bool upper;

  @override
  Widget build(BuildContext context) {
    final a = color ?? OgScope.of(context).accent;
    final twice = a == Og.red;
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    final bare = title.startsWith('> ') ? title.substring(2) : title;
    final Widget head;
    switch (style) {
      case HeaderStyle.big:
        head = Container(
          height: 67 * scale,
          padding: const EdgeInsets.symmetric(horizontal: 15),
          alignment: Alignment.centerLeft,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '> ',
                    style: TextStyle(color: color ?? Og.mid),
                  ),
                  TextSpan(text: bare.toLowerCase()),
                ],
              ),
              maxLines: 1,
              softWrap: false,
              style: ogHero(color ?? Og.text),
            ),
          ),
        );
      case HeaderStyle.lined:
        head = Padding(
          padding: const EdgeInsets.fromLTRB(16, 13, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HeadLine(ogUpper(bare), a, lead: 23),
              const SizedBox(height: 3),
              DefaultTextStyle(
                style: ogStyle(13, Og.mid),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                child: sub ?? Text('> ${bare.toLowerCase()}'),
              ),
            ],
          ),
        );
      case HeaderStyle.frame:
        final low = sub == null && action == null;
        head = SizedBox(
          height: 67 * scale,
          child: Padding(
            padding: EdgeInsets.fromLTRB(18, (low ? 22 : 13) * scale, 18, 0),
            child: CustomPaint(
              painter: _CornerPainter(a, twice, 11 * scale),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _HeadLine(
                    upper ? ogUpper(title) : title.toLowerCase(),
                    a,
                    lead: 23,
                    twice: twice,
                    right: right,
                    gap: onBack == null ? 0 : 20,
                  ),
                  if (!low)
                    Padding(
                      padding: EdgeInsets.fromLTRB(12, 0, action == null ? 2 : actionWidth, 0),
                      child: DefaultTextStyle(
                        style: ogMeta(Og.mid),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        // lieber etwas kleiner als abgeschnitten
                        child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: sub ?? const Text('')),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Og.line, width: 1.2)),
          ),
          child: Stack(
            children: [
              head,
              if (onBack != null)
                Positioned(
                  left: 29,
                  top: 0,
                  child: Semantics(
                    button: true,
                    label: tr.back,
                    child: InkWell(
                      onTap: onBack,
                      child: Container(
                        width: 48,
                        height: 48 * scale,
                        alignment: Alignment.center,
                        child: Text('<', style: ogHead(a)),
                      ),
                    ),
                  ),
                ),
              if (action != null)
                Positioned(
                  right: 22,
                  bottom: 0,
                  height: 48 * scale,
                  child: Center(child: action),
                ),
            ],
          ),
        ),
        ...HeaderBanners.of(context),
      ],
    );
  }
}

/// `── TITEL ─────── z12 ──`
class _HeadLine extends StatelessWidget {
  const _HeadLine(this.text, this.color, {required this.lead, this.twice = false, this.right, this.gap = 0});
  final String text;
  final Color color;
  final double lead, gap;
  final bool twice;
  final String? right;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final style = ogHead(color);
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final w = tp.width;
    tp.dispose();
    return SizedBox(
      height: scaler.scale(OgType.head) * 1.15,
      child: Row(
        children: [
          Expanded(
            child: CustomPaint(
              painter: _LinePainter(color, twice, lead, 16 + gap + w),
              child: Container(
                alignment: Alignment.centerLeft,
                padding: EdgeInsets.only(left: lead + 8 + gap),
                child: DecodeText(text, style: style, speed: 4),
              ),
            ),
          ),
          if (right != null) ...[
            const SizedBox(width: 8),
            Text(right!, style: style),
            const SizedBox(width: 8),
            CustomPaint(size: const Size(68, 10), painter: _LinePainter(color, twice, 68, 0)),
          ],
        ],
      ),
    );
  }
}

/// Linie mit einer Luecke fuer den Titel: Strich bis [lead], dann [gap] frei.
class _LinePainter extends CustomPainter {
  _LinePainter(this.color, this.twice, this.lead, this.gap);
  final Color color;
  final bool twice;
  final double lead, gap;

  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    for (final d in twice ? const [-2.2, 2.2] : const [0.0]) {
      final y = s.height / 2 + d;
      c.drawLine(Offset(0, y), Offset(lead, y), p);
      if (lead + gap < s.width) c.drawLine(Offset(lead + gap, y), Offset(s.width, y), p);
    }
  }

  @override
  bool shouldRepaint(_LinePainter o) => o.color != color || o.twice != twice || o.lead != lead || o.gap != gap;
}

/// Die kurzen Ecken links und rechts an der Titellinie (┌ ┐).
class _CornerPainter extends CustomPainter {
  _CornerPainter(this.color, this.twice, this.y);
  final Color color;
  final bool twice;
  final double y;

  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    for (final (dx, dy) in twice ? const [(0.0, -2.2), (4.4, 2.2)] : const [(0.0, 0.0)]) {
      c.drawLine(Offset(dx, y + dy - .75), Offset(dx, y + 13), p);
      c.drawLine(Offset(s.width - dx, y + dy - .75), Offset(s.width - dx, y + 13), p);
    }
  }

  @override
  bool shouldRepaint(_CornerPainter o) => o.color != color || o.twice != twice || o.y != y;
}

/// Meldung unter der Kopfzeile: getoente Flaeche zwischen zwei Linien.
class _Bar extends StatelessWidget {
  const _Bar({required this.color, required this.child, this.onTap, this.label});
  final Color color;
  final Widget child;
  final VoidCallback? onTap;
  final String? label;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    liveRegion: true,
    container: true,
    label: label,
    child: InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 34),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: Og.tint(color),
          border: Border.symmetric(horizontal: BorderSide(color: color.o(.7), width: 1.2)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
        child: child,
      ),
    ),
  );
}

/// Roter Balken bei einem neuen Notruf: `!! SOS anna#9b6e · 1.4 km SW von dir`.
class SosBanner extends StatelessWidget {
  const SosBanner({super.key, required this.alert, required this.store, required this.onTap});
  final SosAlert alert;
  final ChatStore store;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _Bar(
    color: Og.red,
    onTap: onTap,
    label: tr.sosReceived,
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '!! SOS ', style: ogStyle(13, Og.red, bold: true)),
          TextSpan(text: '${sosWho(alert, store)} · ${sosWhere(alert, store)} · ${inMinutes(alert.at, store.clock())}'),
        ],
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: ogMeta(Og.text),
    ),
  );
}

/// Knopf in einer Meldung: `[ einschalten ]` in der Farbe der Meldung.
class _BarBtn extends StatelessWidget {
  const _BarBtn(this.text, this.color, this.onTap, {this.label});
  final String text;
  final Color color;
  final VoidCallback onTap;
  final String? label;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 40, minWidth: 44),
        alignment: Alignment.center,
        padding: const EdgeInsets.only(left: 8),
        child: Text('[ ${ogUpper(text)} ]', style: ogStyle(13, color, bold: true)),
      ),
    ),
  );
}

/// Balken oben auf jeder Seite, solange der Funk nicht senden kann: sagt warum
/// und bietet (wo moeglich) einen Knopf zur Abhilfe. Fehler rot; im Browser
/// "bitte waehlen" gelb (kein Fehler, ein Schritt).
class RadioBar extends StatelessWidget {
  const RadioBar({super.key, required this.issue, required this.onFix});
  final RadioIssue issue;
  final Future<void> Function() onFix;

  @override
  Widget build(BuildContext context) {
    final fix = tr.radioFixes[issue.index];
    final c = issue == RadioIssue.pick ? Og.amber : Og.red;
    return _Bar(
      color: c,
      child: Row(
        children: [
          Expanded(child: Text(tr.radioIssues[issue.index], style: ogMeta(Og.text))),
          if (fix.isNotEmpty) _BarBtn(fix, c, onFix),
        ],
      ),
    );
  }
}

/// Schmale Zeile: der Durchhalte-Modus laeuft.
class EnduranceBar extends StatelessWidget {
  const EnduranceBar({super.key});

  @override
  Widget build(BuildContext context) => _Bar(
    color: Og.amber,
    label: tr.enduranceOn,
    child: Text('~ ${tr.enduranceOn}', style: ogMeta(Og.amber)),
  );
}

/// Gelber Balken bei knappem Akku: Durchhalte-Modus einschalten? (kommt einmal je Ladung)
class EnduranceHintBanner extends StatelessWidget {
  const EnduranceHintBanner({super.key, required this.onOn, required this.onDismiss});
  final VoidCallback onOn, onDismiss;

  @override
  Widget build(BuildContext context) => _Bar(
    color: Og.amber,
    child: Row(
      children: [
        Expanded(child: Text(tr.enduranceHint, style: ogMeta(Og.text))),
        _BarBtn(tr.switchOn, Og.amber, onOn),
        _BarBtn('x', Og.amber, onDismiss, label: tr.close),
      ],
    ),
  );
}

/// Gelber Balken: jemand sucht nach meinem Namen. Antippen fuehrt zu "ich bin in sicherheit".
class SeekBanner extends StatelessWidget {
  const SeekBanner({super.key, required this.query, required this.onTap});
  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _Bar(
    color: Og.amber,
    label: tr.seekingYou(query),
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('?? ${tr.seekingYou(query)}', style: ogStyle(13, Og.amber, bold: true)),
        Text(tr.seekingYouAct, style: ogMeta(Og.text)),
      ],
    ),
  );
}
