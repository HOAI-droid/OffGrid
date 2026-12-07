import 'package:material_ui/material_ui.dart';

import '../art/logos.dart';
import '../art/stickers.dart';
import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import 'chats.dart';
import 'shell.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.store, required this.peer, required this.onBack});
  final ChatStore store;
  final int peer;
  final VoidCallback onBack;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _ctl = TextEditingController();
  final _scroll = ScrollController();
  bool _stickers = false;
  int _lastCount = 0;

  @override
  void initState() {
    super.initState();
    _ctl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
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
    final p = s.backend.contacts[widget.peer];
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
          p.handle,
          leading: Semantics(
            button: true,
            label: 'zurueck',
            child: InkWell(
              onTap: widget.onBack,
              child: Padding(padding: const EdgeInsets.only(right: 10), child: Text('<', style: ogStyle(18, a, bold: true))),
            ),
          ),
          right: Row(children: [
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(s.typing.contains(p.index) ? 'schreibt ...' : '${p.hops} hops · e2e', style: ogStyle(10, Og.dim)),
              Text(p.fingerprint.substring(0, 9), style: ogStyle(10, Og.faint)),
            ]),
            const SizedBox(width: 8),
            LogoView(style: p.logoStyle, variant: p.logoVariant, cols: 17, rows: 10, fontSize: 4),
          ]),
        ),
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            itemCount: msgs.length,
            itemBuilder: (context, i) => _Bubble(m: msgs[i], name: p.name),
          ),
        ),
        if (_stickers) _StickerPicker(onPick: (id) {
          s.send(widget.peer, '', sticker: id);
          setState(() => _stickers = false);
        }),
        Container(
          decoration: BoxDecoration(border: Border(top: BorderSide(color: a.o(.2)))),
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
          child: Column(
            children: [
              Row(
                children: [
                  Semantics(
                    button: true,
                    label: 'Sticker',
                    child: InkWell(
                      onTap: () => setState(() => _stickers = !_stickers),
                      child: Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        child: Text(_stickers ? 'x' : ':)', style: ogStyle(14, a, bold: true)),
                      ),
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
                        hintText: 'nachricht ...',
                        hintStyle: ogStyle(13, Og.faint),
                        prefixText: '> ',
                        prefixStyle: ogStyle(13, a),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  OgButton('senden', onTap: draft.trim().isEmpty ? null : _send, filled: draft.trim().isNotEmpty, minHeight: 40),
                ],
              ),
              if (draft.isNotEmpty)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${draft.length} zeichen -> og-pack $packed b -> funk ${packed + 31} b',
                    style: ogStyle(10, Og.dim),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.m, required this.name});
  final Msg m;
  final String name;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final meta = m.out
        ? '${hhmm(m.at)} · ${m.bytes} b · ${receiptMark(m.receipt)} ${switch (m.receipt) {
            Receipt.waiting => 'wartet',
            Receipt.inMesh => 'im netz',
            Receipt.delivered => 'zugestellt',
            Receipt.read => 'gelesen',
          }}'
        : '${hhmm(m.at)} · ${m.hops} hops';
    final metaColor = m.out && m.receipt == Receipt.read ? a : Og.dim;
    final Widget body = m.sticker != null
        ? _StickerView(stickers[m.sticker! % stickers.length], color: m.out ? a : Og.text)
        : Text(m.text, style: ogStyle(13, m.out ? Og.bright : Og.text, height: 1.35));
    return Align(
      alignment: m.out ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .82),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.fromLTRB(10, 7, 10, 6),
          decoration: BoxDecoration(
            color: m.out ? a.o(.07) : Colors.transparent,
            border: Border.all(color: m.out ? a.o(.35) : Og.line),
          ),
          child: Column(
            crossAxisAlignment: m.out ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (!m.out) Text(name, style: ogStyle(10, a)),
              body,
              const SizedBox(height: 3),
              Text(meta,
                  style: ogStyle(10, metaColor).copyWith(
                    shadows: m.out && m.receipt == Receipt.read ? [Shadow(color: a, blurRadius: 6)] : null,
                  )),
            ],
          ),
        ),
      ),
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
        label: 'Sticker ${s.name}',
        child: Frames(
          builder: (context, f) => Text(
            s.frames[(f ~/ 4) % s.frames.length],
            softWrap: false,
            style: ogStyle(size, color, height: 1.1),
          ),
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
      decoration: BoxDecoration(border: Border(top: BorderSide(color: a.o(.2)))),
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
                Text(stickers[i].name, style: ogStyle(8, Og.dim)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
