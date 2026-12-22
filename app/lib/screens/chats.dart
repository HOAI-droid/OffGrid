import 'package:material_ui/material_ui.dart';

import '../art/logos.dart';
import '../ascii/theme.dart';
import '../backend/backend.dart';
import '../ascii/widgets.dart';
import 'shell.dart';
import '../l10n/strings.dart';
import 'lage.dart';
import 'group.dart';

/// Zeichen fuer den Quittungsstand.
String receiptMark(Receipt r) => switch (r) {
      Receipt.waiting => '~',
      Receipt.inMesh => '>',
      Receipt.delivered => '>>',
      Receipt.read => '>>>',
      Receipt.failed => 'x',
    };

class ChatsScreen extends StatelessWidget {
  const ChatsScreen({super.key, required this.store, this.onFindPeople, this.onNotfall, this.onLink, this.onFind});
  final ChatStore store;
  final VoidCallback? onFindPeople;

  /// Kontakt-Link; Suche in den Chats.
  final VoidCallback? onLink, onFind;

  /// Notfall-Seite oeffnen (aus der Lage).
  final ValueChanged<int>? onNotfall;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final peers = store.backend.contacts.skip(1).toList();
    // Gruppen zuerst, dann Kontakte (wie bisher)
    final waiting = store.backend.linkWaiting;
    final chats = [...store.groupChats, for (final p in peers) p.index];
    return Column(
      children: [
        OgHeader(
          tr.tabs[0].substring(2),
          sub: Text(tr.contacts(peers.length)),
          action: peers.isEmpty
              ? null
              : Row(mainAxisSize: MainAxisSize.min, children: [
                  if (onFind != null) _HeadBtn('[${tr.findTag}]', tr.searchChats, onFind!),
                  _HeadBtn('[+${tr.groupTag}]', tr.newGroup, () async {
                    final p = await createGroupDialog(context, store);
                    if (p != null) store.openChat(p);
                  }),
                ]),
        ),
        // nur wenn etwas los ist; im Alltag bleibt die Chatliste wie sie ist
        if (store.crisis) LagePanel(store: store, onNotfall: onNotfall ?? (_) {}),
        if (chats.isEmpty)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '   .   \n  /|\\  \n / | \\ \n   |   ',
                    style: ogStyle(16, a, height: 1.1),
                  ),
                  const SizedBox(height: 16),
                  Text(tr.noContacts, style: ogStyle(13, Og.bright)),
                  const SizedBox(height: 6),
                  Text(tr.noContactsHint,
                      textAlign: TextAlign.center, style: ogStyle(13, Og.mid)),
                  const SizedBox(height: 16),
                  if (onFindPeople != null) OgButton(tr.whoNearby, onTap: onFindPeople),
                  if (onLink != null) OgButton('[ ${tr.pageLink} ]', onTap: onLink),
                ],
              ),
            ),
          )
        else
        Expanded(
          child: ListView.separated(
            itemCount: chats.length + (onLink == null ? 0 : 1),
            padding: const EdgeInsets.only(top: 8),
            separatorBuilder: (_, _) => const Divider(height: 1, color: Og.line),
            itemBuilder: (context, i) {
              if (i == chats.length) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(OgSp.lg, 6, OgSp.lg, 6),
                  child: OgLink(tr.linkAdd, onTap: onLink!),
                );
              }
              if (ChatStore.isGroup(chats[i])) return _GroupRow(store: store, peer: chats[i]);
              final p = store.backend.contacts[chats[i]];
              final last = store.last(p.index);
              final un = store.unread(p.index);
              final waits = !p.blocked && waiting.contains(p.key);
              final typing = store.typing.contains(p.index);
              final preview = typing
                  ? tr.typing
                  : last == null
                      ? tr.noMessage
                      : '${last.out ? '${receiptMark(last.receipt)} ' : ''}${last.summary}';
              return Semantics(
                button: true,
                label: tr.chatWith(p.name, un),
                child: InkWell(
                  onTap: () => store.openChat(p.index),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: OgSp.lg, vertical: 10),
                    child: Row(
                      children: [
                        LogoView(style: p.logoStyle, variant: p.logoVariant, cols: 13, rows: 8, fontSize: 4.6),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Flexible(child: Text(p.handle, maxLines: 1, overflow: TextOverflow.ellipsis, style: ogStyle(13, Og.text))),
                                Text(' · ${p.blocked ? tr.blocked : waits ? tr.linkWaits : tr.hops(p.hops)}',
                                    style: ogMeta(p.blocked ? Og.red : waits ? Og.amber : Og.mid)),
                                if (store.muted(p.index)) Text(' · ${tr.muted}', style: ogMeta(Og.mid)),
                              ]),
                              const SizedBox(height: 3),
                              Text(preview,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: ogMeta(typing ? a : Og.mid)),
                            ],
                          ),
                        ),
                        if (un > 0)
                          Text('[$un]', style: ogStyle(13, a, bold: true)),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Text(tr.receiptLegend, style: ogMeta(Og.mid)),
        ),
      ],
    );
  }
}

/// `[+gruppe]` rechts in der Kopfzeile.
class _HeadBtn extends StatelessWidget {
  const _HeadBtn(this.text, this.label, this.onTap);
  final String text, label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            alignment: Alignment.center,
            padding: const EdgeInsets.only(right: 8),
            child: Text(text, style: ogMeta(OgScope.of(context).accent)),
          ),
        ),
      );
}

/// Gruppe in der Chatliste: Name, Mitglieder, letzte Nachricht mit Absender.
class _GroupRow extends StatelessWidget {
  const _GroupRow({required this.store, required this.peer});
  final ChatStore store;
  final int peer;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final g = store.groupOf(peer);
    final name = store.groupName(peer);
    final last = store.last(peer);
    final un = store.unread(peer);
    final preview = last == null
        ? tr.noMessage
        : last.out
            ? '${receiptMark(last.receipt)} ${last.summary}'
            : '${store.memberName(peer, last.from)}: ${last.summary}';
    return Semantics(
      button: true,
      label: tr.chatWith(name, un),
      child: InkWell(
        onTap: () => store.openChat(peer),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: OgSp.lg, vertical: 10),
          child: Row(
            children: [
              // Gruppenbild: bis zu vier Mitglieder-Logos uebereinander
              SizedBox(
                width: 52,
                height: 34,
                child: Stack(children: [
                  for (final (i, m) in (g?.members ?? const <GroupMember>[]).take(4).indexed)
                    Positioned(
                      left: i * 9.0,
                      top: (i % 2) * 6.0,
                      child: LogoView(style: m.logoStyle, variant: m.logoVariant, cols: 9, rows: 6, fontSize: 3.6),
                    ),
                ]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Flexible(
                          child: Text(name,
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: ogStyle(13, Og.text))),
                      const SizedBox(width: 8),
                      Text('${g == null ? '[${tr.groupTag}]' : '[${tr.groupTag}] ${tr.members(g.members.length)}'}${store.muted(peer) ? ' · ${tr.muted}' : ''}',
                          style: ogMeta(Og.mid)),
                    ]),
                    const SizedBox(height: 3),
                    Text(preview, maxLines: 1, overflow: TextOverflow.ellipsis, style: ogMeta(Og.mid)),
                  ],
                ),
              ),
              if (un > 0)
                Text('[$un]', style: ogStyle(13, a, bold: true)),
            ],
          ),
        ),
      ),
    );
  }
}
