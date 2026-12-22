import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:material_ui/material_ui.dart';

import '../art/logos.dart';
import '../ascii/qr.dart';
import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../backend/session.dart';
import '../l10n/strings.dart';
import '../net/meshtastic.dart';
import '../net/share_native.dart';
import 'attach_ui.dart' show ViewSwitch, ogDialog;
import 'search.dart' show beepWav;
import 'shell.dart';
import 'transfer.dart' show ChatSettings;

/// Unterseite: Kopf, Inhalt zum Rollen, am Ende `[ zurueck ]`.
class SubScreen extends StatelessWidget {
  const SubScreen({super.key, required this.title, this.lined = false, this.trail, required this.children, this.onBack});
  final String title;

  /// Kopf mit Titellinie und grauer Zeile (`── LORA & MESHTASTIC ──`),
  /// sonst `┌─ > teilen ohne netz ──┐`.
  final bool lined;

  /// Wo man ist (`> ich > einstellungen`), statt des Titels in der grauen Zeile.
  final String? trail;
  final List<Widget> children;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      OgHeader(
        lined ? title : '> $title',
        upper: false,
        style: lined ? HeaderStyle.lined : HeaderStyle.frame,
        sub: trail == null ? null : Text(trail!),
      ),
      Expanded(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(OgSp.lg, lined ? 0 : 20, OgSp.lg, OgSp.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ...children,
              const SizedBox(height: 20),
              OgButton(tr.backBtn, upper: false, onTap: onBack ?? () => Shell.open(context, null)),
            ],
          ),
        ),
      ),
    ],
  );
}

/// Zeile `beschriftung: [x] AKTIV (zusatz)`: Haken und Zustand farbig.
class StateLine extends StatelessWidget {
  const StateLine(this.label, this.on, {super.key, this.yes, this.no, this.extra = ''});
  final String label, extra;
  final bool on;
  final String? yes, no;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.6),
      child: Text.rich(
        TextSpan(
          children: [
            if (label.isNotEmpty) TextSpan(text: '$label '),
            TextSpan(
              text: '[${on ? 'x' : ' '}] ${ogUpper(on ? yes ?? tr.relayOn : no ?? tr.relayOff)}',
              style: TextStyle(color: on ? a : Og.mid),
            ),
            TextSpan(text: extra),
          ],
        ),
        style: ogStyle(13, Og.text),
      ),
    );
  }
}

/// Einfache Zeile in einem Kasten (Zeilenabstand wie in der Vorlage).
class InfoLine extends StatelessWidget {
  const InfoLine(this.text, {super.key, this.color = Og.text});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2.6),
    child: Text(text, style: ogStyle(13, color)),
  );
}

/// Funkwege, die gerade gehen: BLE, WLAN, LoRa (Modul oder Meshtastic).
({bool ble, bool wlan, bool lora}) transportsOf(Backend b) => (
  ble: b.radioIssue == null,
  wlan: b.wlanAddresses.isNotEmpty || b.nearby.any((n) => n.link >= 0x10000),
  lora: b.nearby.any((n) => n.module) || b.meshtastic?.state == MtState.ready,
);

// ------------------------------------------------------------------ akku

class PowerPage extends StatefulWidget {
  const PowerPage({super.key, required this.session});
  final Session session;

  @override
  State<PowerPage> createState() => _PowerPageState();
}

class _PowerPageState extends State<PowerPage> {
  int? battery;

  @override
  void initState() {
    super.initState();
    unawaited(() async {
      try {
        final r = await widget.session.device.sensors();
        if (mounted) setState(() => battery = r.battery);
      } catch (_) {
        // kein Akkuwert: Zeile fehlt
      }
    }());
  }

  @override
  Widget build(BuildContext context) {
    final ses = widget.session, s = ses.store, b = s.backend;
    final relay = b.live && b.protect != Protect.hidden;
    final bg = ses.background.supported;
    final waiting = [
      for (final l in s.chats.values)
        for (final m in l)
          if (m.out && m.receipt == Receipt.waiting) m,
    ].length;
    return ListenableBuilder(
      listenable: ses,
      builder: (context, _) => SubScreen(
        title: tr.pagePower,
        lined: true,
        children: [
          HatchPanel(
            title: tr.bgService,
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (bg) StateLine(tr.statusLabel, ses.bgFunk),
                InfoLine('${tr.peersTitle}: ${b.nearby.where((n) => !n.module).length}'),
                StateLine('${tr.relayTitle}:', relay),
                if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) InfoLine(tr.iosHint, color: Og.mid),
                if (bg) ...[
                  InfoLine(tr.bgInfo, color: Og.mid),
                  OgLeft([
                    OgButton(ses.bgFunk ? tr.bgPause : tr.bgResume, plain: true, upper: false, onTap: () => ses.setBgFunk(!ses.bgFunk)),
                  ]),
                ],
              ],
            ),
          ),
          HatchPanel(
            title: tr.batteryTitle,
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (battery case final p?)
                  Row(
                    children: [
                      Flexible(child: InfoLine('${tr.batteryLevel}: $p% ')),
                      OgMeter(value: p / 100, cells: 12, color: p <= 15 ? Og.amber : null),
                    ],
                  ),
                InfoLine(tr.wakesPerMin(s.wakesPerMin)),
                const SizedBox(height: 6),
                OgTick(ogUpper(tr.enduranceToggle), s.endurance, onTap: () => s.setEndurance(!s.endurance)),
                for (final t in tr.enduranceInfo.split(RegExp(r'(?<=\.)\s+')))
                  Padding(padding: const EdgeInsets.symmetric(vertical: 2.6), child: OgBullet(t.replaceAll(RegExp(r'\.$'), ''))),
              ],
            ),
          ),
          HatchPanel(
            title: tr.queueTitle,
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InfoLine(tr.queueWaiting(waiting)),
                InfoLine(tr.queueInfo(b.stats.stored)),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2.6),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: '${tr.queuePrio} '),
                        const TextSpan(
                          text: '[!] SOS',
                          style: TextStyle(color: Og.red),
                        ),
                        TextSpan(text: tr.queueOrder),
                      ],
                    ),
                    style: ogStyle(13, Og.text),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------- foto & sprache

class AudioPage extends StatefulWidget {
  const AudioPage({super.key, required this.session});
  final Session session;

  @override
  State<AudioPage> createState() => _AudioPageState();
}

class _AudioPageState extends State<AudioPage> {
  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final ses = widget.session;
    final look = photoLook;
    void setLook(void Function() f) {
      setState(f);
      unawaited(ses.savePhotoLook());
    }

    return SubScreen(
      title: tr.pageMedia,
      lined: true,
      children: [
        HatchPanel(
          title: tr.voiceBox,
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final l in tr.voiceBoxInfo.split('\n')) InfoLine(l),
              Row(
                children: [
                  Text('${tr.audioTest} ', style: ogStyle(13, Og.text)),
                  Flexible(
                    child: Semantics(
                      button: true,
                      child: InkWell(
                        onTap: () => ses.device.play(beepWav(880)),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 36),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            widthFactor: 1,
                            child: Text('[ ▶ ${ogUpper(tr.playTest)} ]', style: ogStyle(13, a)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        HatchPanel(
          title: tr.photoQuality,
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('${tr.resolution} ', style: ogStyle(13, Og.text)),
                  Expanded(
                    child: Wrap(
                      children: [
                        for (final w in const [48, 64, 80, 96]) _Word('[$w]', look.cols == w, () => setLook(() => look.cols = w)),
                      ],
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Flexible(child: Text('${tr.contrast}: ', style: ogStyle(13, Og.text))),
                  _Word('[ -', false, () => setLook(() => look.contrast = (look.contrast - .25).clamp(.5, 3.0))),
                  Text(' ${look.contrast.toStringAsFixed(2)} ', style: ogStyle(13, Og.text)),
                  _Word('+ ]', false, () => setLook(() => look.contrast = (look.contrast + .25).clamp(.5, 3.0))),
                ],
              ),
              Row(
                children: [
                  Text('${tr.rendering} ', style: ogStyle(13, Og.text)),
                  Flexible(
                    child: ViewSwitch(dots: look.dots, onChange: (d) => setLook(() => look.dots = d)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------- name & logo

/// Wie andere mich sehen: Name, Logo und Fingerprint.
class NamePage extends StatefulWidget {
  const NamePage({super.key, required this.store});
  final ChatStore store;

  @override
  State<NamePage> createState() => _NamePageState();
}

class _NamePageState extends State<NamePage> {
  Contact get me => widget.store.backend.contacts.first;

  Future<void> _rename() async {
    final c = TextEditingController(text: me.name);
    final n = await ogDialog<String>(
      context,
      tr.name,
      (context, set) => SizedBox(
        width: 326,
        child: OgInput(controller: c, autofocus: true, maxLength: 24, onSubmitted: (v) => Navigator.pop(context, v)),
      ),
      actions: (context) => [OgButton('ok', bare: true, color: OgScope.of(context).accent, onTap: () => Navigator.pop(context, c.text))],
    );
    // das Logo bleibt, der Name geht per HELLO an die Nachbarn
    if (n != null && n.trim().isNotEmpty && mounted) setState(() => widget.store.setProfile(n.trim(), me.logoStyle, me.logoVariant));
  }

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final s = widget.store, me = this.me;
    final fp = [
      for (final g in me.fingerprint.toUpperCase().split(' ')) ...[g.substring(0, g.length ~/ 2), g.substring(g.length ~/ 2)],
    ].join(':');
    return SubScreen(
      title: tr.pageName,
      lined: true,
      children: [
        HatchPanel(
          title: tr.identityTitle,
          upper: false,
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                label: tr.renameSem,
                child: OgLink('${tr.nameLabel} ${me.name}', onTap: _rename),
              ),
              InfoLine('Fingerprint: $fp'),
            ],
          ),
        ),
        HatchPanel(
          title: tr.logoPicker,
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('${tr.activeLogo} ', style: ogStyle(13, Og.text)),
                  Flexible(child: Text('[ ${tr.logoNames[me.logoStyle]} ◆ ]', style: ogStyle(13, a))),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Center(
                  child: LogoView(style: me.logoStyle, variant: me.logoVariant, fontSize: 6),
                ),
              ),
              Wrap(
                spacing: 14,
                children: [
                  for (var k = 0; k < logoStyles.length; k++)
                    _Word('[ ${tr.logoNames[k]} ]', k == me.logoStyle, () {
                      s.setProfile(me.name, k, me.logoVariant);
                      setState(() {});
                    }, sem: '${tr.logoStyle} ${tr.logoNames[k]}'),
                ],
              ),
              OgLeft([
                OgButton(
                  tr.newVariant,
                  upper: false,
                  onTap: () {
                    s.setProfile(me.name, me.logoStyle, (me.logoVariant * 2654435761 + 12345) & 0xfff);
                    setState(() {});
                  },
                ),
              ]),
              if (techInfo) Text(tr.logoInfo(tr.logoNames[me.logoStyle], me.logoVariant.toRadixString(16)), style: ogMeta(Og.mid)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Antippbares Wort ohne Kasten: `[ stern ]`, gewaehlt gruen.
class _Word extends StatelessWidget {
  const _Word(this.text, this.on, this.onTap, {this.sem});
  final String text;
  final bool on;
  final VoidCallback onTap;
  final String? sem;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: on,
    label: sem,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 32, minWidth: 32),
        child: Align(
          widthFactor: 1,
          heightFactor: 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(text, style: ogStyle(13, on ? OgScope.of(context).accent : Og.text)),
          ),
        ),
      ),
    ),
  );
}

// ------------------------------------------------------ lora & meshtastic

class LoraPage extends StatelessWidget {
  const LoraPage({super.key, required this.session});
  final Session session;

  @override
  Widget build(BuildContext context) {
    final b = session.store.backend;
    final modules = b.nearby.where((n) => n.module).toList();
    final st = b.stats;
    final air = modules.map((n) => n.lora?.airtime).whereType<int>().firstOrNull;
    return SubScreen(
      title: tr.pageLora,
      lined: true,
      children: [
        HatchPanel(
          title: tr.radioModule,
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (modules.isEmpty) ...[InfoLine(tr.noModule), InfoLine(tr.moduleHint, color: Og.mid)],
              for (final n in modules) ...[
                InfoLine('${normalCase ? 'Hardware' : 'hardware'}: ${n.handle}'),
                StateLine(tr.statusLabel, true, yes: 'Connected via ${n.link >= 0x10000 ? 'WLAN' : 'BLE'}'),
                if (n.outdated) InfoLine(tr.outdated, color: Og.amber),
                if (n.link < 0x10000) InfoLine('RSSI: ${n.rssi} dBm'),
                if (n.lora case final l?)
                  for (final x in tr.loraRows(l.airtime, l.queued, l.held).split('\n')) InfoLine(x),
              ],
            ],
          ),
        ),
        if (b.meshtastic != null) _MeshtasticPanel(backend: b),
        HatchPanel(
          title: tr.trafficTitle,
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InfoLine(tr.trafficInfo(st.txFrames, sizeText(st.txBytes))),
              if (b.meshtastic case final m? when m.state == MtState.ready)
                InfoLine('Meshtastic: ${tr.mtStats(m.sent, m.received, m.dropped)}'),
              if (air != null)
                FittedBox(
                  child: OgMeter(value: air / 100, cells: 34, color: Og.amber),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Meshtastic-Funkgeraet koppeln: suchen, waehlen, Zustand.
class _MeshtasticPanel extends StatelessWidget {
  const _MeshtasticPanel({required this.backend});
  final Backend backend;

  @override
  Widget build(BuildContext context) {
    final m = backend.meshtastic!;
    final name = m.deviceName ?? m.device ?? '?';
    final off = m.state == MtState.off;
    return HatchPanel(
      title: tr.bridgeTitle,
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StateLine('', m.state == MtState.ready, yes: tr.relayOn, no: tr.relayOff),
          if (off) ...[
            InfoLine(tr.mtInfo, color: Og.mid),
            OgButton(m.scanning ? tr.mtStop : tr.mtScan, onTap: () => m.scan(!m.scanning)),
            if (m.scanning && m.found.isEmpty)
              Frames(builder: (context, f) => Text('${tr.mtNone} ${'.' * (f ~/ 3 % 4)}', style: ogStyle(13, Og.mid))),
            for (final d in m.found)
              Row(
                children: [
                  Expanded(
                    child: Text(d.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: ogStyle(13, Og.text)),
                  ),
                  OgMeter(value: (d.rssi + 100) / 60, cells: 5),
                  const SizedBox(width: 10),
                  OgButton(tr.connect, upper: false, onTap: () => backend.meshtasticConnect(d.id)),
                ],
              ),
          ] else ...[
            InfoLine(tr.mtStatus(m.state.index, name, m.slot ?? 0), color: m.state == MtState.noSlot ? Og.amber : Og.text),
            if (m.state == MtState.ready) InfoLine(tr.mtStats(m.sent, m.received, m.dropped)),
            OgLeft([OgButton(tr.mtForget, plain: true, upper: false, onTap: backend.meshtasticForget)]),
          ],
        ],
      ),
    );
  }
}

// ----------------------------------------------------- teilen ohne netz

/// App weitergeben: Webserver starten, eigenes WLAN (Android), QR-Codes, Zaehler.
class SharePage extends StatefulWidget {
  const SharePage({super.key, required this.session});
  final Session session;

  @override
  State<SharePage> createState() => _SharePageState();
}

class _SharePageState extends State<SharePage> {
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
    Widget step(String t) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 7),
      child: Text(ogUpper(t), style: ogStyle(13, Og.text, bold: true)),
    );
    Widget ind(Widget w) => Padding(padding: const EdgeInsets.only(left: 24), child: w);
    Widget qr(String data, String cap) => Column(
      children: [
        const SizedBox(height: 10),
        QrBlock(data, size: 115),
        const SizedBox(height: 5),
        Text('[ $cap ]', style: ogStyle(13, Og.mid)),
      ],
    );
    return SubScreen(
      title: tr.pageShare,
      children: [
        Text(tr.shareLead, style: ogStyle(13, Og.text)),
        if (s == null) ...[
          const SizedBox(height: 10),
          Text(tr.shareInfo, style: ogStyle(13, Og.mid)),
          const SizedBox(height: 10),
          OgButton(busy ? '...' : tr.shareStart, onTap: busy ? null : _start),
        ] else ...[
          step(tr.shareStep1),
          if (hs != null) ...[
            ind(Text('${tr.shareNet(hs.ssid)}\n${tr.sharePass(hs.password)}', style: ogStyle(13, Og.text))),
            qr(wifiQr(hs.ssid, hs.password), 'WLAN-QR'),
          ] else ...[
            ind(Text(urls.isEmpty ? tr.shareNoNet : tr.shareOwnWifi, style: ogStyle(13, urls.isEmpty ? Og.amber : Og.text))),
            if (ShareNative.android) OgButton(busy ? '...' : tr.shareHotspot, onTap: busy ? null : _hotspot),
          ],
          if (err != null) Text(err!, style: ogStyle(13, Og.amber)),
          if (urls.isNotEmpty) ...[
            step(tr.shareStep2),
            for (final u in urls) ind(SelectableText('url: $u', style: ogStyle(13, Og.text))),
            qr(urls.first, 'URL-QR'),
          ],
        ],
        HatchPanel(
          title: tr.guestHead,
          upper: false,
          padding: const EdgeInsets.fromLTRB(16, 9, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final p in tr.guestPoints) OgBullet(p),
              if (s != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(tr.shareStats(s.apkLoads, s.webLoads, s.guests), style: ogMeta(Og.mid)),
                ),
            ],
          ),
        ),
        if (s != null) ...[const SizedBox(height: 12), OgButton(tr.stop, color: Og.red, onTap: _stop)],
      ],
    );
  }
}

// ---------------------------------------------------- kontakt & schluessel

class ContactPage extends StatefulWidget {
  const ContactPage({super.key, required this.session, required this.peer});
  final Session session;
  final int peer;

  @override
  State<ContactPage> createState() => _ContactPageState();
}

class _ContactPageState extends State<ContactPage> {
  bool compare = false;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final s = widget.session.store, b = s.backend;
    final p = b.contacts[widget.peer];
    final ok = s.verified.contains(p.key);
    final direct = b.nearby.any((n) => n.key == p.key && n.key.isNotEmpty);
    return SubScreen(
      title: tr.pageContact,
      children: [
        Text(
          '${p.handle} · ${p.blocked ? tr.blocked : '${tr.hops(p.hops)}${direct ? ' · ${tr.connected}' : ''}'}',
          style: ogStyle(13, p.blocked ? Og.red : a),
        ),
        const SizedBox(height: 14),
        Text(tr.fpLabel, style: ogStyle(13, Og.text)),
        const SizedBox(height: 5),
        OgLeft([
          Container(
            constraints: const BoxConstraints(minHeight: 34),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: Og.panel,
              border: Border.all(color: Og.frame, width: 1.2),
            ),
            child: Text('[ ${p.fingerprint.toUpperCase()} ]', style: ogStyle(13, Og.text)),
          ),
        ]),
        OgLeft([OgButton(tr.fpCheck, onTap: () => setState(() => compare = !compare))]),
        if (compare) Text(tr.fpCompare(b.contacts.first.fingerprint.toUpperCase()), style: ogStyle(13, Og.amber)),
        const SizedBox(height: 18),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: '${tr.statusLabel} '),
              TextSpan(
                text: ok ? tr.verified : tr.unverified,
                style: TextStyle(color: ok ? a : Og.red),
              ),
            ],
          ),
          style: ogStyle(13, Og.text),
        ),
        if (!ok)
          OgLeft([
            OgButton(
              tr.verifyBtn,
              color: a,
              onTap: () {
                s.setVerified(p.key);
                setState(() => compare = false);
              },
            ),
          ]),
        HatchPanel(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr.cryptoTitle, style: ogStyle(13, Og.text, bold: true)),
              const SizedBox(height: 6),
              Text(tr.cryptoInfo, style: ogStyle(13, Og.text)),
            ],
          ),
        ),
        HatchPanel(
          title: tr.chatBox,
          upper: false,
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
          child: ChatSettings(store: s, peer: p.index, canWrite: !p.blocked, onChanged: () => setState(() {})),
        ),
        const SizedBox(height: 20),
        OgHoldButton(
          tr.wipeChat,
          onHold: () {
            s.clearChat(p.index);
            Shell.open(context, null);
          },
        ),
        OgHoldButton(
          tr.deleteContact,
          onHold: () {
            Shell.open(context, null);
            s.removeContact(p.index);
          },
        ),
        OgHoldButton(
          p.blocked ? tr.unblockContact : tr.blockContact,
          onHold: () {
            s.setBlocked(p.index, !p.blocked);
            setState(() {});
          },
        ),
      ],
    );
  }
}
