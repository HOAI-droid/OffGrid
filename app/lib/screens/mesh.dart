import 'package:material_ui/material_ui.dart';

import '../art/logos.dart';
import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../backend/session.dart';
import 'shell.dart';
import '../l10n/strings.dart';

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
        OgHeader('> ${tr.tabs[2].substring(2)}', right: Text(b.engine, style: ogStyle(11, Og.dim))),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              HatchPanel(
                title: tr.modeTitle,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                        child: OgButton(
                          '[${session.mode == Mode.funk ? 'x' : ' '}] ${tr.modeRadio}',
                          filled: session.mode == Mode.funk,
                          onTap: session.canFunk && !session.busy ? () => session.switchTo(Mode.funk) : null,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OgButton(
                          '[${session.mode == Mode.demo ? 'x' : ' '}] ${tr.modeDemo}',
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
                title: tr.radioTitle,
                child: Text(
                  tr.radioStats(st.txFrames, st.txBytes, st.stored),
                  style: ogStyle(12, Og.text, height: 1.4),
                ),
              ),
              if (b.live)
                HatchPanel(
                  title: tr.logTitle,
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
        title: tr.nearbyTitle(near.length),
        child: near.isEmpty
            ? Frames(
                builder: (context, f) => Text(
                  '${tr.searching} ${'.' * (f ~/ 3 % 4)}\n\n${tr.nearbyHint}',
                  style: ogStyle(11, Og.dim, height: 1.35),
                ),
              )
            : Column(children: [for (final n in near) _NearbyRow(n: n, store: store, myFingerprint: me.fingerprint)]),
      ),
      if (session.wlan != null) _WlanPanel(backend: b),
      Text(tr.contactHint,
          style: ogStyle(10, Og.dim, height: 1.35)),
    ];
  }

  Widget _demo(Backend b) {
    final c = b.contacts;
    String n(int i) => c.length > i ? c[i].name : '?';
    return HatchPanel(
      title: tr.topology,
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
                Text(n.link >= 0x10000 ? tr.wifi : '${bars(n.rssi)} ${n.rssi} dbm', style: ogStyle(10, Og.faint)),
              ],
            ),
          ),
          known
              ? OgButton(tr.chat, onTap: () => store.openChat(idx), minHeight: 40)
              : OgButton(tr.addContact, minHeight: 40, onTap: () => _confirm(context, a)),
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
        title: Text(tr.addTitle(n.handle), style: ogStyle(14, a, bold: true)),
        content: Text(
          tr.addBody(n.fingerprint, n.name, myFingerprint),
          style: ogStyle(12, Og.text, height: 1.4),
        ),
        actions: [
          OgButton(tr.cancel, onTap: () => Navigator.pop(context, false), color: Og.mid, minHeight: 40),
          OgButton(tr.matches, onTap: () => Navigator.pop(context, true), filled: true, minHeight: 40),
        ],
      ),
    );
    if (ok == true) store.addContact(n.key);
  }
}

/// WLAN: eigene Adresse zeigen, von Hand verbinden.
class _WlanPanel extends StatefulWidget {
  const _WlanPanel({required this.backend});
  final Backend backend;

  @override
  State<_WlanPanel> createState() => _WlanPanelState();
}

class _WlanPanelState extends State<_WlanPanel> {
  final _addr = TextEditingController();
  String? _msg;
  bool _busy = false, _ok = false;

  @override
  void dispose() {
    _addr.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    setState(() {
      _busy = true;
      _msg = null;
    });
    final ok = await widget.backend.wlanConnect(_addr.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _ok = ok;
      _msg = ok ? tr.connected : tr.unreachable;
    });
  }

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final mine = widget.backend.wlanAddresses;
    return HatchPanel(
      title: tr.wifi,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            mine.isEmpty ? tr.noWifi : tr.myAddress(mine.join('  ')),
            style: ogStyle(11, Og.mid, height: 1.35),
          ),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _addr,
                style: ogStyle(13, Og.bright),
                cursorColor: a,
                keyboardType: TextInputType.url,
                onSubmitted: (_) => _go(),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: '192.168.43.1',
                  hintStyle: ogStyle(12, Og.faint),
                  prefixText: '> ',
                  prefixStyle: ogStyle(13, a),
                  border: InputBorder.none,
                ),
              ),
            ),
            OgButton(_busy ? '...' : tr.connect, minHeight: 40, onTap: _busy ? null : _go),
          ]),
          if (_msg != null) Text(_msg!, style: ogStyle(11, _ok ? a : Og.red)),
        ],
      ),
    );
  }
}
