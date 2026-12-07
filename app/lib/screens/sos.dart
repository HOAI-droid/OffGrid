import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../backend/device.dart';
import 'attach_ui.dart';
import '../l10n/strings.dart';

/// Ohne GPS wird mit dieser Genauigkeit gesendet; Empfaenger zeigen "position unbekannt".
const sosNoFixAcc = 10000.0;

/// Notruf: lange druecken, damit es nicht aus Versehen ausloest.
/// Darunter: alle Notrufe im Netz mit Entfernung und Richtung.
class SosScreen extends StatefulWidget {
  const SosScreen({super.key, required this.store, required this.device, required this.onCancel});
  final ChatStore store;
  final Device device;
  final VoidCallback onCancel;

  @override
  State<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends State<SosScreen> {
  int code = 0;
  bool busy = false;
  String? note;

  @override
  void initState() {
    super.initState();
    for (final s in widget.store.sos) {
      s.seen = true;
    }
  }

  Future<void> _send() async {
    if (busy) return;
    setState(() {
      busy = true;
      note = tr.searchingGps;
    });
    final f = await widget.device.locate();
    if (f != null) widget.store.here = (lat: f.lat, lon: f.lon, acc: f.accM);
    widget.store.sendSos(f?.lat ?? 0, f?.lon ?? 0, f?.accM ?? sosNoFixAcc, code);
    if (!mounted) return;
    setState(() {
      busy = false;
      note = f == null
          ? tr.sentNoPos
          : tr.sentPos(formatDistance(f.accM));
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final alerts = s.sos.reversed.toList();
    final sent = s.sos.any((a) => a.mine);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecodeText(tr.sosTitle, style: ogStyle(18, Og.red, bold: true)),
            const SizedBox(height: 6),
            Text(tr.sosInfo,
                style: ogStyle(11, Og.mid)),
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (var i = 0; i < tr.sosCodes.length; i++)
                SizedBox(
                  width: (MediaQuery.sizeOf(context).width - 32 - 12) / 3,
                  child: OgButton(tr.sosCodes[i], color: Og.red, filled: code == i, minHeight: 34, fontSize: 11,
                      onTap: () => setState(() => code = i)),
                ),
            ]),
            const SizedBox(height: 14),
            Center(
              child: Semantics(
                button: true,
                label: tr.sosSendSem,
                child: GestureDetector(
                  onLongPress: _send,
                  child: Frames(builder: (context, f) {
                    final r = sent ? 1.0 : .55 + .45 * ((f % 10) / 10);
                    return Container(
                      width: 170,
                      height: 170,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Og.red.o(r), width: 2),
                        color: sent ? Og.red : Og.red.o(.08),
                      ),
                      child: Text(busy ? '...' : sent ? tr.sosSent : tr.sosIdle,
                          textAlign: TextAlign.center, style: ogStyle(15, sent ? Og.bg : Og.red, bold: true)),
                    );
                  }),
                ),
              ),
            ),
            if (note != null) ...[
              const SizedBox(height: 8),
              Text(note!, textAlign: TextAlign.center, style: ogStyle(11, Og.amber)),
            ],
            const SizedBox(height: 10),
            Text(tr.sosInNet(alerts.length), style: ogStyle(11, Og.dim)),
            Expanded(
              child: ListView(children: [
                if (alerts.isEmpty) Text(tr.none, style: ogStyle(12, Og.faint)),
                for (final al in alerts) SosTile(alert: al, store: s),
              ]),
            ),
            OgButton(tr.backBtn, onTap: widget.onCancel, color: Og.red),
          ],
        ),
      ),
    );
  }
}

String sosWho(SosAlert al, ChatStore s) => al.mine
    ? tr.you
    : al.peer > 0
        ? s.backend.contacts[al.peer].handle
        : '${tr.unknown}#${al.attach.key.length >= 4 ? al.attach.key.substring(0, 4) : '????'}';

/// "1,2 km so von dir" bzw. "position unbekannt".
String sosWhere(SosAlert al, ChatStore s) {
  final x = al.attach;
  if (x.accM >= sosNoFixAcc * .9) return tr.positionUnknown;
  final d = distanceFrom(s, x.lat, x.lon);
  return d.isEmpty ? '${x.lat.toStringAsFixed(5)}, ${x.lon.toStringAsFixed(5)}' : d;
}

class SosTile extends StatelessWidget {
  const SosTile({super.key, required this.alert, required this.store});
  final SosAlert alert;
  final ChatStore store;

  @override
  Widget build(BuildContext context) {
    final x = alert.attach;
    final what = tr.sosCodes[x.num.clamp(0, tr.sosCodes.length - 1)];
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(border: Border.all(color: Og.red.o(alert.mine ? .3 : .7))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('!! ${sosWho(alert, store)} · $what', style: ogStyle(13, Og.red, bold: true)),
        Text(sosWhere(alert, store), style: ogStyle(12, Og.text)),
        Text(
            '${hhmm(alert.at)} · ${inMinutes(alert.at, store.clock())}'
            '${alert.mine ? '' : ' · ${tr.hops(alert.hops)}'} · ±${formatDistance(x.accM)}',
            style: ogStyle(10, Og.dim)),
      ]),
    );
  }
}
