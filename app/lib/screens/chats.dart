import 'package:material_ui/material_ui.dart';

import '../art/logos.dart';
import '../ascii/theme.dart';
import '../backend/backend.dart';
import '../ascii/widgets.dart';
import 'shell.dart';

/// Zeichen fuer den Quittungsstand.
String receiptMark(Receipt r) => switch (r) {
      Receipt.waiting => '~',
      Receipt.inMesh => '>',
      Receipt.delivered => '>>',
      Receipt.read => '>>>',
    };

class ChatsScreen extends StatelessWidget {
  const ChatsScreen({super.key, required this.store, this.onFindPeople});
  final ChatStore store;
  final VoidCallback? onFindPeople;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final peers = store.backend.contacts.skip(1).toList();
    return Column(
      children: [
        OgHeader('> chats', right: Text('${peers.length} kontakte', style: ogStyle(11, Og.dim))),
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
                  Text('noch keine kontakte.', style: ogStyle(13, Og.bright)),
                  const SizedBox(height: 6),
                  Text('trefft euch, oeffnet beide offgrid und\nfuegt euch unter 3 mesh hinzu.',
                      textAlign: TextAlign.center, style: ogStyle(11, Og.dim, height: 1.4)),
                  const SizedBox(height: 16),
                  if (onFindPeople != null) OgButton('[ wer ist in der naehe? ]', onTap: onFindPeople),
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
                  ? 'schreibt ...'
                  : last == null
                      ? 'noch keine nachricht'
                      : '${last.out ? '${receiptMark(last.receipt)} ' : ''}${last.sticker != null ? '[sticker]' : last.text}';
              return Semantics(
                button: true,
                label: 'Chat mit ${p.name}${un > 0 ? ', $un ungelesen' : ''}',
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
                                Text('${p.hops} hop${p.hops == 1 ? '' : 's'}', style: ogStyle(10, Og.dim)),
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
          child: Text('~ wartet  > im netz  >> zugestellt  >>> gelesen', style: ogStyle(10, Og.faint)),
        ),
      ],
    );
  }
}
