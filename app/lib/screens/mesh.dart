import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../backend/session.dart';
import '../l10n/strings.dart';
import 'attach_ui.dart' show ogDialog;
import 'pages.dart' show transportsOf;
import 'shell.dart';

/// Mesh: Funkwege, Geraete in Reichweite, Weiterleitung, Netzbild; darunter
/// WLAN von Hand, Technik und die Unterseiten LoRa und Teilen.
class MeshScreen extends StatelessWidget {
  const MeshScreen({super.key, required this.session});
  final Session session;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final store = session.store;
    final b = store.backend;
    final near = b.nearby;
    // Kontakte, die gerade nur ueber andere erreichbar sind
    final far = [
      for (final c in b.contacts.skip(1))
        if (c.hops > 1 && !near.any((n) => n.key == c.key && n.key.isNotEmpty)) c,
    ];
    final hops = [if (near.isNotEmpty) 1, for (final c in far) c.hops].fold(1, (x, y) => x > y ? x : y);
    final t = transportsOf(b);
    final relay = b.live && b.protect != Protect.hidden;
    final st = b.stats;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OgHeader(tr.pageMesh, style: HeaderStyle.big),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(OgSp.lg, 24, OgSp.lg, OgSp.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TitleLine(ogUpper(tr.pageMesh)),
                const SizedBox(height: 8),
                Text(tr.meshLine(near.where((n) => !n.module).length, hops), style: ogStyle(13, Og.mid)),
                const SizedBox(height: 26),
                TransportLine(t, label: '${ogUpper(tr.transports)}: '),
                HatchPanel(
                  title: tr.peersTitle,
                  padding: const EdgeInsets.fromLTRB(14, 6, 10, 12),
                  child: near.isEmpty && far.isEmpty
                      ? Frames(
                          builder: (context, f) => Text(
                            '${tr.searching} ${'.' * (f ~/ 3 % 4)}\n${tr.nearbyHint.replaceAll('\n', ' ')}',
                            style: ogStyle(13, Og.mid),
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [for (final n in near) _PeerRow.near(n, store), for (final c in far) _PeerRow.far(c, store)],
                        ),
                ),
                HatchPanel(
                  fill: Og.panelInfo,
                  top: 28,
                  padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '● ',
                              style: TextStyle(color: relay ? a : Og.mid),
                            ),
                            TextSpan(text: '${ogUpper(tr.relayTitle)}: '),
                            TextSpan(
                              text: ogUpper(relay ? tr.relayOn : tr.relayOff),
                              style: TextStyle(color: relay ? a : Og.amber),
                            ),
                          ],
                        ),
                        style: ogStyle(13, Og.text),
                      ),
                      const SizedBox(height: 2),
                      Text(tr.relayInfo(st.txFrames, st.stored), style: ogStyle(13, Og.mid)),
                    ],
                  ),
                ),
                if (near.isNotEmpty)
                  MeshPicture(me: b.contacts.first.name, near: [for (final n in near) n.name], far: [for (final c in far) c.name]),
                const SizedBox(height: 28),
                Text(tr.contactHint, style: ogMeta(Og.mid)),
                const SizedBox(height: 8),
                Text(b.status, style: ogMeta(Og.mid)),
                if (b.netState case final n?)
                  Text(b.netOn && b.protect == Protect.normal ? tr.netLine(n.up, n.total) : tr.netLineOff, style: ogMeta(Og.mid)),
                // iPhone: im Hintergrund finden sich iPhones kaum (iOS sendet dann keinen Namen)
                if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS && b.live) Text(tr.iosHint, style: ogMeta(Og.amber)),
                const SizedBox(height: 8),
                OgLink(tr.pageLora, trailing: t.lora ? 'connected' : null, onTap: () => Shell.open(context, SubPage.lora)),
                if (!kIsWeb) OgLink(tr.pageShare, onTap: () => Shell.open(context, SubPage.share)),
                if (session.wlan != null) _WlanPanel(backend: b),
                _TechPanel(store: store),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// `[x] BLE   [x] WLAN   [ ] LoRa`
class TransportLine extends StatelessWidget {
  const TransportLine(this.t, {super.key, this.label = '', this.offline = false});
  final ({bool ble, bool wlan, bool lora}) t;
  final String label;

  /// Nicht verbundenes LoRa mit "(offline)" kennzeichnen.
  final bool offline;

  @override
  Widget build(BuildContext context) {
    String x(bool on, String n) => '[${on ? 'x' : ' '}] $n';
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        '$label${x(t.ble, 'BLE')}  ${x(t.wlan, ogUpper(tr.wifi))}  ${x(t.lora, 'LoRa')}${offline && !t.lora ? ' (offline)' : ''}',
        maxLines: 1,
        softWrap: false,
        style: ogStyle(13, Og.text),
      ),
    );
  }
}

/// Ein Geraet: `[*] ben#b31c   1 hop  [■■■■■■■·] BLE`; `[*]` = Kontakt.
/// Antippen oeffnet den Chat bzw. fuegt den Kontakt hinzu.
class _PeerRow extends StatelessWidget {
  _PeerRow.near(Nearby this.n, this.store)
    : idx = store.backend.contacts.indexWhere((c) => n.key.isNotEmpty && c.key == n.key),
      handle = n.handle,
      hops = 1,
      value = n.link >= 0x10000 ? 1 : (n.rssi + 100) / 60;

  /// Ueber andere erreichbar: kein eigenes Signal, der Balken zeigt die Naehe
  /// im Netz (je Sprung einer weniger).
  _PeerRow.far(Contact c, this.store) : n = null, idx = c.index, handle = c.handle, hops = c.hops, value = (6 - c.hops).clamp(1, 4) / 8;
  final Nearby? n;
  final ChatStore store;
  final String handle;

  /// Nummer des Kontakts, -1 = noch keiner.
  final int idx;
  final int hops;
  final double value;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final x = n;
    final known = idx > 0;
    final module = x?.module ?? false;
    final way = x == null
        ? 'MESH'
        : module
        ? 'LoRa'
        : x.link >= 0x10000
        ? ogUpper(tr.wifi)
        : 'BLE';
    final cw = MediaQuery.textScalerOf(context).scale(OgType.body) * Og.charWidth;
    final wide = MediaQuery.textScalerOf(context).scale(10) <= 11;
    return Semantics(
      button: true,
      label: known ? tr.chatWith(handle, 0) : null,
      child: InkWell(
        onTap: known
            ? () => store.openChat(idx)
            : module
            ? () => Shell.open(context, SubPage.lora)
            : () => confirmContact(context, store, x!),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '[${known || module ? '*' : ' '}] $handle',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ogStyle(13, Og.text),
                    ),
                  ),
                  if (wide)
                    SizedBox(
                      width: cw * 7,
                      child: Text(tr.hops(hops), maxLines: 1, softWrap: false, style: ogStyle(13, Og.text)),
                    ),
                  OgMeter(value: value, cells: 8),
                  SizedBox(
                    width: cw * 5.3,
                    child: Text(' $way', maxLines: 1, softWrap: false, style: ogStyle(13, Og.mid)),
                  ),
                ],
              ),
              if (x != null && !known && !module)
                Padding(
                  padding: EdgeInsets.only(left: cw * 4),
                  child: Text(tr.addContact, style: ogStyle(13, a)),
                ),
              if (x != null && x.outdated)
                Padding(
                  padding: EdgeInsets.only(left: cw * 4),
                  child: Text(tr.outdated, style: ogStyle(13, Og.amber)),
                ),
              if (x != null && techInfo)
                Padding(
                  padding: EdgeInsets.only(left: cw * 4),
                  child: Text(
                    [
                      x.fingerprint,
                      if (x.link < 0x10000) '${x.rssi} dBm',
                      if (x.rate > 0) tr.lastRate(Nearby.rateText(x.rate)),
                    ].join(' · '),
                    style: ogMeta(Og.mid),
                  ),
                ),
              // LoRa-Modul: wie viel Sendezeit diese Stunde schon weg ist
              if (x?.lora case final l?)
                Padding(
                  padding: EdgeInsets.only(left: cw * 4),
                  child: Text(tr.loraState(l.airtime, l.queued, l.held), style: ogMeta(l.airtime >= 80 ? Og.amber : Og.mid)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Nachbarn als Kontakt aufnehmen: Codes auf beiden Handys vergleichen.
Future<void> confirmContact(BuildContext context, ChatStore store, Nearby n) async {
  final ok = await ogDialog<bool>(
    context,
    tr.addTitle(n.handle).replaceFirst('> ', ''),
    (context, set) => Text(tr.addBody(n.fingerprint, n.name, store.backend.contacts.first.fingerprint), style: ogStyle(13, Og.text)),
    actions: (context) => [OgButton(tr.matches, color: OgScope.of(context).accent, onTap: () => Navigator.pop(context, true))],
  );
  if (ok == true) store.addContact(n.key, compared: true);
}

/// Netzbild aus Textzeichen: direkt Verbundene mit `===` bzw. `\\`, wer nur
/// ueber andere erreichbar ist mit `···`.
class MeshPicture extends StatelessWidget {
  const MeshPicture({super.key, required this.me, required this.near, required this.far});
  final String me;
  final List<String> near, far;

  static String _cut(String n) => n.length > 7 ? n.substring(0, 7) : n;

  /// Zeilen des Bildes; ab dem zweiten Nachbarn geht es schraeg nach unten.
  static List<String> rows(String me, List<String> near, List<String> far) {
    final m = '(${_cut(me)})';
    final out = <String>[];
    final shown = near.take(3).toList();
    var f = 0;
    for (var i = 0; i < shown.length; i++) {
      final tail = f < far.length && f < 3 ? ' ··· [${_cut(far[f++])}]' : '';
      if (i == 0) {
        out.add('$m === [${_cut(shown[0])}]$tail');
      } else {
        final x = 2 + (i - 1) * 4;
        out
          ..add('${' ' * x}\\\\')
          ..add('${' ' * (x + 1)}\\\\')
          ..add('${' ' * (x + 2)}[${_cut(shown[i])}]$tail');
      }
    }
    if (near.length > 3) out.add('${' ' * 6}+${near.length - 3}');
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final r = rows(me, near, far);
    final node = RegExp(r'[(\[][^)\]]*[)\]]');
    return Padding(
      padding: const EdgeInsets.only(top: 44),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Semantics(
              image: true,
              label: tr.pageMesh,
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final l in r)
                    Text.rich(
                      TextSpan(
                        children: [
                          for (final (t, isNode) in _parts(l, node))
                            TextSpan(
                              text: t,
                              style: TextStyle(color: isNode ? Og.text : Og.mid),
                            ),
                        ],
                      ),
                      softWrap: false,
                      style: ogStyle(13, Og.mid, height: 1.25),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(tr.meshLegend, style: ogMeta(Og.mid)),
        ],
      ),
    );
  }

  static List<(String, bool)> _parts(String l, RegExp node) {
    final out = <(String, bool)>[];
    var at = 0;
    for (final m in node.allMatches(l)) {
      if (m.start > at) out.add((l.substring(at, m.start), false));
      out.add((m.group(0)!, true));
      at = m.end;
    }
    if (at < l.length) out.add((l.substring(at), false));
    return out;
  }
}

/// Technik: gesendete Pakete, Aufwachen, Paket-Aufbau, Protokoll. Zugeklappt,
/// ausser "technische angaben" ist an.
class _TechPanel extends StatefulWidget {
  const _TechPanel({required this.store});
  final ChatStore store;

  @override
  State<_TechPanel> createState() => _TechPanelState();
}

class _TechPanelState extends State<_TechPanel> {
  bool? _open;

  @override
  Widget build(BuildContext context) {
    final open = _open ?? techInfo;
    final b = widget.store.backend;
    final st = b.stats;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: open,
          child: OgLink(tr.techTitle, trailing: open ? '[-]' : '[+]', onTap: () => setState(() => _open = !open)),
        ),
        if (open) ...[
          HatchPanel(
            title: tr.radioTitle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr.radioStats(st.txFrames, sizeText(st.txBytes), '${st.stored}'), style: ogMeta(Og.text)),
                // wie oft die App pro Minute aufwacht: niedrig = sparsam
                Text(tr.wakesPerMin(widget.store.wakesPerMin), style: ogMeta(Og.mid)),
                Text(tr.radioOverhead, style: ogMeta(Og.mid)),
              ],
            ),
          ),
          if (b.relays.isNotEmpty)
            HatchPanel(
              title: tr.netTitle,
              child: Text(
                [for (final (u, st) in b.relays) '${Uri.tryParse(u)?.host ?? u}  ${tr.relayStates[st.index]}'].join('\n'),
                style: ogMeta(Og.mid),
              ),
            ),
          HatchPanel(
            title: tr.logTitle,
            child: Text('${b.engine}\n${b.log.reversed.take(14).join('\n')}', style: ogMeta(Og.mid)),
          ),
        ],
      ],
    );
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
          Text(mine.isEmpty ? tr.noWifi : tr.myAddress(mine.join('  ')), style: ogMeta(Og.mid)),
          Row(
            children: [
              Expanded(
                child: OgInput(controller: _addr, hint: '192.168.43.1', keyboardType: TextInputType.url, onSubmitted: (_) => _go()),
              ),
              const SizedBox(width: 8),
              OgButton(_busy ? '...' : tr.connect, upper: false, onTap: _busy ? null : _go),
            ],
          ),
          if (_msg != null) Text(_msg!, style: ogMeta(_ok ? a : Og.red)),
        ],
      ),
    );
  }
}
