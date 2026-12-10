import 'package:material_ui/material_ui.dart';

import '../art/logos.dart';
import '../ascii/theme.dart';
import '../backend/backend.dart';
import '../ascii/widgets.dart';
import 'shell.dart';
import '../l10n/strings.dart';
import 'lage.dart';

/// Zeichen fuer den Quittungsstand.
String receiptMark(Receipt r) => switch (r) {
      Receipt.waiting => '~',
      Receipt.inMesh => '>',
      Receipt.delivered => '>>',
      Receipt.read => '>>>',
      Receipt.failed => 'x',
    };

class ChatsScreen extends StatelessWidget {
  const ChatsScreen({super.key, required this.store, this.onFindPeople, this.onNotfall});
  final ChatStore store;
  final VoidCallback? onFindPeople;

  /// Notfall-Seite oeffnen (aus der Lage).
  final ValueChanged<int>? onNotfall;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final peers = store.backend.contacts.skip(1).toList();
    return Column(
      children: [
        OgHeader('> ${tr.tabs[0].substring(2)}', right: Text(tr.contacts(peers.length), style: ogStyle(11, Og.dim))),
        // nur wenn etwas los ist; im Alltag bleibt die Chatliste wie sie ist
        if (store.crisis) LagePanel(store: store, onNotfall: onNotfall ?? (_) {}),
        if (peers.isEmpty)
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
                      textAlign: TextAlign.center, style: ogStyle(11, Og.dim, height: 1.4)),
                  const SizedBox(height: 16),
                  if (onFindPeople != null) OgButton(tr.whoNearby, onTap: onFindPeople),
                ],
              ),
            ),
          )
        else
        Expanded(
          child: ListView.separated(
            itemCount: peers.length,
            separatorBuilder: (_, _) => Divider(height: 1, color: a.o(.12)),
            itemBuilder: (context, i) {
              final p = peers[i];
              final last = store.last(p.index);
              final un = store.unread(p.index);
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
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Row(
                      children: [
                        LogoView(style: p.logoStyle, variant: p.logoVariant, cols: 13, rows: 8, fontSize: 4.6),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Text(p.handle, style: ogStyle(13, Og.bright, bold: true)),
                                const SizedBox(width: 8),
                                Text(tr.hops(p.hops), style: ogStyle(10, Og.dim)),
                              ]),
                              const SizedBox(height: 3),
                              Text(preview,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: ogStyle(11, typing ? a : Og.mid)),
                            ],
                          ),
                        ),
                        if (un > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            color: a,
                            child: Text('$un', style: ogStyle(11, Og.bg, bold: true)),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(tr.receiptLegend, style: ogStyle(10, Og.faint)),
        ),
      ],
    );
  }
}
