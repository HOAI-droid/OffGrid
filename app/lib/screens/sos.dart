import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../backend/device.dart';
import 'attach_ui.dart';
import 'search.dart';
import '../l10n/strings.dart';
import 'shell.dart' show OgHeader, HeaderStyle;

/// Farbe fuer "in sicherheit".
const safeGreen = Color(0xFF52EE86);

/// Notfall-Bereich; [ChatStore.notfallPage] sagt, welche Seite offen ist:
/// * 0 notruf: 3 s druecken, damit es nicht aus Versehen ausloest; darunter alle Notrufe im Netz.
/// * 1 sicher, 2 personen: eine gemeinsame Seite ([SafeScreen]).
/// * 3 orten: Peilung verschuetteter Handys ([SearchPage]).
class SosScreen extends StatefulWidget {
  const SosScreen({super.key, required this.store, required this.device, required this.onCancel});
  final ChatStore store;
  final Device device;
  final VoidCallback onCancel;

  /// Wert von [ChatStore.notfallPage]: Notruf-Seite, gleich zur Liste gerollt
  /// (vom Banner aus). Ueber `[!sos]` bleibt der Notruf-Knopf im Blick.
  static const toAlerts = 4;

  @override
  State<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends State<SosScreen> {
  int code = 0;
  bool busy = false;
  String? note;

  /// Schnell-Meldung: angehakte Bausteine und die Personenzahl.
  final _picked = <int>{};
  int _people = 2;
  String? _quickNote;

  /// Nach dem Senden: Genauigkeit der Position (null = ohne GPS).
  bool _sentNow = false;
  String? _acc;

  final _alerts = GlobalKey();

  @override
  void initState() {
    super.initState();
    final jump = widget.store.notfallPage == SosScreen.toAlerts;
    if (jump) widget.store.notfallPage = 0;
    for (final s in widget.store.sos) {
      s.seen = true;
    }
    if (jump) WidgetsBinding.instance.addPostFrameCallback((_) => _toAlerts());
  }

  void _toAlerts() {
    final c = _alerts.currentContext;
    if (c != null) Scrollable.ensureVisible(c, alignment: 0);
  }

  void _go(int page) => setState(() => widget.store.notfallPage = page);

  Future<void> _send() async {
    if (busy) return;
    setState(() {
      busy = true;
      note = tr.searchingGps;
    });
    final f = await widget.device.locate();
    if (f != null) widget.store.here = (lat: f.lat, lon: f.lon, acc: f.accM);
    widget.store.sendSos(f?.lat ?? 0, f?.lon ?? 0, f?.accM ?? sosNoFixAcc, code);
    if (!mounted) return;
    setState(() {
      busy = false;
      note = null;
      _sentNow = true;
      _acc = f == null ? null : formatDistance(f.accM);
    });
  }

  /// Verschuettet-Modus: einmal Position und Akku holen, dann uebernimmt der Store.
  Future<void> _buried() async {
    setState(() {
      busy = true;
      note = tr.searchingGps;
    });
    final s = widget.store;
    final f = await widget.device.locate();
    if (f != null) s.here = (lat: f.lat, lon: f.lon, acc: f.accM);
    final h = s.here;
    final bat = (await widget.device.sensors()).battery;
    if (!mounted) return;
    setState(() {
      busy = false;
      note = null;
    });
    s.startBuried(lat: h?.lat ?? 0, lon: h?.lon ?? 0, accM: h?.acc ?? sosNoFixAcc, battery: bat);
  }

  /// Schnell-Meldung an einen Kontakt oder eine Gruppe.
  Future<void> _quickSend() async {
    final s = widget.store;
    final to = await pickChat(context, s);
    if (to == null || !mounted) return;
    s.sendAttach(
      to.$1,
      Attach.phrases([
        for (final c in quickPhrases)
          if (_picked.contains(c)) (c, c == 2 ? _people : phraseDef(c)?.def),
      ]),
    );
    setState(() {
      _picked.clear();
      _quickNote = tr.quickSent(to.$2);
    });
  }

  Future<void> _pickCode() async {
    final c = await ogDialog<int>(
      context,
      tr.sosKind,
      (context, set) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < sosPickable; i++)
            OgTick(tr.sosCodes[i], code == i, arrow: true, color: Og.red, onTap: () => Navigator.of(context).pop(i)),
        ],
      ),
    );
    if (c != null && mounted) setState(() => code = c);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    switch (s.notfallPage) {
      case 1 || 2:
        return SafeScreen(store: s, device: widget.device, people: s.notfallPage == 2, onBack: () => _go(0));
      case 3:
        return SearchPage(store: s, device: widget.device, onBack: () => _go(0));
    }
    final alerts = s.sos.where((a) => !a.mine && !a.ended).toList();
    final first = alerts.lastOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OgHeader(
          '! ${tr.notfallTitle}',
          color: Og.red,
          sub: InkWell(
            onTap: alerts.isEmpty ? null : _toAlerts,
            child: Text(
              ogUpper(tr.sosInNet(alerts.length)) +
                  (first == null
                      ? ''
                      : ' (${sosWho(first, s)} · ${tr.sosCodes[first.attach.num.clamp(0, tr.sosCodes.length - 1)]} · ${sosDist(first, s)})'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(OgSp.lg, 21, OgSp.lg, OgSp.lg),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _alarm(context)),
          ),
        ),
      ],
    );
  }

  List<Widget> _alarm(BuildContext context) {
    final s = widget.store;
    final alerts = s.sos.reversed.toList();
    // laufender eigener Notruf (nach der Entwarnung wieder bereit)
    final sent = s.sosActive;
    // gesendet heisst: mindestens ein Geraet in Reichweite; sonst wartet das SOS
    final waiting = sent && !s.backend.connected;
    final shown =
        note ??
        (!_sentNow
            ? null
            : waiting
            ? tr.sosQueued(_acc)
            : _acc == null
            ? tr.sentNoPos
            : tr.sentPos(_acc!));
    return [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var i = 0; i < tr.notfallTabs.length; i++)
            Flexible(
              flex: tr.notfallTabs[i].length + 3,
              child: OgButton(tr.notfallTabs[i], tab: true, color: Og.red, selected: i == 0, onTap: i == 0 ? null : () => _go(i)),
            ),
        ],
      ),
      const SizedBox(height: 28),
      Text(tr.phrasesTitle, style: ogTitle(Og.text)),
      HatchPanel(
        title: tr.quickTitle,
        upperTo: '(',
        top: 8,
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final c in quickPhrases)
              OgTick(
                phraseText(c, c == 2 ? _people : phraseDef(c)?.def),
                _picked.contains(c),
                color: Og.text,
                onTap: () => setState(() {
                  _quickNote = null;
                  _picked.contains(c) ? _picked.remove(c) : _picked.add(c);
                }),
                trailing: c == 2
                    ? OgStepper(
                        value: _people,
                        min: 1,
                        max: 9999,
                        label: tr.safePeople,
                        onChanged: (v) => setState(() {
                          _people = v;
                          _picked.add(2);
                        }),
                      )
                    : null,
              ),
            if (_picked.isNotEmpty) OgButton(tr.quickSend, onTap: _quickSend),
            if (_quickNote != null) Text(_quickNote!, style: ogMeta(Og.amber)),
          ],
        ),
      ),
      const SizedBox(height: 14),
      OgLink('${tr.sosKind}: ${tr.sosCodes[code]}', color: Og.red, onTap: _pickCode),
      const SizedBox(height: 4),
      HoldArea(
        label: tr.sosSendSem,
        onHold: _send,
        builder: (context, p) {
          final (head, rest) = sosLines(
            busy
                ? '...'
                : waiting
                ? tr.sosWaiting
                : sent
                ? tr.sosSent
                : tr.sosIdle,
          );
          return SosBlock(
            color: waiting ? Og.amber : Og.red,
            progress: p,
            head: head,
            rest: rest.isEmpty ? ogUpper(tr.sosHold).replaceAll('(3S)', '(3s)') : rest,
            hint: '[ ${ogUpper(tr.sosHoldSub)} ]',
          );
        },
      ),
      if (shown != null) ...[
        const SizedBox(height: 8),
        Text(
          shown,
          textAlign: TextAlign.center,
          style: ogStyle(13, Og.amber, bold: waiting),
        ),
      ],
      const SizedBox(height: 22),
      Row(
        children: [
          Expanded(child: OgButton(tr.rescueBtn, bare: true, onTap: () => _go(3))),
          const SizedBox(width: 13),
          Expanded(child: OgButton(tr.buriedBtn, bare: true, onTap: busy ? null : _buried)),
        ],
      ),
      Text(tr.buriedHint, textAlign: TextAlign.center, style: ogMeta(Og.mid)),
      SizedBox(key: _alerts, height: 20),
      TitleLine(ogUpper(tr.sosInNet(alerts.length))),
      const SizedBox(height: 4),
      if (alerts.isEmpty) Text(tr.none, style: ogStyle(13, Og.mid)),
      for (final al in alerts) SosTile(alert: al, store: s),
    ];
  }
}

/// Bausteine der Schnell-Meldung auf der Notruf-Seite.
const quickPhrases = [2, 20, 23, 12, 63, 62];

/// Empfaenger waehlen: Kontakt oder Gruppe; (Nummer, Name).
Future<(int, String)?> pickChat(BuildContext context, ChatStore s) => ogDialog<(int, String)>(context, tr.quickTo, (context, set) {
  final all = [
    for (final c in s.backend.contacts.skip(1))
      if (!c.blocked) (c.index, c.handle),
    for (final g in s.groups) (s.groupPeer(g.id), g.name),
  ];
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (all.isEmpty) Text(tr.noContacts, style: ogStyle(13, Og.mid)),
      for (final x in all) OgLink(x.$2, onTap: () => Navigator.of(context).pop(x)),
    ],
  );
});

String sosWho(SosAlert al, ChatStore s) => al.mine
    ? tr.you
    : al.peer > 0
    ? s.backend.contacts[al.peer].handle
    : '${tr.unknown}#${al.attach.key.length >= 4 ? al.attach.key.substring(0, 4) : '????'}';

/// "1,2 km so von dir" bzw. "position unbekannt".
String sosWhere(SosAlert al, ChatStore s) {
  final x = al.attach;
  if (x.accM >= sosNoFixAcc * .9) return tr.positionUnknown;
  final d = distanceFrom(s, x.lat, x.lon);
  return d.isEmpty ? '${x.lat.toStringAsFixed(5)}, ${x.lon.toStringAsFixed(5)}' : d;
}

/// Nur die Entfernung (`1.4 km`), fuer die enge Kopfzeile.
String sosDist(SosAlert al, ChatStore s) {
  final x = al.attach, h = s.here;
  if (x.accM >= sosNoFixAcc * .9 || h == null) return inMinutes(al.at, s.clock());
  return formatDistance(distanceM(h.lat, h.lon, x.lat, x.lon));
}

class SosTile extends StatelessWidget {
  const SosTile({super.key, required this.alert, required this.store});
  final SosAlert alert;
  final ChatStore store;

  String _eta(SosHelper h) => h.etaMin == 0 ? tr.sosEtaNone : tr.sosEta(h.etaMin);

  /// "ich komme": Ankunftszeit waehlen, auf Wunsch mit Standort.
  Future<void> _come(BuildContext context) async {
    final a = OgScope.of(context).accent;
    var withPos = false;
    final here = store.here;
    final eta = await ogDialog<int>(
      context,
      tr.sosComeBtn,
      (context, set) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(tr.sosComeTitle, style: ogStyle(12, Og.mid)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final m in const [5, 15, 30, 60, 0])
                SizedBox(
                  width: 92,
                  child: OgButton(m == 0 ? tr.sosEtaNone : tr.sosEta(m), color: a, onTap: () => Navigator.of(context).pop(m)),
                ),
            ],
          ),
          if (here != null) ...[const SizedBox(height: 10), OgTick(tr.sosComeWithPos, withPos, onTap: () => set(() => withPos = !withPos))],
        ],
      ),
    );
    if (eta == null) return;
    store.comeTo(alert, eta, at: withPos && here != null ? (lat: here.lat, lon: here.lon) : null);
  }

  void _reply() {
    final i = store.replyTo(alert);
    if (i > 0) store.openChat(i);
  }

  @override
  Widget build(BuildContext context) {
    final x = alert.attach;
    final what = tr.sosCodes[x.num.clamp(0, tr.sosCodes.length - 1)];
    final ended = alert.ended;
    final col = ended ? safeGreen : Og.red;
    final helpers = alert.coming;
    final mine = store.myComing(alert);
    final now = store.clock();
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(border: Border.all(color: alert.mine || ended ? Og.frame : Og.red, width: 1.2)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: ended ? 'ok ' : '!! ',
                  style: TextStyle(color: col),
                ),
                TextSpan(text: '${sosWho(alert, store)} · $what'),
              ],
            ),
            style: ogTitle(Og.text),
          ),
          if (ended) Text(tr.sosEnded(hhmm(DateTime.fromMillisecondsSinceEpoch(alert.endedS! * 1000))), style: ogStyle(11, safeGreen)),
          if (store.foundOf(x.key) case final f? when x.key.isNotEmpty)
            Text(
              tr.searchFoundBy(store.whoKey(f.finder), hhmm(DateTime.fromMillisecondsSinceEpoch(f.timeS * 1000))),
              style: ogStyle(11, safeGreen),
            ),
          Text(sosWhere(alert, store), style: ogStyle(12, Og.text)),
          Text(
            '${hhmm(alert.at)} · ${inMinutes(alert.at, now)}'
            '${alert.mine ? '' : ' · ${tr.hops(alert.hops)}'} · ±${formatDistance(x.accM)}'
            '${alert.count > 1 ? ' · ${tr.sosRepeats(alert.count)}' : ''}'
            '${x.battery != null ? ' · ${tr.sosBattery(x.battery!)}' : ''}',
            style: ogStyle(10, Og.dim),
          ),
          if (alert.mine && !ended) Text(tr.sosHeard(alert.heard), style: ogStyle(11, Og.amber, bold: true)),
          if (helpers.isNotEmpty) ...[
            Text(tr.sosOnTheWay(helpers.length), style: ogStyle(11, safeGreen, bold: true)),
            for (final h in helpers)
              Text(
                '> ${h.name.isEmpty ? store.whoKey(h.key) : h.name} · ${_eta(h)}'
                '${h.arrives == null ? '' : ' · ${hhmm(h.arrives!)}'}'
                '${h.lat != null && h.lon != null ? ' · ${distanceFrom(store, h.lat!, h.lon!)}' : ''}',
                style: ogStyle(11, safeGreen),
              ),
          ],
          if (alert.mine && !ended) ...[
            const SizedBox(height: 6),
            Text(tr.sosRepeatInfo, style: ogStyle(10, Og.dim)),
            const SizedBox(height: 4),
            OgButton(tr.sosEnd, color: safeGreen, onTap: store.endSos),
            Text(tr.sosEndHint, style: ogMeta(Og.mid)),
          ],
          if (!alert.mine && !ended && x.key.isNotEmpty) ...[
            if (mine != null) Text(tr.sosYouComing(_eta(mine)), style: ogStyle(11, safeGreen)),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: OgButton(mine == null ? tr.sosComeBtn : tr.sosComeChange, color: safeGreen, onTap: () => _come(context)),
                ),
                const SizedBox(width: 6),
                Expanded(child: OgButton(tr.sosReplyBtn, onTap: _reply)),
                if (x.accM < sosNoFixAcc * .9) ...[
                  const SizedBox(width: 6),
                  Expanded(child: OgButton(tr.sosMapBtn, onTap: () => store.showOnMap(x.lat, x.lon))),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// "sicher & suche": oben die eigene Sicherheitsmeldung, unten die Suche nach
/// Personen im Netz mit allen Meldungen.
class SafeScreen extends StatefulWidget {
  const SafeScreen({super.key, required this.store, required this.device, required this.onBack, this.people = false});
  final ChatStore store;
  final Device device;
  final VoidCallback onBack;

  /// Gleich zur Personensuche springen.
  final bool people;

  @override
  State<SafeScreen> createState() => _SafeScreenState();
}

class _SafeScreenState extends State<SafeScreen> {
  late int status = widget.store.mySafe?.num ?? 0, people = widget.store.mySafe?.choice ?? 1;
  bool withPos = false, busy = false;
  late final name = TextEditingController(text: widget.store.backend.contacts.first.name);
  final q = TextEditingController();
  final _search = GlobalKey();
  String? note;

  @override
  void initState() {
    super.initState();
    if (widget.people) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = _search.currentContext;
        if (c != null) Scrollable.ensureVisible(c, alignment: 0);
      });
    }
  }

  @override
  void dispose() {
    name.dispose();
    q.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final n = name.text.trim();
    if (busy || n.isEmpty) return;
    ({double lat, double lon})? at;
    if (withPos) {
      setState(() => busy = true);
      final f = await widget.device.locate();
      if (f != null) {
        widget.store.here = (lat: f.lat, lon: f.lon, acc: f.accM);
        at = (lat: f.lat, lon: f.lon);
      }
      if (!mounted) return;
    }
    widget.store.sendSafe(status, people, n, at: at);
    setState(() => busy = false);
  }

  void _seek() {
    final t = q.text.trim();
    setState(() => note = widget.store.seek(t) ? tr.seekSent(t) : tr.seekTooShort);
  }

  Future<void> _pickStatus() async {
    final i = await ogDialog<int>(
      context,
      tr.statusLabel.replaceAll(':', ''),
      (context, set) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < tr.safeStatus.length; i++)
            OgTick(tr.safeStatus[i], status == i, arrow: true, color: safeGreen, onTap: () => Navigator.of(context).pop(i)),
        ],
      ),
    );
    if (i != null && mounted) setState(() => status = i);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final mine = s.mySafe;
    final seeking = s.seekingMe;
    final t = q.text.trim();
    final list = t.length < 2
        ? s.safes
        : [
            for (final a in s.safes)
              if (ChatStore.nameMatches(a.text, t)) a,
          ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OgHeader(tr.pageSafe, style: HeaderStyle.big),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(OgSp.lg, 24, OgSp.lg, OgSp.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TitleLine(ogUpper(tr.pageSafe)),
                const SizedBox(height: 8),
                Text(
                  mine == null
                      ? '${ogUpper(tr.statusLabel)} ${tr.statusNone}'
                      : ogUpper(
                          '${tr.statusLabel} ${mine.num == 0 ? tr.safeTitle : tr.safeStatus[mine.num.clamp(0, tr.safeStatus.length - 1)]}',
                        ),
                  style: ogStyle(13, Og.text),
                ),
                if (mine != null) Text(tr.safeSent(hhmm(mine.time)), style: ogMeta(Og.mid)),
                if (seeking != null) ...[
                  const SizedBox(height: 8),
                  Text('?? ${tr.seekingYou(seeking.query)}', style: ogStyle(13, Og.amber, bold: true)),
                ],
                HatchPanel(
                  title: tr.safeSection,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 9),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      InkWell(
                        onTap: () => setState(() => status = 0),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 30),
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  '[${status == 0 ? '■' : ' '}] ${ogUpper(tr.safeTitle)}${mine?.num == 0 && status == 0 ? ' ${tr.activeTag}' : ''}',
                                  style: ogStyle(13, status == 0 ? safeGreen : Og.text),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: _pickStatus,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 30),
                          child: Row(
                            children: [
                              Expanded(child: Text('${tr.statusLabel} ${tr.safeStatus[status]}', style: ogStyle(13, Og.text))),
                              Text('[...]', style: ogStyle(13, Og.mid)),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(
                        height: 30 * (MediaQuery.textScalerOf(context).scale(10) / 10),
                        child: Row(
                          children: [
                            Text('${tr.peopleCount} $people ', style: ogStyle(13, Og.text)),
                            OgStepper(
                              plain: true,
                              value: people,
                              max: 255,
                              label: tr.safePeople,
                              onChanged: (v) => setState(() => people = v),
                            ),
                          ],
                        ),
                      ),
                      OgInput(controller: name, label: tr.nameLabel, maxLength: 24, color: safeGreen),
                      OgTick(tr.safeWithPos, withPos, color: safeGreen, onTap: () => setState(() => withPos = !withPos)),
                      const SizedBox(height: 8),
                      OgButton(busy ? '...' : tr.safeSend, onTap: _send),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(tr.safeInfo, style: ogMeta(Og.mid)),
                HatchPanel(
                  key: _search,
                  title: tr.seekSection,
                  padding: const EdgeInsets.fromLTRB(16, 5, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      OgInput(
                        controller: q,
                        label: tr.seekLabel,
                        hint: tr.seekHint,
                        maxLength: 24,
                        color: Og.amber,
                        onChanged: (_) => setState(() => note = null),
                        onSubmitted: (_) => _seek(),
                      ),
                      OgButton(tr.seekSend, onTap: _seek),
                      if (note != null) Text(note!, style: ogStyle(13, Og.amber)),
                      const SizedBox(height: 10),
                      Text(tr.safeInNet(list.length), style: ogMeta(Og.mid)),
                      if (list.isEmpty) Text(tr.none, style: ogStyle(13, Og.mid)),
                      for (final a in list) SafeTile(safe: a, store: s),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                OgButton(tr.backBtn, upper: false, onTap: widget.onBack),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Eine Sicherheitsmeldung: wer, Zustand, Personen, grob wo, wann.
class SafeTile extends StatelessWidget {
  const SafeTile({super.key, required this.safe, required this.store});
  final Attach safe;
  final ChatStore store;

  @override
  Widget build(BuildContext context) {
    final a = safe;
    final peer = store.safePeer[a.key] ?? 0;
    final mine = a.key == store.mySafeKey;
    // Name aus der Meldung; bei Kontakten die geprueft bekannte Kennung dazu
    final who = mine
        ? '${a.text} (${tr.you})'
        : peer > 0
        ? store.backend.contacts[peer].handle
        : a.text;
    final st = tr.safeStatus[a.num.clamp(0, tr.safeStatus.length - 1)];
    final where = a.accM > 0 ? distanceFrom(store, a.lat, a.lon) : '';
    Widget line(String t, [Color c = Og.text]) => Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '> ',
            style: TextStyle(color: Og.mid),
          ),
          TextSpan(text: t),
        ],
      ),
      style: ogStyle(13, c, height: 1.4),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${tr.foundLabel} $who${peer > 0 && !who.startsWith(a.text) ? ' (${a.text})' : ''}',
            style: ogStyle(13, Og.text, height: 1.4),
          ),
          line('${tr.statusLabel} $st', a.num == 4 ? Og.amber : Og.text),
          line([tr.safePeopleN(a.choice), if (where.isNotEmpty) '~$where', inMinutes(a.time, store.clock())].join(' · ')),
        ],
      ),
    );
  }
}

/// "S O S\n\nLange\ndruecken" -> ("!! S O S !!", "LANGE DRUECKEN").
(String, String) sosLines(String t) {
  final parts = t.split('\n\n');
  final head = ogUpper(parts.first.replaceAll('\n', ' '));
  final rest = ogUpper(parts.skip(1).join(' ').replaceAll('\n', ' '));
  return (head.startsWith('S O S') ? '!! $head !!' : head, rest);
}

/// Grosser Notruf-Block: Rahmen, darin ein zweiter mit gestrichelten Seiten;
/// beim Halten fuellt er sich von links.
class SosBlock extends StatelessWidget {
  const SosBlock({super.key, required this.color, required this.progress, required this.head, required this.rest, required this.hint});
  final Color color;
  final double progress;
  final String head, rest, hint;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 157),
    decoration: BoxDecoration(
      color: Og.tint(color),
      border: Border.all(color: color, width: 1.5),
    ),
    child: CustomPaint(
      painter: _HoldPainter(color, progress),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: CustomPaint(
          painter: _DashSides(color),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 18, 12, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(head, maxLines: 1, softWrap: false, style: ogHero(color)),
                ),
                const SizedBox(height: 5),
                Text(rest, textAlign: TextAlign.center, style: ogStyle(13, color)),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(hint, maxLines: 1, softWrap: false, style: ogStyle(13, color)),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _HoldPainter extends CustomPainter {
  _HoldPainter(this.color, this.p);
  final Color color;
  final double p;

  @override
  void paint(Canvas c, Size s) {
    if (p > 0) c.drawRect(Rect.fromLTWH(0, 0, s.width * p, s.height), Paint()..color = color.o(.35));
  }

  @override
  bool shouldRepaint(_HoldPainter o) => o.p != p || o.color != color;
}

/// Innerer Rahmen: oben und unten eine Linie, die Seiten gestrichelt.
class _DashSides extends CustomPainter {
  _DashSides(this.color);
  final Color color;

  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.4;
    c.drawLine(Offset.zero, Offset(s.width, 0), p);
    c.drawLine(Offset(0, s.height), Offset(s.width, s.height), p);
    const k = 12.0, gap = 8.0;
    final n = ((s.height - 2 * k - gap) / 34).round().clamp(1, 9);
    final seg = (s.height - 2 * k - gap * (n + 1)) / n;
    for (final x in [.7, s.width - .7]) {
      c.drawLine(Offset(x, 0), Offset(x, k), p);
      c.drawLine(Offset(x, s.height - k), Offset(x, s.height), p);
      for (var i = 0; i < n; i++) {
        final y = k + gap + i * (seg + gap);
        c.drawLine(Offset(x, y), Offset(x, y + seg), p);
      }
    }
  }

  @override
  bool shouldRepaint(_DashSides o) => o.color != color;
}
