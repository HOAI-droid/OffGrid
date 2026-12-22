// Kontakt-Link (Kontakt aufnehmen, ohne sich zu treffen), Sicherung und Umzug,
// Suche in den Chats, Einstellungen je Chat.
import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../ascii/qr.dart';
import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../backend/session.dart';
import '../l10n/strings.dart';
import '../src/rust/api/transfer.dart' show BackupError, backupPasswordOk;
import 'attach_ui.dart' show ogDialog;
import 'pages.dart' show SubScreen;
import 'shell.dart';

// ------------------------------------------------------------ kontakt-link

/// Link oder Text mit einer Kontakt-Karte: nachfragen und aufnehmen. Liefert
/// einen Hinweis, wenn es nicht geht, sonst null (dann ist der Chat offen oder
/// es wurde abgebrochen).
Future<String?> addByLink(BuildContext context, Session session, String text) async {
  final s = session.store, b = s.backend;
  final c = b.readCard(text);
  if (c == null) return tr.linkBad;
  if (c.key == b.contacts.first.key) return tr.linkOwn;
  final known = b.contacts.indexWhere((x) => x.key.isNotEmpty && x.key == c.key);
  if (known > 0 && !b.contacts[known].blocked && !b.contacts[known].fromSos) return tr.linkKnown(b.contacts[known].handle);
  final ok = await ogDialog<bool>(
    context,
    tr.addTitle(c.handle).replaceFirst('> ', ''),
    (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(tr.linkAddBody(c.fingerprint), style: ogStyle(13, Og.text)),
        if (b.netState != null && !s.netOn) ...[const SizedBox(height: 10), Text(tr.linkNetOff, style: ogStyle(13, Og.amber))],
      ],
    ),
    actions: (context) => [
      OgButton(tr.cancel, bare: true, color: Og.mid, onTap: () => Navigator.pop(context, false)),
      OgButton(tr.linkAddBtn, bare: true, color: OgScope.of(context).accent, onTap: () => Navigator.pop(context, true)),
    ],
  );
  if (ok != true) return null;
  final i = s.linkContact(c);
  if (i <= 0) return tr.linkBad;
  s.openChat(i);
  if (context.mounted) Shell.open(context, null);
  return null;
}

class LinkPage extends StatefulWidget {
  const LinkPage({super.key, required this.session});
  final Session session;

  @override
  State<LinkPage> createState() => _LinkPageState();
}

class _LinkPageState extends State<LinkPage> {
  final _in = TextEditingController();
  late String _link = _make(false);
  String? _done, _error;
  bool _busy = false;

  Backend get _b => widget.session.store.backend;
  String _make(bool renew) => '${Session.linkPage}${_b.myCard(renew: renew)}';

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  Future<void> _add(String text) async {
    if (text.trim().isEmpty) return;
    setState(() => _error = null);
    final e = await addByLink(context, widget.session, text);
    if (mounted) setState(() => _error = e);
  }

  Future<void> _photo(bool camera) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    String? text;
    var got = false;
    try {
      final p = await widget.session.device.pickPhoto(camera: camera, size: 1280);
      got = p != null;
      if (p != null) text = await _b.readQr(p.pixels, p.width, p.height);
    } catch (e) {
      debugPrint('qr: ${e.runtimeType}');
      got = true;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = got && text == null ? tr.linkNoQr : null;
    });
    if (text != null) await _add(text);
  }

  Future<void> _share() async {
    try {
      await widget.session.device.shareText(tr.linkShareText(_link));
    } catch (_) {
      // kein Teilen-Menue (Browser): dann kopieren
      await _copy();
    }
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _link));
    if (mounted) setState(() => _done = tr.copied);
  }

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    return SubScreen(
      title: tr.pageLink,
      children: [
        Text(tr.linkLead, style: ogStyle(13, Og.text)),
        HatchPanel(
          title: tr.linkMine,
          upper: false,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: QrBlock(_link, size: 210)),
              const SizedBox(height: 5),
              Text('[ ${_b.contacts.first.handle} ]', textAlign: TextAlign.center, style: ogStyle(13, Og.mid)),
              const SizedBox(height: 8),
              OgButton(tr.linkShare, color: a, onTap: _share),
              OgButton(tr.linkCopy, onTap: _copy),
              if (_done != null) Text(_done!, textAlign: TextAlign.center, style: ogStyle(13, a)),
              const SizedBox(height: 4),
              Text(tr.linkMineInfo, style: ogMeta(Og.mid)),
            ],
          ),
        ),
        HatchPanel(
          title: tr.linkAdd,
          upper: false,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OgInput(controller: _in, hint: tr.linkPasteHint, onSubmitted: _add),
              OgButton(tr.linkAddBtn, onTap: () => _add(_in.text)),
              if (!kIsWeb) OgButton(tr.linkScan, onTap: _busy ? null : () => _photo(true)),
              OgButton(tr.linkPic, onTap: _busy ? null : () => _photo(false)),
              if (_error != null) Text(_error!, style: ogStyle(13, Og.amber)),
            ],
          ),
        ),
        const SizedBox(height: 20),
        OgHoldButton(
          tr.linkRenew,
          color: Og.amber,
          onHold: () => setState(() {
            _link = _make(true);
            _done = tr.linkRenewed;
          }),
        ),
        Text(tr.linkRenewInfo, style: ogMeta(Og.mid)),
      ],
    );
  }
}

// --------------------------------------------------------------- sicherung

class BackupPage extends StatefulWidget {
  const BackupPage({super.key, required this.session});
  final Session session;

  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  final _p1 = TextEditingController(), _p2 = TextEditingController();
  bool _busy = false;
  String? _done, _error;

  @override
  void dispose() {
    _p1.dispose();
    _p2.dispose();
    super.dispose();
  }

  static String _name(DateTime t) =>
      'offgrid-backup-${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}.ogb';

  Future<void> _make({required bool share}) async {
    final bad = !backupPasswordOk(password: _p1.text)
        ? tr.passShort
        : _p1.text.trim() != _p2.text.trim()
        ? tr.passDiffers
        : null;
    setState(() {
      _error = bad;
      _done = null;
      _busy = bad == null;
    });
    if (bad != null) return;
    String? done, error;
    try {
      final f = await widget.session.makeBackup(_p1.text);
      final name = _name(DateTime.now()), d = widget.session.device;
      if (share) {
        await d.shareFile(name, f);
      } else if (await d.saveFile(name, f)) {
        done = tr.backupSaved;
        _p1.clear();
        _p2.clear();
      }
    } catch (e) {
      debugPrint('sicherung: ${e.runtimeType}');
      error = tr.backupFailed;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _done = done;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    return SubScreen(
      title: tr.pageBackup,
      children: [
        Text(tr.backupLead, style: ogStyle(13, Og.text)),
        HatchPanel(
          title: tr.backupMake,
          upper: false,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OgInput(controller: _p1, hint: tr.passHint, obscure: true),
              OgInput(controller: _p2, hint: tr.passAgain, obscure: true),
              Text(tr.passInfo, style: ogMeta(Og.amber)),
              const SizedBox(height: 4),
              OgButton(_busy ? tr.backupWorking : tr.backupSave, color: a, onTap: _busy ? null : () => _make(share: false)),
              if (!kIsWeb) OgButton(tr.backupShare, onTap: _busy ? null : () => _make(share: true)),
              if (_done != null) Text(_done!, style: ogStyle(13, a)),
              if (_error != null) Text(_error!, style: ogStyle(13, Og.red)),
              const SizedBox(height: 4),
              Text(tr.backupNotIn, style: ogMeta(Og.mid)),
            ],
          ),
        ),
        HatchPanel(
          title: tr.restoreTitle,
          upper: false,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: RestorePanel(session: widget.session),
        ),
      ],
    );
  }
}

/// Sicherung waehlen, Passwort, Rueckfrage, einspielen.
class RestorePanel extends StatefulWidget {
  const RestorePanel({super.key, required this.session, this.setup = false});
  final Session session;

  /// In der Einrichtung: hier ist noch nichts, was ersetzt wuerde.
  final bool setup;

  @override
  State<RestorePanel> createState() => _RestorePanelState();
}

class _RestorePanelState extends State<RestorePanel> {
  final _pass = TextEditingController();
  Uint8List? _file;
  Backup? _backup;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _pass.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    Uint8List? f;
    String? error;
    try {
      f = await widget.session.device.pickFile();
    } catch (e) {
      debugPrint('datei: ${e.runtimeType}');
      error = tr.backupFailed;
    }
    if (!mounted || (f == null && error == null)) return;
    setState(() {
      _file = f;
      _backup = null;
      _error = error;
    });
  }

  Future<void> _open() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    Backup? b;
    String? error;
    try {
      b = await Session.readBackup(_pass.text, _file!);
    } on BackupError catch (e) {
      error = tr.restoreErrors[e.index];
    } catch (e) {
      debugPrint('sicherung: ${e.runtimeType}');
      error = tr.backupFailed;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _backup = b;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final b = _backup;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(tr.restoreInfo, style: ogMeta(Og.mid)),
        OgButton(tr.restorePick, onTap: _busy ? null : _pick),
        if (_file != null && b == null) ...[
          OgInput(controller: _pass, hint: tr.restorePass, obscure: true, autofocus: true, onSubmitted: (_) => _open()),
          OgButton(_busy ? tr.backupWorking : tr.restoreOpen, color: OgScope.of(context).accent, onTap: _busy ? null : _open),
        ],
        if (b != null) ...[
          Text(tr.restoreFound(b.name, _date(b.made), b.contacts, b.chats), style: ogStyle(13, Og.text)),
          const SizedBox(height: 6),
          if (!widget.setup) Text(tr.restoreWarn, style: ogStyle(13, Og.red)),
          Text(tr.restoreOnce, style: ogStyle(13, Og.amber)),
          OgHoldButton(tr.restoreBtn, onHold: () => unawaited(widget.session.restore(b))),
        ],
        if (_error != null) Text(_error!, style: ogStyle(13, Og.red)),
      ],
    );
  }

  static String _date(DateTime t) => '${t.day}.${t.month}.${t.year}';
}

// ------------------------------------------------------------------ suchen

class FindPage extends StatefulWidget {
  const FindPage({super.key, required this.store});
  final ChatStore store;

  @override
  State<FindPage> createState() => _FindPageState();
}

class _FindPageState extends State<FindPage> {
  final _q = TextEditingController();

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final s = widget.store, b = s.backend;
    final r = s.search(_q.text);
    String who(int p) => ChatStore.isGroup(p) ? s.groupName(p) : b.contacts[p].handle;
    Widget row(String head, String meta, String? text, VoidCallback onTap) => Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Og.line)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(head, maxLines: 1, overflow: TextOverflow.ellipsis, style: ogStyle(13, text == null ? a : Og.text)),
                  ),
                  Text(meta, style: ogMeta(Og.mid)),
                ],
              ),
              if (text != null) Text(text, maxLines: 2, overflow: TextOverflow.ellipsis, style: ogMeta(Og.mid)),
            ],
          ),
        ),
      ),
    );
    return SubScreen(
      title: tr.searchChats,
      children: [
        OgInput(controller: _q, hint: tr.searchHint, autofocus: true, onChanged: (_) => setState(() {})),
        const SizedBox(height: 6),
        if (_q.text.trim().isNotEmpty && r.chats.isEmpty && r.msgs.isEmpty) Text(tr.findNone, style: ogStyle(13, Og.mid)),
        for (final p in r.chats)
          row(who(p), '', null, () {
            Shell.open(context, null);
            s.openChat(p);
          }),
        for (final (p, m) in r.msgs)
          row(
            m.out ? '${tr.you} > ${who(p)}' : (ChatStore.isGroup(p) ? '${s.memberName(p, m.from)} > ${who(p)}' : who(p)),
            ' · ${_when(s.clock(), m.at)}',
            _around(m.summary, _q.text),
            () {
              Shell.open(context, null);
              s.openAt(p, m);
            },
          ),
      ],
    );
  }

  /// Heute nur die Uhrzeit, sonst mit Tag.
  static String _when(DateTime now, DateTime t) =>
      now.difference(t) < const Duration(hours: 24) && now.day == t.day ? hhmm(t) : '${t.day}.${t.month}. ${hhmm(t)}';

  /// Bei langen Texten der Teil um den Treffer.
  static String _around(String text, String query) {
    final w = query.trim().toLowerCase().split(RegExp(r'\s+')).first;
    final i = text.toLowerCase().indexOf(w);
    if (i < 40) return text;
    final from = text.lastIndexOf(' ', i - 20);
    return '... ${text.substring(from < 0 ? i - 20 : from + 1)}';
  }
}

// ----------------------------------------------------- einstellungen je chat

/// Stumm und "Nachrichten loeschen sich" fuer einen Kontakt oder eine Gruppe.
class ChatSettings extends StatelessWidget {
  const ChatSettings({super.key, required this.store, required this.peer, this.canWrite = true, this.onChanged});
  final ChatStore store;
  final int peer;

  /// Blockiert: die Umstellung kaeme nicht an.
  final bool canWrite;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    final muted = store.muted(peer), ttl = store.ttlOf(peer);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OgTick(
          tr.muteToggle,
          muted,
          onTap: () {
            store.setMuted(peer, !muted);
            onChanged?.call();
          },
        ),
        if (canWrite) ...[
          const SizedBox(height: 6),
          Text(tr.ttlTitle, style: ogStyle(13, Og.text)),
          for (final t in {...ttlChoices, ttl})
            OgTick(
              t == 0 ? tr.ttlNever : tr.ttlAfter(tr.ttlSpan(t)),
              ttl == t,
              arrow: true,
              onTap: () {
                store.setTtl(peer, t);
                onChanged?.call();
              },
            ),
          Text(tr.ttlInfo, style: ogMeta(Og.mid)),
        ],
      ],
    );
  }
}
