import 'dart:async';

import 'package:flutter/services.dart';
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
  final _input = FocusNode();

  /// Nachricht, auf die ich gerade antworte.
  Msg? _reply;

  /// Hierhin springen (aus der Suche oder einem Zitat) und hervorheben. Dann
  /// steht der ganze Verlauf, nicht nur der sichtbare Teil, sonst ist die
  /// Stelle nicht zu finden.
  Msg? _target;
  final _targetKey = GlobalKey();

  void _jumpTo(Msg m) {
    setState(() => _target = m);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _targetKey.currentContext;
      if (c != null) Scrollable.ensureVisible(c, alignment: .3);
    });
  }

  void _startReply(Msg m) {
    setState(() => _reply = m);
    _input.requestFocus();
  }

  Msg? _takeReply() {
    final r = _reply;
    if (r != null || _target != null) {
      setState(() => _reply = _target = null);
      // die Zielansicht ist weg: wieder nach unten
      _toBottom();
    }
    return r;
  }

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
        final mins = await askLocation(context, s, widget.peer);
        if (mins == null) return;
        final f = await _locate();
        if (f != null && mins > 0) {
          if (!s.live.start(widget.peer, mins, (lat: f.lat, lon: f.lon, acc: f.accM))) _say(tr.sendFailed);
          return;
        }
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
    if (s.sendAttach(widget.peer, x, reply: _takeReply()) == null) _say(tr.sendFailed);
  }

  @override
  void initState() {
    super.initState();
    _ctl.addListener(() => setState(() {}));
    if (widget.store.target case final t?) {
      widget.store.target = null;
      _jumpTo(t);
    }
  }

  @override
  void dispose() {
    _noteTimer?.cancel();
    _ctl.dispose();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final t = _ctl.text.trim();
    if (t.isEmpty) return;
    if (!widget.store.send(widget.peer, t, reply: _takeReply())) {
      _say(tr.sendFailed);
      return;
    }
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
      final grew = msgs.length > _lastCount;
      _lastCount = msgs.length;
      if (_target == null && grew) _toBottom();
    }
    // inzwischen geloescht oder abgelaufen
    if (_reply != null && !msgs.contains(_reply)) _reply = null;
    if (_target != null && !msgs.contains(_target)) _target = null;
    final ttl = s.ttlOf(widget.peer);
    final canWrite = !gone && !(p?.blocked ?? false);
    Widget bubble(int i) => msgs[i].timer != null
        ? _TimerLine(m: msgs[i], who: msgs[i].out ? tr.you : p?.handle ?? s.memberName(widget.peer, msgs[i].from))
        : _Bubble(
            key: identical(msgs[i], _target) ? _targetKey : null,
            m: msgs[i],
            name: p?.name ?? s.memberName(widget.peer, msgs[i].from),
            store: s,
            peer: widget.peer,
            device: widget.device,
            marked: identical(msgs[i], _target),
            onReply: canWrite ? _startReply : null,
            onQuote: _jumpTo,
          );
    const pad = EdgeInsets.fromLTRB(16, 21, 16, 8);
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
                ? (g == null
                      ? s.groupName(widget.peer)
                      : '${s.groupName(widget.peer)} · ${ttl > 0 ? tr.ttlSub(tr.ttlSpan(ttl)) : tr.members(g.members.length)}')
                : s.typing.contains(p.index)
                ? '${p.handle} · ${tr.typing}'
                : '${p.handle} · ${p.blocked
                      ? tr.blocked
                      : ttl > 0
                      ? tr.ttlSub(tr.ttlSpan(ttl))
                      : '${tr.hops(p.hops)} · ${tr.encrypted}'}',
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
        // hat meinen Kontakt-Link benutzt: behalten oder blockieren
        if (p != null && p.viaLink && !p.blocked)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            padding: const EdgeInsets.fromLTRB(10, 7, 10, 2),
            decoration: BoxDecoration(
              color: Og.tint(Og.amber),
              border: Border.all(color: Og.amber, width: 1.2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(tr.linkUsedNote, style: ogStyle(10, Og.amber)),
                Row(
                  children: [
                    Expanded(
                      child: OgButton(tr.sosContactKeep, color: Og.amber, onTap: () => s.keepContact(widget.peer)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OgButton(tr.block, color: Og.red, onTap: () => s.setBlocked(widget.peer, true)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        // ueber seinen Link aufgenommen: er weiss noch nichts von mir
        if (p != null && !p.blocked && s.backend.linkWaiting.contains(p.key))
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Text(tr.linkWaitNote, style: ogMeta(Og.amber)),
          ),
        Expanded(
          child: _target != null
              ? SingleChildScrollView(
                  controller: _scroll,
                  padding: pad,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [for (var i = 0; i < msgs.length; i++) bubble(i)],
                  ),
                )
              : ListView.builder(controller: _scroll, padding: pad, itemCount: msgs.length, itemBuilder: (context, i) => bubble(i)),
        ),
        if (!canWrite)
          const SizedBox(height: 8)
        else ...[
          if (_menu) AttachMenu(onPick: _attach),
          if (_stickers)
            _StickerPicker(
              onPick: (id) {
                s.send(widget.peer, '', sticker: id, reply: _takeReply());
                setState(() => _stickers = false);
              },
            ),
          _InputLine(
            controller: _ctl,
            focus: _input,
            above: _reply == null
                ? null
                : _Quote(
                    title: tr.replyTo(_who(s, widget.peer, p, _reply!)),
                    text: _reply!.summary,
                    onStop: () => setState(() => _reply = null),
                  ),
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

/// Absender einer Nachricht, wie er im Zitat steht.
String _who(ChatStore s, int peer, Contact? p, Msg m) => m.out ? tr.you : p?.handle ?? s.memberName(peer, m.from);

/// Zitat: Strich in der Akzentfarbe, Absender, hoechstens zwei Zeilen Text.
class _Quote extends StatelessWidget {
  const _Quote({this.title, required this.text, this.onTap, this.onStop});

  /// null: die Nachricht ist nicht mehr da.
  final String? title;
  final String text;
  final VoidCallback? onTap, onStop;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final box = Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.only(left: 8),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: title == null ? Og.frame : a, width: 2.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) Text(title!, maxLines: 1, overflow: TextOverflow.ellipsis, style: ogMeta(a)),
          Text(text, maxLines: 2, overflow: TextOverflow.ellipsis, style: ogMeta(Og.mid)),
        ],
      ),
    );
    if (onStop != null) {
      return Row(
        children: [
          Expanded(child: box),
          Semantics(
            button: true,
            label: tr.replyStop,
            child: InkWell(
              onTap: onStop,
              child: SizedBox(
                width: 48,
                height: 48,
                child: Center(child: Text('[x]', style: ogStyle(13, Og.text))),
              ),
            ),
          ),
        ],
      );
    }
    return onTap == null ? box : InkWell(onTap: onTap, child: box);
  }
}

/// "du: nachrichten loeschen sich ab jetzt nach 1 tag", mittig statt als Blase.
class _TimerLine extends StatelessWidget {
  const _TimerLine({required this.m, required this.who});
  final Msg m;
  final String who;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      children: [
        Text('$who: ${m.summary}', textAlign: TextAlign.center, style: ogMeta(Og.mid)),
        Text(
          '${hhmm(m.at)}${m.out && m.receipt != Receipt.delivered && m.receipt != Receipt.read ? ' · ${receiptMark(m.receipt)} ${tr.receipts[m.receipt.index]}' : ''}',
          style: ogMeta(m.receipt == Receipt.failed ? Og.red : Og.mid),
        ),
      ],
    ),
  );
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
    required this.focus,
    this.above,
    required this.stickers,
    required this.menu,
    required this.onStickers,
    required this.onMenu,
    required this.onSend,
    required this.onSubmit,
    required this.below,
  });
  final TextEditingController controller;
  final FocusNode focus;

  /// Zitat ueber der Eingabe.
  final Widget? above;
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
                    if (above != null) Padding(padding: const EdgeInsets.only(top: 10), child: above),
                    Row(
                      children: [
                        chip(stickers ? 'x' : ':)', tr.stickerSem, onStickers),
                        chip(menu ? 'x' : '+', tr.attachSem, onMenu),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextField(
                            controller: controller,
                            focusNode: focus,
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
  const _Bubble({
    super.key,
    required this.m,
    required this.name,
    required this.store,
    required this.peer,
    required this.device,
    this.marked = false,
    this.onReply,
    required this.onQuote,
  });

  /// Ziel der Suche oder eines Zitats: Rahmen in der Akzentfarbe.
  final bool marked;

  /// null: hier kann man nicht schreiben.
  final ValueChanged<Msg>? onReply;
  final ValueChanged<Msg> onQuote;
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
    final place = m.place;
    final Widget body = m.attach != null
        ? AttachBody(m: m, store: store, peer: peer, device: device)
        : m.sticker != null
        ? _StickerView(stickers[m.sticker! % stickers.length], color: m.out ? a : Og.text)
        : place != null
        ? PlaceCard(place, store: store)
        : Text(m.text, style: ogStyle(13, Og.text, height: 1.27));
    final card = hasCard(m.attach) || place != null;
    Widget? quote;
    if (m.wrap.reply != null) {
      final q = store.quoted(peer, m);
      quote = _Quote(
        title: q == null ? null : _who(store, peer, group ? null : store.backend.contacts[peer], q),
        text: q?.summary ?? tr.replyGone,
        onTap: q == null ? null : () => onQuote(q),
      );
    }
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
              if (card && quote != null) quote,
              if (card)
                marked
                    ? DecoratedBox(
                        position: DecorationPosition.foreground,
                        decoration: BoxDecoration(border: Border.all(color: a, width: 1.2)),
                        child: body,
                      )
                    : body
              else
                Container(
                  padding: const EdgeInsets.fromLTRB(13, 11, 13, 11),
                  decoration: BoxDecoration(
                    color: m.out ? Og.panelActive : Og.panel,
                    border: Border.all(color: marked ? a : Og.frame, width: 1.2),
                    borderRadius: BorderRadius.only(
                      topLeft: r,
                      topRight: r,
                      bottomLeft: m.out ? r : Radius.zero,
                      bottomRight: m.out ? Radius.zero : r,
                    ),
                  ),
                  child: quote == null
                      ? body
                      : Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [quote, body]),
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
    // antippen oder halten: antworten, kopieren, loeschen; bei eigenen dazu der
    // Verlauf der Zustellung (Gruppe: wer hat sie)
    void menu() {
      final actions = _MsgActions(m: m, store: store, peer: peer, onReply: onReply);
      if (!m.out) {
        ogDialog<void>(context, tr.msgMenu, (_, _) => actions, actions: _close);
      } else if (group) {
        groupReceiptDialog(context, store, peer, m, below: actions);
      } else {
        _history(context, actions);
      }
    }

    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: menu, onLongPress: menu, child: bubble);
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

  static List<Widget> _close(BuildContext context) => [OgButton(tr.close, onTap: () => Navigator.of(context).pop())];

  void _history(BuildContext context, Widget actions) {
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
          actions,
        ],
      ),
      actions: _close,
    );
  }
}

/// Was man mit einer Nachricht tun kann.
class _MsgActions extends StatefulWidget {
  const _MsgActions({required this.m, required this.store, required this.peer, this.onReply});
  final Msg m;
  final ChatStore store;
  final int peer;
  final ValueChanged<Msg>? onReply;

  @override
  State<_MsgActions> createState() => _MsgActionsState();
}

class _MsgActionsState extends State<_MsgActions> {
  bool _delete = false;

  /// Text zum Kopieren; null bei Fotos, Sprache und Stickern.
  String? get _text {
    final m = widget.m, a = m.attach;
    if (a == null) return m.text.isEmpty ? null : m.text;
    return switch (a.kind) {
      AttachKind.phrases || AttachKind.poll => [a.summary, ...a.options].join('\n'),
      AttachKind.position || AttachKind.meet => '${a.lat.toStringAsFixed(5)}, ${a.lon.toStringAsFixed(5)} ${a.text}'.trim(),
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.m, t = _text;
    final ttl = m.wrap.ttl;
    final sending = m.out && !ChatStore.isGroup(widget.peer) && (m.receipt == Receipt.waiting || m.receipt == Receipt.inMesh);
    void close() => Navigator.of(context).pop();
    return SizedBox(
      width: 326,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (ttl != null) Text(tr.ttlSub(tr.ttlSpan(ttl)), style: ogMeta(Og.mid)),
          const SizedBox(height: 6),
          if (widget.onReply != null)
            OgLink(
              tr.reply,
              onTap: () {
                close();
                widget.onReply!(m);
              },
            ),
          if (t != null)
            OgLink(
              tr.copyText,
              onTap: () {
                Clipboard.setData(ClipboardData(text: t));
                close();
              },
            ),
          if (!_delete)
            OgLink(tr.delete, color: Og.red, onTap: () => setState(() => _delete = true))
          else ...[
            Text(sending ? tr.deleteStops : tr.deleteInfo, style: ogMeta(Og.mid)),
            OgButton(
              tr.delete,
              color: Og.red,
              onTap: () {
                close();
                widget.store.deleteMsg(widget.peer, m);
              },
            ),
          ],
        ],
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
