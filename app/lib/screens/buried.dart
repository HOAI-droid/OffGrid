import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../backend/device.dart';
import '../l10n/strings.dart';
import 'shell.dart' show OgHeader;

/// Verschuettet-Modus: fast schwarzer Bildschirm ohne Animationen (OLED
/// verbraucht fuer Schwarz kaum Strom), nur das Noetigste in gedaempften
/// Farben. Notruf-Wiederholung und Bluetooth-Kennzeichen laufen im
/// [ChatStore]; hier wird nur der Akku gelegentlich abgefragt.
class BuriedScreen extends StatefulWidget {
  const BuriedScreen({super.key, required this.store, required this.device});
  final ChatStore store;
  final Device device;

  /// Akku-Abfrage seltener als alles andere: jede Abfrage weckt das Handy.
  static const batteryEvery = Duration(minutes: 5);

  @override
  State<BuriedScreen> createState() => _BuriedScreenState();
}

class _BuriedScreenState extends State<BuriedScreen> {
  Timer? _bat;

  @override
  void initState() {
    super.initState();
    _bat = Timer.periodic(BuriedScreen.batteryEvery, (_) => _battery());
  }

  Future<void> _battery() async {
    final b = (await widget.device.sensors()).battery;
    if (b != null && mounted) widget.store.buriedBattery(b);
  }

  @override
  void dispose() {
    _bat?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final b = s.buried;
    if (b == null) return const SizedBox();
    const red = Color(0xFF8A2A2A), dim = Color(0xFF5A5A5A), text = Color(0xFF8C8C8C);
    final left = b.left;
    final bat = left == null
        ? tr.buriedNoBattery
        : tr.buriedBattery(b.level!, tr.duration(left.inHours ~/ 24, left.inHours % 24), b.measuredDrain != null);
    return ColoredBox(
      color: const Color(0xFF000000),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OgHeader('> ${tr.buriedTitle}', color: red),
          Expanded(
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                      decoration: BoxDecoration(
                        color: red.o(.12),
                        border: Border.all(color: red, width: 1.5),
                      ),
                      alignment: Alignment.center,
                      child: Text('!! ${ogUpper(tr.buriedTitle)} !!', style: ogStyle(14, red, bold: true)),
                    ),
                    const SizedBox(height: 12),
                    Text(tr.buriedBeacon, style: ogStyle(12, text)),
                    const SizedBox(height: 6),
                    Text(tr.buriedSent(b.sent, b.last == null ? '--:--' : hhmm(b.last!)), style: ogStyle(12, text)),
                    Text(tr.buriedNext(hhmm(b.next)), style: ogStyle(12, dim)),
                    const SizedBox(height: 10),
                    HatchPanel(
                      title: tr.enduranceTitle,
                      decode: false,
                      variant: OgBox.neutral,
                      child: Text(bat, style: ogStyle(12, text)),
                    ),
                    const SizedBox(height: 12),
                    for (final t in tr.buriedTips)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text('- $t', style: ogStyle(11, dim)),
                      ),
                    const Spacer(),
                    OgButton(tr.buriedSendNow, color: red, minHeight: 40, onTap: s.buriedSendNow),
                    const SizedBox(height: 10),
                    Semantics(
                      button: true,
                      label: tr.buriedStop,
                      child: GestureDetector(
                        onLongPress: s.stopBuried,
                        child: OgButton(tr.buriedStop, color: dim, minHeight: 40, onTap: () {}),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
