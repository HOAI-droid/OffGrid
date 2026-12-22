import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../art/stickers.dart';
import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../backend/device.dart';
import 'attach_ui.dart';
import 'chats.dart' show receiptMark;
import 'group.dart';
import 'shell.dart';
import '../l10n/strings.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.store, required this.peer, required this.onBack, required this.device});
  final ChatStore store;
  final Device device;
  final int peer;
  final VoidCallback onBack;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _ctl = TextEditingController();
  final _scroll = ScrollController();
  bool _stickers = false, _menu = false;
  int _lastCount = 0;
  String? _note;
  Timer? _noteTimer;

  void _say(String t) {
    _noteTimer?.cancel();
    setState(() => _note = t);
    _noteTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _note = null);
    });
  }

  Future<Fix?> _locate() async {
    _say(tr.searchingGps);
    final f = await widget.device.locate();
    if (f == null) {
      _say(tr.noGpsLong);
      return null;
    }
    widget.store.here = (lat: f.lat, lon: f.lon, acc: f.accM);
    setState(() => _note = null);
    return f;
  }

  Future<void> _attach(AttachAction act) async {
    setState(() => _menu = false);
    final s = widget.store, b = s.backend, d = widget.device;
    Attach? x;
    switch (act) {
      case AttachAction.phrases:
        x = await composePhrases(context);
      case AttachAction.position:
        final f = await _locate();
        if (f != null) x = Attach.position(f.lat, f.lon, f.accM);
      case AttachAction.meet:
        final f = await _locate();
        if (f != null && mounted) x = await composeMeet(context, f, s.clock());
      case AttachAction.poll:
        x = await composePoll(context);
      case AttachAction.photo:
        final cam = await askCamera(context);
        if (cam == null) return;
        final img = await d.pickPhoto(camera: cam);
        if (img != null && mounted) x = await composePhoto(context, b, img);
      case AttachAction.voice:
        x = await composeVoice(context, b, d);
      case AttachAction.sensors:
        final r = await d.sensors();
        if (r.isEmpty) {
          _say(tr.noSensors);
          return;
        }
        x = Attach(AttachKind.sensor, battery: r.battery, pressureHpa: r.pressureHpa, altitudeM: r.altitudeM);
    }
    if (x == null) return;
    if (s.sendAttach(widget.peer, x) == null) _say(tr.sendFailed);
  }

  @override
  void initState() {
    super.initState();
    _ctl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _noteTimer?.cancel();
    _ctl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final t = _ctl.text.trim();
    if (t.isEmpty) return;
    widget.store.send(widget.peer, t);
    _ctl.clear();
  }

  void _toBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
  });

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final s = widget.store;
    if (ChatStore.isGroup(widget.peer)) return _build(context, a, s, null);
    return _build(context, a, s, s.backend.contacts[widget.peer]);
  }

  /// [p] = Kontakt, null im Gruppen-Chat.
  Widget _build(BuildContext context, Color a, ChatStore s, Contact? p) {
    final g = p == null ? s.groupOf(widget.peer) : null;
    final gone = p == null && g == null;
    final msgs = s.shown(widget.peer);
    if (msgs.length != _lastCount) {
      _lastCount = msgs.length;
      _toBottom();
    }
    final draft = _ctl.text;
    final packed = draft.isEmpty ? 0 : s.backend.packedSize(draft);
    return Column(
      children: [
        OgHeader(
          p == null ? tr.groupTag : tr.chat,
          onBack: widget.onBack,
          action: p == null
              ? Semantics(
                  button: true,
                  label: tr.groupInfoSem,
                  child: InkWell(
                    onTap: () => groupInfoDialog(context, s, widget.peer),
                    child: Container(
                      height: 48,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text('[${tr.groupTag}]', style: ogMeta(a)),
                    ),
                  ),
                )
              : Semantics(
                  button: true,
                  label: tr.pageContact,
                  child: InkWell(
                    onTap: () => Shell.open(context, SubPage.contact),
                    child: Container(
                      height: 48,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SignalBars(_strength(s, p)),
                          Text(' ${_way(s, p)}', style: ogMeta(Og.mid)),
                        ],
                      ),
                    ),
                  ),
                ),
          sub: Text(
            p == null
                ? (g == null ? s.groupName(widget.peer) : '${s.groupName(widget.peer)} · ${tr.members(g.members.length)}')
                : s.typing.contains(p.index)
                ? '${p.handle} · ${tr.typing}'
                : '${p.handle} · ${p.blocked ? tr.blocked : '${tr.hops(p.hops)} · ${tr.encrypted}'}',
          ),
        ),
        // aus der Gruppe entfernt: Verlauf bleibt, schreiben geht nicht mehr
        if (gone)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            padding: const EdgeInsets.fromLTRB(10, 4, 6, 4),
            decoration: BoxDecoration(
              color: Og.tint(Og.amber),
              border: Border.all(color: Og.amber, width: 1.2),
            ),
            child: Row(
              children: [
                Expanded(child: Text(tr.groupRemovedNote, style: ogStyle(10, Og.amber))),
                const SizedBox(width: 6),
                SizedBox(
                  width: 110,
                  child: OgButton(tr.deleteChat, color: Og.amber, onTap: () => s.leaveGroup(widget.peer)),
                ),
              ],
            ),
          ),
        // blockiert: seine Antworten kaemen nicht an, also auch kein Eingabefeld
        if (p != null && p.blocked)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            padding: const EdgeInsets.fromLTRB(10, 4, 6, 4),
            decoration: BoxDecoration(
              color: Og.tint(Og.amber),
              border: Border.all(color: Og.amber, width: 1.2),
            ),
            child: Row(
              children: [
                Expanded(child: Text(tr.blockedNote, style: ogStyle(10, Og.amber))),
                const SizedBox(width: 6),
                SizedBox(
                  width: 110,
                  child: OgButton(tr.unblock, color: Og.amber, onTap: () => s.setBlocked(widget.peer, false)),
                ),
              ],
            ),
          ),
        // vorlaeufiger Kontakt aus einem Notruf: noch nicht geprueft
        if (p != null && p.fromSos)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            padding: const EdgeInsets.fromLTRB(10, 4, 6, 4),
            decoration: BoxDecoration(
              color: Og.tint(Og.amber),
              border: Border.all(color: Og.amber, width: 1.2),
            ),
            child: Row(
              children: [
                Expanded(child: Text(tr.sosContactNote, style: ogStyle(10, Og.amber))),
                const SizedBox(width: 6),
                SizedBox(
                  width: 90,
                  child: OgButton(tr.sosContactKeep, color: Og.amber, onTap: () => s.keepContact(widget.peer)),
                ),
              ],
            ),
          ),
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(16, 21, 16, 8),
            itemCount: msgs.length,
            itemBuilder: (context, i) => _Bubble(
              m: msgs[i],
              name: p?.name ?? s.memberName(widget.peer, msgs[i].from),
              store: s,
              peer: widget.peer,
              device: widget.device,
            ),
          ),
        ),
        if (gone || (p?.blocked ?? false))
          const SizedBox(height: 8)
        else ...[
          if (_menu) AttachMenu(onPick: _attach),
          if (_stickers)
            _StickerPicker(
              onPick: (id) {
                s.send(widget.peer, '', sticker: id);
                setState(() => _stickers = false);
              },
            ),
          _InputLine(
            controller: _ctl,
            stickers: _stickers,
            menu: _menu,
            onStickers: () => setState(() {
              _stickers = !_stickers;
              _menu = false;
            }),
            onMenu: () => setState(() {
              _menu = !_menu;
              _stickers = false;
            }),
            onSend: draft.trim().isEmpty ? null : _send,
            onSubmit: _send,
            below: [
              if (_note != null) Text(_note!, style: ogMeta(Og.amber)),
              if (draft.isNotEmpty) Text(tr.draftInfo(draft.length, packed, packed + (p == null ? 144 : 31)), style: ogMeta(Og.mid)),
            ],
          ),
        ],
      ],
    );
  }

  /// 1..4 Balken: gemessene Staerke, wenn direkt verbunden, sonst je Hop einer weniger.
  static int _strength(ChatStore s, Contact p) {
    final n = s.backend.nearby.where((n) => n.key == p.key && n.key.isNotEmpty).firstOrNull;
    if (n == null) return (5 - p.hops).clamp(1, 3);
    return n.link >= 0x10000 ? 4 : ((n.rssi + 100) / 12).round().clamp(1, 4);
  }

  /// Weg zum Kontakt: direkt per BLE/WLAN oder ueber andere (MESH).
  static String _way(ChatStore s, Contact p) {
    final n = s.backend.nearby.where((n) => n.key == p.key && n.key.isNotEmpty).firstOrNull;
    return n == null
        ? 'MESH'
        : n.link >= 0x10000
        ? ogUpper(tr.wifi)
        : 'BLE';
  }
}

/// Vier Balken wie die Empfangsanzeige des Handys.
class SignalBars extends StatelessWidget {
  const SignalBars(this.level, {super.key});
  final int level;

  @override
  Widget build(BuildContext context) => CustomPaint(size: const Size(15, 13), painter: _SignalPainter(level, OgScope.of(context).accent));
}

class _SignalPainter extends CustomPainter {
  _SignalPainter(this.level, this.color);
  final int level;
  final Color color;

  @override
  void paint(Canvas c, Size s) {
    for (var i = 0; i < 4; i++) {
      final h = s.height * (.3 + .7 * i / 3);
      c.drawRect(Rect.fromLTWH(i * 4.0, s.height - h, 2.8, h), Paint()..color = i < level ? color : Og.faint);
    }
  }

  @override
  bool shouldRepaint(_SignalPainter o) => o.level != level || o.color != color;
}

/// Eingabezeile im offenen Rahmen, `[SENDEN]` steht auf der oberen Linie.
class _InputLine extends StatelessWidget {
  const _InputLine({
    required this.controller,
    required this.stickers,
    required this.menu,
    required this.onStickers,
    required this.onMenu,
    required this.onSend,
    required this.onSubmit,
    required this.below,
  });
  final TextEditingController controller;
  final bool stickers, menu;
  final VoidCallback onStickers, onMenu, onSubmit;
  final VoidCallback? onSend;
  final List<Widget> below;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    Widget chip(String t, String sem, VoidCallback onTap) => Semantics(
      button: true,
      label: sem,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: 34,
          height: 48,
          alignment: Alignment.center,
          child: Container(
            width: 27,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: Og.chip, borderRadius: BorderRadius.circular(5)),
            child: Text(t, style: ogStyle(13, Og.text, height: 1.1)),
          ),
        ),
      ),
    );
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Og.line, width: 1.2)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 17),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 22),
            child: CustomPaint(
              painter: _OpenFrame(),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 5, 10, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        chip(stickers ? 'x' : ':)', tr.stickerSem, onStickers),
                        chip(menu ? 'x' : '+', tr.attachSem, onMenu),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextField(
                            controller: controller,
                            onSubmitted: (_) => onSubmit(),
                            cursorColor: a,
                            style: ogStyle(13, Og.text),
                            decoration: InputDecoration(
                              isDense: true,
                              hintText: tr.messageHint,
                              hintStyle: ogStyle(13, Og.mid),
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                    ...below,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            right: 8,
            top: 0,
            child: Semantics(
              button: true,
              enabled: onSend != null,
              child: InkWell(
                onTap: onSend,
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  color: Colors.transparent,
                  child: Container(
                    color: Og.bg,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('[', style: ogButton(a)),
                        Text(ogUpper(tr.send), style: ogButton(a)),
                        Text(']', style: ogButton(a)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Rahmen mit unterbrochenen Seiten wie in der Vorlage.
class _OpenFrame extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = Og.frame
      ..strokeWidth = 1.2;
    final h = s.height, w = s.width;
    c.drawLine(Offset.zero, Offset(w, 0), p);
    c.drawLine(Offset(0, h), Offset(w, h), p);
    for (final x in [.6, w - .6]) {
      c.drawLine(Offset(x, 0), Offset(x, 11), p);
      c.drawLine(Offset(x, h - 11), Offset(x, h), p);
      c.drawLine(Offset(x, h / 2 - 10), Offset(x, h / 2 + 10), p);
    }
  }

  @override
  bool shouldRepaint(_OpenFrame o) => false;
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.m, required this.name, required this.store, required this.peer, required this.device});
  final Msg m;
  final String name;
  final ChatStore store;
  final int peer;
  final Device device;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final group = ChatStore.isGroup(peer);
    final meta = m.out
        ? '${hhmm(m.at)} · ${m.bytes}b · ${group ? _groupMeta() : '${receiptMark(m.receipt)} ${tr.receipts[m.receipt.index]}'}'
        : '${hhmm(m.at)} · ${tr.hops(m.hops)}';
    final metaColor = !m.out
        ? Og.dim
        : switch (m.receipt) {
            Receipt.failed => Og.red,
            Receipt.waiting => Og.amber,
            _ => Og.dim,
          };
    final hint = m.out ? _hint(m) : null;
    final Widget body = m.attach != null
        ? AttachBody(m: m, store: store, peer: peer, device: device)
        : m.sticker != null
        ? _StickerView(stickers[m.sticker! % stickers.length], color: m.out ? a : Og.text)
        : Text(m.text, style: ogStyle(13, Og.text, height: 1.27));
    final card = hasCard(m.attach);
    const r = Radius.circular(5);
    final bubble = Align(
      alignment: m.out ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: card ? 326 * (MediaQuery.textScalerOf(context).scale(10) / 10).clamp(1, 1.1) : MediaQuery.sizeOf(context).width * .82,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: m.out ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              // wie in der Vorlage: Blase mit duennem Rahmen und einer eckigen
              // Ecke zum Absender hin; Umfrage, Position ... als eigener Kasten
              if (!m.out && group) Text(name, style: ogMeta(a)),
              if (card)
                body
              else
                Container(
                  padding: const EdgeInsets.fromLTRB(13, 11, 13, 11),
                  decoration: BoxDecoration(
                    color: m.out ? Og.panelActive : Og.panel,
                    border: Border.all(color: Og.frame, width: 1.2),
                    borderRadius: BorderRadius.only(
                      topLeft: r,
                      topRight: r,
                      bottomLeft: m.out ? r : Radius.zero,
                      bottomRight: m.out ? Radius.zero : r,
                    ),
                  ),
                  child: body,
                ),
              const SizedBox(height: 3),
              Text(meta, style: ogMeta(metaColor)),
              // was die Lage ist und was hilft
              if (hint != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    hint,
                    textAlign: TextAlign.right,
                    style: ogStyle(
                      10,
                      m.receipt == Receipt.failed
                          ? Og.red
                          : m.receipt == Receipt.waiting
                          ? Og.amber
                          : Og.mid,
                    ),
                  ),
                ),
              if (m.out && m.receipt == Receipt.failed)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: SizedBox(
                    width: 180,
                    child: OgButton(tr.resendBtn, color: Og.red, onTap: () => store.resend(peer, m)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (!m.out) return bubble;
    // eigene Nachricht antippen: Verlauf der Zustellung (Gruppe: wer hat sie)
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => group ? groupReceiptDialog(context, store, peer, m) : _history(context),
      child: bubble,
    );
  }

  /// "angekommen bei 3 von 5 · gelesen von 2 von 5" (ohne Antwort: wie 1:1).
  String _groupMeta() {
    final r = store.groupReceipts(peer, m);
    if (r.isEmpty || !r.any((x) => x.delivered)) return '${receiptMark(m.receipt)} ${tr.receipts[m.receipt.index]}';
    final d = r.where((x) => x.delivered).length, rd = r.where((x) => x.read).length;
    return rd == 0 ? tr.groupDelivered(d, r.length) : '${tr.groupDelivered(d, r.length)} · ${tr.groupRead(rd, r.length)}';
  }

  /// Ein Satz zur Lage einer eigenen Nachricht, oder null.
  String? _hint(Msg m) {
    final b = store.backend;
    switch (m.receipt) {
      case Receipt.waiting:
        // Foto, Sprache, Skizze gehen nicht ueber LoRa: ehrlich sagen, worauf es wartet
        if (store.waitsOffLora(m)) return tr.notOverLora;
        final issue = b.radioIssue;
        if (issue != null && !b.online) return tr.radioIssues[issue.index];
        if (!b.connected) return tr.waitNoOne;
        // direkt daneben, aber mit aelterer Version: sie kann neue Nachrichten nicht lesen
        if (!ChatStore.isGroup(peer) && b.nearby.any((n) => n.outdated && n.key == b.contacts[peer].key)) return '$name: ${tr.outdated}';
        return null;
      case Receipt.inMesh when ChatStore.isGroup(peer):
        return null;
      case Receipt.inMesh:
        final since = m.timeOf(Receipt.inMesh) ?? m.at;
        return store.clock().difference(since) >= msgLongWay ? tr.longWay(name) : null;
      case Receipt.failed:
        return tr.failedInfo(name);
      case Receipt.delivered || Receipt.read:
        return null;
    }
  }

  void _history(BuildContext context) {
    final a = OgScope.of(context).accent;
    final rows = <(String, DateTime?, Color)>[
      (tr.receiptSentAt, m.at, Og.text),
      if (m.receipt == Receipt.failed) ...[
        if (m.timeOf(Receipt.inMesh) != null) (tr.receipts[Receipt.inMesh.index], m.timeOf(Receipt.inMesh), Og.text),
        (tr.receipts[Receipt.failed.index], m.timeOf(Receipt.failed), Og.red),
      ] else
        for (final r in [Receipt.inMesh, Receipt.delivered, Receipt.read])
          (tr.receipts[r.index], m.timeOf(r) ?? (r.index <= m.receipt.index ? m.at : null), r == Receipt.read ? a : Og.text),
    ];
    ogDialog<void>(
      context,
      tr.receiptTitle,
      (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (label, at, c) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Text('${at == null ? '…    ' : hhmm(at)}  $label', style: ogStyle(13, at == null ? Og.faint : c)),
            ),
          if (_hint(m) case final h?) ...[const SizedBox(height: 8), Text(h, style: ogStyle(11, Og.mid, height: 1.35))],
          if (techInfo) ...[const SizedBox(height: 8), Text('${m.bytes} b · id ${m.msgId.toRadixString(16)}', style: ogStyle(10, Og.dim))],
        ],
      ),
      actions: (context) => [OgButton(tr.close, onTap: () => Navigator.of(context).pop())],
    );
  }
}

class _StickerView extends StatelessWidget {
  const _StickerView(this.s, {required this.color, this.size = 12});
  final Sticker s;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${tr.stickerSem} ${tr.stickerNames[s.id % tr.stickerNames.length]}',
    child: Frames(
      builder: (context, f) => Text(s.frames[(f ~/ 4) % s.frames.length], softWrap: false, style: ogStyle(size, color, height: 1.1)),
    ),
  );
}

class _StickerPicker extends StatelessWidget {
  const _StickerPicker({required this.onPick});
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 230,
      decoration: BoxDecoration(
        border: const Border(top: BorderSide(color: Og.line, width: 1.2)),
      ),
      child: GridView.builder(
        padding: const EdgeInsets.all(6),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, childAspectRatio: 1.2),
        itemCount: stickers.length,
        itemBuilder: (context, i) => InkWell(
          onTap: () => onPick(i),
          child: Container(
            margin: const EdgeInsets.all(2),
            decoration: BoxDecoration(border: Border.all(color: Og.line)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: FittedBox(child: _StickerView(stickers[i], color: Og.text, size: 9)),
                ),
                Text(tr.stickerNames[i % tr.stickerNames.length], style: ogStyle(8, Og.dim)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
