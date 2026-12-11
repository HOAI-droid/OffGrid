import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:material_ui/material_ui.dart';

import '../art/logos.dart';
import '../ascii/theme.dart';
import '../ascii/qr.dart';
import '../ascii/widgets.dart';
import '../net/meshtastic.dart';
import '../net/share_native.dart';
import '../backend/backend.dart';
import '../backend/session.dart';
import 'shell.dart';
import '../l10n/strings.dart';

/// Mesh: Funk-Zustand, Geraete in der Naehe, Kontakte hinzufuegen, Funk-Protokoll.
class MeshScreen extends StatelessWidget {
  const MeshScreen({super.key, required this.session});
  final Session session;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final store = session.store;
    final b = store.backend;
    return Column(
      children: [
        OgHeader('> ${tr.tabs[2].substring(2)}', sub: Text(b.engine)),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              HatchPanel(
                title: tr.statusTitle,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.status, style: ogStyle(11, Og.mid)),
                    if (b.netState case final n?)
                      Text(
                        b.netOn && b.protect == Protect.normal ? tr.netLine(n.up, n.total) : tr.netLineOff,
                        style: ogStyle(11, n.up > 0 && b.netOn ? Og.mid : Og.dim),
                      ),
                    // iPhone: im Hintergrund finden sich iPhones kaum (iOS sendet dann keinen Namen)
                    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS && b.live) ...[
                      const SizedBox(height: 6),
                      Text(tr.iosHint, style: ogStyle(11, Og.amber, height: 1.35)),
                    ],
                    if (b.radioIssue != null) ...[
                      const SizedBox(height: 6),
                      Text(tr.radioIssues[b.radioIssue!.index], style: ogStyle(12, Og.red)),
                    ],
                  ],
                ),
              ),
              ..._live(context, store, a),
              if (!kIsWeb) SharePanel(session: session),
              _TechPanel(store: store),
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
                  '${tr.searching} ${'.' * (f ~/ 3 % 4)}\n\n${tr.nearbyHint.replaceAll('\n', ' ')}',
                  style: ogStyle(11, Og.dim, height: 1.35),
                ),
              )
            : Column(
                children: [for (final n in near) _NearbyRow(n: n, store: store, myFingerprint: me.fingerprint)],
              ),
      ),
      if (session.wlan != null) _WlanPanel(backend: b),
      if (b.meshtastic != null) _MeshtasticPanel(backend: b),
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
        child: Text(tr.contactHint, style: ogStyle(11, Og.mid, height: 1.35)),
      ),
    ];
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
    final a = OgScope.of(context).accent;
    final open = _open ?? techInfo;
    final b = widget.store.backend;
    final st = b.stats;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Semantics(
        button: true,
        expanded: open,
        child: InkWell(
          onTap: () => setState(() => _open = !open),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.centerLeft,
            child: Text('${open ? 'v' : '>'} ${tr.techTitle}', style: ogStyle(13, a, bold: true)),
          ),
        ),
      ),
      if (open) ...[
        HatchPanel(
          title: tr.radioTitle,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr.radioStats(st.txFrames, sizeText(st.txBytes), sizeText(st.stored)),
                style: ogStyle(12, Og.text, height: 1.4)),
            // wie oft die App pro Minute aufwacht: niedrig = sparsam
            Text(tr.wakesPerMin(widget.store.wakesPerMin), style: ogStyle(11, Og.dim, height: 1.4)),
            Text(tr.radioOverhead, style: ogStyle(11, Og.dim, height: 1.4)),
          ]),
        ),
        if (b.relays.isNotEmpty)
          HatchPanel(
            title: tr.netTitle,
            child: Text(
              [for (final (u, st) in b.relays) '${Uri.tryParse(u)?.host ?? u}  ${tr.relayStates[st.index]}'].join('\n'),
              style: ogStyle(11, Og.mid, height: 1.4),
            ),
          ),
        HatchPanel(
          title: tr.logTitle,
          child: Text(b.log.reversed.take(14).join('\n'), style: ogStyle(10, Og.dim, height: 1.35)),
        ),
      ],
    ]);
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
                Text(
                    (n.link >= 0x10000 ? tr.wifi : '${bars(n.rssi)}${techInfo ? ' ${n.rssi} dBm' : ''}') +
                        (techInfo && n.rate > 0 ? ' · ${tr.lastRate(Nearby.rateText(n.rate))}' : ''),
                    style: ogStyle(10, Og.faint)),
                // LoRa-Modul: wie viel Sendezeit diese Stunde schon weg ist
                if (n.lora case final l?)
                  Text(tr.loraState(l.airtime, l.queued, l.held),
                      style: ogStyle(10, l.airtime >= 80 ? Og.amber : Og.dim)),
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
        content: Text(tr.addBody(n.fingerprint, n.name, myFingerprint), style: ogStyle(12, Og.text, height: 1.4)),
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
          Text(mine.isEmpty ? tr.noWifi : tr.myAddress(mine.join('  ')), style: ogStyle(11, Og.mid, height: 1.35)),
          const SizedBox(height: 6),
          Row(
            children: [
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
            ],
          ),
          if (_msg != null) Text(_msg!, style: ogStyle(11, _ok ? a : Og.red)),
        ],
      ),
    );
  }
}

/// Meshtastic-Funkgeraet koppeln: suchen, waehlen, Zustand.
class _MeshtasticPanel extends StatelessWidget {
  const _MeshtasticPanel({required this.backend});
  final Backend backend;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final m = backend.meshtastic!;
    final name = m.deviceName ?? m.device ?? '?';
    return HatchPanel(
      title: 'meshtastic',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (m.state == MtState.off) Text(tr.mtInfo, style: ogStyle(11, Og.mid, height: 1.35)),
          if (m.state != MtState.off) ...[
            Text(
              tr.mtStatus(m.state.index, name, m.slot ?? 0),
              style: ogStyle(
                12,
                m.state == MtState.ready
                    ? a
                    : m.state == MtState.noSlot
                    ? Og.amber
                    : Og.text,
                height: 1.35,
              ),
            ),
            if (m.state == MtState.ready) Text(tr.mtStats(m.sent, m.received, m.dropped), style: ogStyle(10, Og.dim)),
            const SizedBox(height: 6),
            OgButton(tr.mtForget, color: Og.red, minHeight: 40, onTap: backend.meshtasticForget),
          ] else ...[
            const SizedBox(height: 6),
            OgButton(
              m.scanning ? tr.mtStop : tr.mtScan,
              filled: !m.scanning,
              minHeight: 40,
              onTap: () => m.scan(!m.scanning),
            ),
            if (m.scanning && m.found.isEmpty)
              Frames(builder: (context, f) => Text('${tr.mtNone} ${'.' * (f ~/ 3 % 4)}', style: ogStyle(11, Og.dim))),
            for (final d in m.found)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    Expanded(child: Text('${d.name}  ${_NearbyRow.bars(d.rssi)}', style: ogStyle(12, Og.bright))),
                    OgButton(tr.connect, minHeight: 40, onTap: () => backend.meshtasticConnect(d.id)),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// App weitergeben: Webserver starten, eigenes WLAN (Android), QR-Codes, Zaehler.
class SharePanel extends StatefulWidget {
  const SharePanel({super.key, required this.session});
  final Session session;

  @override
  State<SharePanel> createState() => _SharePanelState();
}

class _SharePanelState extends State<SharePanel> {
  List<String> urls = const [];
  String? err;
  bool busy = false;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    if (widget.session.share != null) _poll();
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  // Adressen und Zaehler auffrischen (das WLAN kann gerade erst entstehen)
  void _poll() {
    _t?.cancel();
    _t = Timer.periodic(const Duration(seconds: 2), (_) => _refresh());
    _refresh();
  }

  Future<void> _refresh() async {
    final u = await widget.session.share?.urls() ?? const <String>[];
    if (mounted) setState(() => urls = u);
  }

  Future<void> _start() async {
    setState(() => busy = true);
    await widget.session.startShare();
    _poll();
    if (mounted) setState(() => busy = false);
  }

  Future<void> _stop() async {
    _t?.cancel();
    await widget.session.stopShare();
    if (mounted) setState(() => urls = const []);
  }

  Future<void> _hotspot() async {
    setState(() => busy = true);
    final e = await widget.session.startHotspot();
    if (!mounted) return;
    setState(() {
      busy = false;
      err = e == null ? null : tr.shareHotspotFailed(e);
    });
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.session.share;
    final hs = widget.session.hotspot;
    return HatchPanel(
      title: tr.shareTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr.shareInfo, style: ogStyle(11, Og.mid, height: 1.35)),
          const SizedBox(height: 8),
          if (s == null)
            OgButton(busy ? '...' : '[ ${tr.shareTitle} ]', filled: true, onTap: busy ? null : _start)
          else ...[
            if (ShareNative.android && hs == null)
              OgButton(busy ? '...' : tr.shareHotspot, onTap: busy ? null : _hotspot),
            if (err != null) Text(err!, style: ogStyle(11, Og.amber)),
            if (hs != null) ...[
              Text(tr.shareJoin(hs.ssid, hs.password), style: ogStyle(12, Og.text, height: 1.35)),
              const SizedBox(height: 6),
              Center(child: QrBlock(wifiQr(hs.ssid, hs.password))),
              const SizedBox(height: 10),
            ] else if (urls.isNotEmpty)
              Text(tr.shareOwnWifi, style: ogStyle(11, Og.dim)),
            if (urls.isEmpty)
              Text(tr.shareNoNet, style: ogStyle(12, Og.amber))
            else ...[
              Text(tr.shareOpen, style: ogStyle(12, Og.text, height: 1.35)),
              const SizedBox(height: 6),
              Center(child: QrBlock(urls.first)),
              const SizedBox(height: 4),
              Center(child: SelectableText(urls.join('\n'), style: ogStyle(14, Og.bright, bold: true))),
            ],
            const SizedBox(height: 8),
            Text(tr.shareStats(s.apkLoads, s.webLoads, s.guests), style: ogStyle(11, Og.dim)),
            const SizedBox(height: 6),
            OgButton(tr.stop, color: Og.red, onTap: _stop),
          ],
        ],
      ),
    );
  }
}
