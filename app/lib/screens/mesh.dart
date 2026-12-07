import 'package:material_ui/material_ui.dart';

import '../art/logos.dart';
import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../backend/session.dart';
import 'shell.dart';

/// Mesh: Modus (Demo / Funk), Geraete in der Naehe, Kontakte hinzufuegen, Funk-Protokoll.
class MeshScreen extends StatelessWidget {
  const MeshScreen({super.key, required this.session});
  final Session session;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final store = session.store;
    final b = store.backend;
    final st = b.stats;
    return Column(
      children: [
        OgHeader('> mesh', right: Text(b.engine, style: ogStyle(11, Og.dim))),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              HatchPanel(
                title: 'modus',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                        child: OgButton(
                          session.mode == Mode.funk ? '[x] funk (bluetooth)' : '[ ] funk (bluetooth)',
                          filled: session.mode == Mode.funk,
                          onTap: session.canFunk && !session.busy ? () => session.switchTo(Mode.funk) : null,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OgButton(
                          session.mode == Mode.demo ? '[x] demo' : '[ ] demo',
                          filled: session.mode == Mode.demo,
                          onTap: session.busy ? null : () => session.switchTo(Mode.demo),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 6),
                    Text(b.status, style: ogStyle(11, Og.mid)),
                    if (session.error != null) Text(session.error!, style: ogStyle(11, Og.red)),
                  ],
                ),
              ),
              if (b.live) ..._live(context, store, a) else _demo(b),
              HatchPanel(
                title: 'funk',
                child: Text(
                  'gesendet        ${st.txFrames} stuecke · ${st.txBytes} b\n'
                  'fuer andere gespeichert ${st.stored} b\n'
                  'kopf 10 b · hinweis 2 b · tag 16 b',
                  style: ogStyle(12, Og.text, height: 1.4),
                ),
              ),
              if (b.live)
                HatchPanel(
                  title: 'protokoll',
                  child: Text(
                    b.log.reversed.take(14).join('\n'),
                    style: ogStyle(10, Og.dim, height: 1.35),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _live(BuildContext context, ChatStore store, Color a) {
    final b = store.backend;
    final me = b.contacts.first;
    final near = b.nearby;
    return [
      HatchPanel(
        title: 'in der naehe (${near.length})',
        child: near.isEmpty
            ? Frames(
                builder: (context, f) => Text(
                  'suche ${'.' * (f ~/ 3 % 4)}\n\n'
                  'andere handys mit offgrid im funk-modus\n'
                  'erscheinen hier (bluetooth an, app offen).',
                  style: ogStyle(11, Og.dim, height: 1.35),
                ),
              )
            : Column(children: [for (final n in near) _NearbyRow(n: n, store: store, myFingerprint: me.fingerprint)]),
      ),
      Text('kontakt = schluessel. vergleicht beim hinzufuegen den fingerabdruck auf beiden handys.\n'
          'beide muessen einander hinzufuegen. danach geht es auch ueber andere handys (mesh).',
          style: ogStyle(10, Og.dim, height: 1.35)),
    ];
  }

  Widget _demo(Backend b) {
    final c = b.contacts;
    String n(int i) => c.length > i ? c[i].name : '?';
    return HatchPanel(
      title: 'topologie (demo)',
      child: Frames(builder: (context, f) {
        final p = '.oO@Oo.'[f % 7];
        return Text(
          '''
   [${n(0)}]
    |  \\
   ble  ble
    |     \\
  [${n(1)}]  [${n(3)}]
    |       |
   lora    lora   $p
    |       |
 [${n(2)}]  [${n(4)}]''',
          style: ogStyle(12, OgScope.of(context).accent, height: 1.2),
        );
      }),
    );
  }
}

class _NearbyRow extends StatelessWidget {
  const _NearbyRow({required this.n, required this.store, required this.myFingerprint});
  final Nearby n;
  final ChatStore store;
  final String myFingerprint;

  /// Signalstaerke als Balken.
  static String bars(int rssi) {
    final k = ((rssi + 100) / 12).clamp(0, 5).round();
    return '${'|' * k}${'.' * (5 - k)}';
  }

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final idx = store.backend.contacts.indexWhere((c) => c.key == n.key);
    final known = idx > 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          LogoView(style: n.logoStyle, variant: n.logoVariant, cols: 13, rows: 8, fontSize: 4.6),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(n.handle, style: ogStyle(13, Og.bright, bold: true)),
                Text(n.fingerprint, style: ogStyle(10, Og.dim)),
                Text('${bars(n.rssi)} ${n.rssi} dbm', style: ogStyle(10, Og.faint)),
              ],
            ),
          ),
          known
              ? OgButton('chat', onTap: () => store.openChat(idx), minHeight: 40)
              : OgButton('+ kontakt', minHeight: 40, onTap: () => _confirm(context, a)),
        ],
      ),
    );
  }

  Future<void> _confirm(BuildContext context, Color a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Og.bg,
        shape: RoundedRectangleBorder(side: BorderSide(color: a.o(.5))),
        title: Text('> ${n.handle} hinzufuegen?', style: ogStyle(14, a, bold: true)),
        content: Text(
          'vergleicht die fingerabdruecke.\n'
          'auf dem anderen handy muss stehen:\n\n'
          '  ${n.fingerprint}   (${n.name})\n'
          '  $myFingerprint   (du)\n\n'
          'stimmt es nicht, ist es jemand anderes.',
          style: ogStyle(12, Og.text, height: 1.4),
        ),
        actions: [
          OgButton('abbrechen', onTap: () => Navigator.pop(context, false), color: Og.mid, minHeight: 40),
          OgButton('stimmt', onTap: () => Navigator.pop(context, true), filled: true, minHeight: 40),
        ],
      ),
    );
    if (ok == true) store.addContact(n.key);
  }
}
