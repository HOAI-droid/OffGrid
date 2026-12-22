// Gruppen (Punkt 10): gruenden, Mitglieder und Admins, einladen (Kontakte
// oder jemand in der Naehe mit Code-Vergleich), austreten, Zustellstand.
import 'package:material_ui/material_ui.dart';

import '../art/logos.dart';
import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../l10n/strings.dart';
import 'attach_ui.dart';
import 'transfer.dart' show ChatSettings;

/// Neue Gruppe: Name und wen einladen. Liefert den Gruppen-Chat oder null.
Future<int?> createGroupDialog(BuildContext context, ChatStore store) {
  final a = OgScope.of(context).accent;
  final name = TextEditingController();
  final pick = <int>{};
  final peers = [for (final c in store.backend.contacts.skip(1)) if (!c.blocked && !c.fromSos) c];
  return ogDialog<int>(
    context,
    tr.newGroup,
    (context, set) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: name,
          autofocus: true,
          maxLength: 40,
          cursorColor: a,
          style: ogStyle(13, Og.bright),
          onChanged: (_) => set(() {}),
          decoration: InputDecoration(
            isDense: true,
            hintText: tr.groupName,
            hintStyle: ogStyle(13, Og.faint),
            prefixText: '> ',
            prefixStyle: ogStyle(13, a),
            border: InputBorder.none,
            counterText: '',
          ),
        ),
        const SizedBox(height: 8),
        if (peers.isNotEmpty) Text(tr.groupInviteWho, style: ogStyle(11, Og.dim)),
        for (final c in peers)
          Semantics(
            button: true,
            selected: pick.contains(c.index),
            label: c.handle,
            child: InkWell(
              onTap: () => set(() {
                if (!pick.remove(c.index) && pick.length < GroupInfo.maxMembers - 1) pick.add(c.index);
              }),
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                alignment: Alignment.centerLeft,
                child: Text('[${pick.contains(c.index) ? 'x' : ' '}] ${c.handle}',
                    style: ogStyle(13, pick.contains(c.index) ? a : Og.text)),
              ),
            ),
          ),
      ],
    ),
    actions: (context) => [
      OgButton(tr.cancel, color: Og.mid, onTap: () => Navigator.pop(context)),
      OgButton(tr.groupCreate, filled: true, onTap: () {
        final p = store.createGroup(name.text, pick);
        Navigator.pop(context, p);
      }),
    ],
  );
}

/// Mitglieder, Admins, einladen, austreten.
Future<void> groupInfoDialog(BuildContext context, ChatStore store, int peer) {
  final a = OgScope.of(context).accent;
  return ogDialog<void>(
    context,
    store.groupName(peer),
    (context, set) {
      final g = store.groupOf(peer);
      if (g == null) return Text(tr.groupRemovedNote, style: ogStyle(12, Og.amber));
      final me = store.backend.contacts.first.key;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${tr.members(g.members.length)} · ${tr.encrypted}', style: ogStyle(11, Og.dim)),
          const SizedBox(height: 6),
          for (final m in g.members)
            InkWell(
              onTap: g.admin && m.key != me ? () => _memberMenu(context, store, peer, m).then((_) => set(() {})) : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  LogoView(style: m.logoStyle, variant: m.logoVariant, cols: 13, rows: 8, fontSize: 4),
                  const SizedBox(width: 10),
                  Expanded(child: Text(store.memberName(peer, m.key), style: ogStyle(13, Og.bright))),
                  if (m.admin) Text('[${tr.groupAdmin}]', style: ogStyle(10, a)),
                ]),
              ),
            ),
          const SizedBox(height: 8),
          Text(tr.groupCatchUp, style: ogStyle(10, Og.mid, height: 1.35)),
          const SizedBox(height: 10),
          ChatSettings(store: store, peer: peer, onChanged: () => set(() {})),
          const SizedBox(height: 10),
          OgButton(tr.groupInviteBtn, onTap: g.full ? null : () => _inviteDialog(context, store, peer).then((_) => set(() {}))),
          if (g.full) Text(tr.groupFull, style: ogStyle(10, Og.amber)),
          const SizedBox(height: 6),
          OgButton(tr.groupLeave, color: Og.red, onTap: () async {
            if (await _ask(context, tr.groupLeave, tr.groupLeaveAsk(g.name)) != true) return;
            store.leaveGroup(peer);
            if (context.mounted) Navigator.of(context).pop();
          }),
        ],
      );
    },
    actions: (context) => [OgButton(tr.close, onTap: () => Navigator.of(context).pop())],
  );
}

Future<bool?> _ask(BuildContext context, String title, String body) => ogDialog<bool>(
      context,
      title,
      (context, _) => Text(body, style: ogStyle(12, Og.text, height: 1.4)),
      actions: (context) => [
        OgButton(tr.cancel, color: Og.mid, onTap: () => Navigator.pop(context, false)),
        OgButton(title, filled: true, onTap: () => Navigator.pop(context, true)),
      ],
    );

/// Admin: Mitglied zum Admin machen oder entfernen.
Future<void> _memberMenu(BuildContext context, ChatStore store, int peer, GroupMember m) async {
  final who = store.memberName(peer, m.key);
  final act = await ogDialog<int>(
    context,
    who,
    (context, _) => Column(mainAxisSize: MainAxisSize.min, children: [
      if (!m.admin) OgButton(tr.makeAdmin, onTap: () => Navigator.pop(context, 1)),
      const SizedBox(height: 6),
      OgButton(tr.removeMember, color: Og.red, onTap: () => Navigator.pop(context, 2)),
    ]),
    actions: (context) => [OgButton(tr.cancel, color: Og.mid, onTap: () => Navigator.pop(context))],
  );
  if (!context.mounted) return;
  if (act == 1) store.makeAdmin(peer, m.key);
  if (act == 2 && await _ask(context, tr.removeMember, tr.removeAsk(who)) == true) store.removeMember(peer, m.key);
}

/// Einladen: Kontakte, die noch nicht dabei sind, und Leute in der Naehe
/// (erst als Kontakt aufnehmen, nach Code-Vergleich wie unter "mesh").
Future<void> _inviteDialog(BuildContext context, ChatStore store, int peer) {
  final a = OgScope.of(context).accent;
  return ogDialog<void>(
    context,
    tr.groupInviteBtn,
    (context, set) {
      final g = store.groupOf(peer);
      if (g == null) return const SizedBox();
      final b = store.backend;
      final peers = [for (final c in b.contacts.skip(1)) if (!c.blocked && !c.fromSos && g.member(c.key) == null) c];
      final near = [for (final n in b.nearby) if (!n.module && b.contacts.every((c) => c.key != n.key)) n];
      Widget row(String label, String sub, VoidCallback onTap) => InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              alignment: Alignment.centerLeft,
              child: Row(children: [
                Expanded(child: Text(label, style: ogStyle(13, Og.text))),
                Text(sub, style: ogStyle(11, a)),
              ]),
            ),
          );
      void invite(int i) {
        final ok = store.inviteToGroup(peer, i);
        Navigator.of(context).pop();
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
            backgroundColor: Og.bg,
            content: Text(ok ? tr.groupInvited(b.contacts[i].handle) : tr.sendFailed, style: ogStyle(12, a))));
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (peers.isEmpty) Text(tr.groupNoContacts, style: ogStyle(11, Og.dim)),
          for (final c in peers) row(c.handle, '+', () => invite(c.index)),
          const SizedBox(height: 8),
          Text(tr.groupNearbyHint, style: ogStyle(10, Og.mid, height: 1.35)),
          for (final n in near)
            row(n.handle, n.fingerprint.substring(0, 9), () async {
              final ok = await ogDialog<bool>(
                context,
                tr.addTitle(n.handle),
                (context, _) => Text(tr.addBody(n.fingerprint, n.name, b.contacts.first.fingerprint),
                    style: ogStyle(12, Og.text, height: 1.4)),
                actions: (context) => [
                  OgButton(tr.cancel, onTap: () => Navigator.pop(context, false), color: Og.mid,),
                  OgButton(tr.matches, onTap: () => Navigator.pop(context, true), filled: true,),
                ],
              );
              if (ok != true || !context.mounted) return;
              store.addContact(n.key);
              final i = b.contacts.indexWhere((c) => c.key == n.key);
              if (i > 0) invite(i);
            }),
        ],
      );
    },
    actions: (context) => [OgButton(tr.close, onTap: () => Navigator.of(context).pop())],
  );
}

/// Wer hat meine Gruppen-Nachricht: angekommen / gelesen / noch nicht.
Future<void> groupReceiptDialog(BuildContext context, ChatStore store, int peer, Msg m, {Widget? below}) {
  final a = OgScope.of(context).accent;
  final r = store.groupReceipts(peer, m);
  final d = r.where((x) => x.delivered).length, rd = r.where((x) => x.read).length;
  return ogDialog<void>(
    context,
    tr.receiptTitle,
    (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('${hhmm(m.at)}  ${tr.receiptSentAt}', style: ogStyle(13, Og.text)),
        Text('${tr.groupDelivered(d, r.length)} · ${tr.groupRead(rd, r.length)}', style: ogStyle(11, Og.dim)),
        const SizedBox(height: 8),
        for (final x in r)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(children: [
              Expanded(child: Text(store.memberName(peer, x.key), style: ogStyle(13, Og.text))),
              Text(
                  x.read
                      ? '>>> ${tr.receipts[Receipt.read.index]}'
                      : x.delivered
                          ? '>> ${tr.receipts[Receipt.delivered.index]}'
                          : '~ ${tr.receiptNotYet}',
                  style: ogStyle(11, x.read ? a : x.delivered ? Og.text : Og.faint)),
            ]),
          ),
        ?below,
      ],
    ),
    actions: (context) => [OgButton(tr.close, onTap: () => Navigator.of(context).pop())],
  );
}
