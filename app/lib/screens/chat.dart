import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../art/logos.dart';
import '../art/stickers.dart';
import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../backend/device.dart';
import 'attach_ui.dart';
import 'chats.dart';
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
    final msgs = s.of(widget.peer);
    if (msgs.length != _lastCount) {
      _lastCount = msgs.length;
      _toBottom();
    }
    final draft = _ctl.text;
    final packed = draft.isEmpty ? 0 : s.backend.packedSize(draft);
    return Column(
      children: [
        OgHeader(
          p?.handle ?? s.groupName(widget.peer),
          leading: Semantics(
            button: true,
            label: tr.back,
            child: InkWell(
              onTap: widget.onBack,
              child: Container(
                constraints: const BoxConstraints(minWidth: 36, minHeight: 48),
                alignment: Alignment.center,
                child: Text('<', style: ogStyle(18, a, bold: true)),
              ),
            ),
          ),
          right: p == null
              ? Semantics(
                  button: true,
                  label: tr.groupInfoSem,
                  child: InkWell(
                    onTap: () => groupInfoDialog(context, s, widget.peer),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 48),
                      alignment: Alignment.center,
                      child: Text('[${tr.groupTag}]', style: ogStyle(11, a)),
                    ),
                  ),
                )
              : LogoView(style: p.logoStyle, variant: p.logoVariant, cols: 17, rows: 10, fontSize: 4),
          sub: p == null
              ? Text(
                  g == null ? tr.groupRemovedNote : '${tr.members(g.members.length)} · ${tr.encrypted}',
                  style: ogStyle(10, g == null ? Og.amber : Og.dim),
                )
              : Text(
                  s.typing.contains(p.index) ? tr.typing : '${tr.hops(p.hops)} · ${tr.encrypted} · ${p.fingerprint.substring(0, 9)}',
                  style: ogStyle(10, Og.dim),
                ),
        ),
        // aus der Gruppe entfernt: Verlauf bleibt, schreiben geht nicht mehr
        if (gone)
          Container(
            margin: const EdgeInsets.fromLTRB(10, 6, 10, 0),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(border: Border.all(color: Og.amber.o(.6))),
            child: Row(
              children: [
                Expanded(child: Text(tr.groupRemovedNote, style: ogStyle(10, Og.amber))),
                const SizedBox(width: 6),
                SizedBox(
                  width: 110,
                  child: OgButton(tr.deleteChat, color: Og.amber, minHeight: 30, fontSize: 11, onTap: () => s.leaveGroup(widget.peer)),
                ),
              ],
            ),
          ),
        // vorlaeufiger Kontakt aus einem Notruf: noch nicht geprueft
        if (p != null && p.fromSos)
          Container(
            margin: const EdgeInsets.fromLTRB(10, 6, 10, 0),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(border: Border.all(color: Og.amber.o(.6))),
            child: Row(
              children: [
                Expanded(child: Text(tr.sosContactNote, style: ogStyle(10, Og.amber))),
                const SizedBox(width: 6),
                SizedBox(
                  width: 90,
                  child: OgButton(tr.sosContactKeep, color: Og.amber, minHeight: 30, fontSize: 11, onTap: () => s.keepContact(widget.peer)),
                ),
              ],
            ),
          ),
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
        if (gone)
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
          Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Og.frame, width: .5)),
            ),
            padding: const EdgeInsets.fromLTRB(OgSp.lg, 0, OgSp.lg, OgSp.sm),
            child: Stack(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 14),
                  decoration: BoxDecoration(border: Border.all(color: Og.borderOf(a))),
                  padding: const EdgeInsets.fromLTRB(2, 2, 2, 0),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Semantics(
                            button: true,
                            label: tr.stickerSem,
                            child: InkWell(
                              onTap: () => setState(() {
                                _stickers = !_stickers;
                                _menu = false;
                              }),
                              child: Container(width: 44, height: 44, alignment: Alignment.center, child: _chip(_stickers ? 'x' : ':)', a)),
                            ),
                          ),
                          Semantics(
                            button: true,
                            label: tr.attachSem,
                            child: InkWell(
                              onTap: () => setState(() {
                                _menu = !_menu;
                                _stickers = false;
                              }),
                              child: Container(width: 36, height: 44, alignment: Alignment.center, child: _chip(_menu ? 'x' : '+', a)),
                            ),
                          ),
                          Expanded(
                            child: TextField(
                              controller: _ctl,
                              onSubmitted: (_) => _send(),
                              cursorColor: a,
                              style: ogStyle(13, Og.bright),
                              decoration: InputDecoration(
                                isDense: true,
                                hintText: tr.messageHint,
                                hintStyle: ogStyle(13, Og.faint),
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                          // Platz fuer [SENDEN] auf der Rahmenlinie
                          const SizedBox(width: 64),
                        ],
                      ),
                      if (_note != null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(_note!, style: ogStyle(10, Og.amber)),
                        ),
                      if (draft.isNotEmpty)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(tr.draftInfo(draft.length, packed, packed + (p == null ? 144 : 31)), style: ogStyle(10, Og.dim)),
                        ),
                    ],
                  ),
                ),
                Positioned(
                  right: 10,
                  top: 0,
                  child: Semantics(
                    button: true,
                    enabled: draft.trim().isNotEmpty,
                    child: InkWell(
                      onTap: draft.trim().isEmpty ? null : _send,
                      child: Container(
                        height: 48,
                        constraints: const BoxConstraints(minWidth: 48),
                        // Mitte des Labels auf der Rahmenlinie (14 von oben)
                        alignment: const Alignment(0, -.42),
                        child: Container(
                          color: Og.bg,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('[', style: ogButton(draft.trim().isEmpty ? Og.faint : a)),
                              Text(ogUpper(tr.send), style: ogButton(draft.trim().isEmpty ? Og.faint : a)),
                              Text(']', style: ogButton(draft.trim().isEmpty ? Og.faint : a)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Kleines Kaestchen fuer ":)" und "+" in der Eingabezeile.
Widget _chip(String t, Color a) => Container(
  width: 26,
  height: 24,
  alignment: Alignment.center,
  decoration: BoxDecoration(
    color: Og.panel,
    border: Border.all(color: Og.frame),
  ),
  child: Text(t, style: ogStyle(12, a, bold: true)),
);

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
        ? '${hhmm(m.at)} · ${m.bytes} b · ${group ? _groupMeta() : '${receiptMark(m.receipt)} ${tr.receipts[m.receipt.index]}'}'
        : '${hhmm(m.at)} · ${tr.hops(m.hops)}';
    final metaColor = !m.out
        ? Og.dim
        : switch (m.receipt) {
            Receipt.read => a,
            Receipt.failed => Og.red,
            Receipt.waiting => Og.amber,
            _ => Og.dim,
          };
    final hint = m.out ? _hint(m) : null;
    final Widget body = m.attach != null
        ? AttachBody(m: m, store: store, peer: peer, device: device)
        : m.sticker != null
        ? _StickerView(stickers[m.sticker! % stickers.length], color: m.out ? a : Og.text)
        : Text(m.text, style: ogStyle(13, m.out ? Og.bright : Og.text, height: 1.35));
    final bubble = Align(
      alignment: m.out ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .82),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            crossAxisAlignment: m.out ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              // wie in der Vorlage: graue Blase mit duennem Rahmen, Zeit und Stand darunter
              Container(
                padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
                decoration: BoxDecoration(
                  // eigene: bgSurfaceActive + borderPhosphor; eingehende: bgSurface + borderNeutral
                  color: m.out ? Og.panelActive : Og.panel,
                  border: Border.all(color: m.out ? Og.borderOf(a) : Og.line),
                ),
                child: Column(
                  crossAxisAlignment: m.out ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  children: [
                    if (!m.out && ChatStore.isGroup(peer)) Text(name, style: ogStyle(10, a)),
                    body,
                  ],
                ),
              ),
              const SizedBox(height: 3),
              Text(
                meta,
                style: ogStyle(
                  10,
                  metaColor,
                ).copyWith(shadows: m.out && m.receipt == Receipt.read ? [Shadow(color: a, blurRadius: 6)] : null),
              ),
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
    final a = OgScope.of(context).accent;
    return Container(
      height: 230,
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: a.o(.2))),
      ),
      child: GridView.builder(
        padding: const EdgeInsets.all(6),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, childAspectRatio: 1.2),
        itemCount: stickers.length,
        itemBuilder: (context, i) => InkWell(
          onTap: () => onPick(i),
          child: Container(
            margin: const EdgeInsets.all(2),
            decoration: BoxDecoration(border: Border.all(color: a.o(.15))),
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
