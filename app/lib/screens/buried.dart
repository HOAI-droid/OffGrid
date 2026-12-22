import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../backend/backend.dart';
import '../backend/device.dart';
import '../l10n/strings.dart';
import 'shell.dart' show OgHeader, HeaderStyle;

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
    final left = b.left;
    final bat = left == null ? tr.buriedNoBattery : tr.buriedBattery(b.level!, tr.duration(left.inHours ~/ 24, left.inHours % 24));
    return ColoredBox(
      color: const Color(0xFF000000),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OgHeader(tr.buriedTitle, style: HeaderStyle.big, color: Og.red),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(OgSp.lg, 33, OgSp.lg, 14),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              constraints: const BoxConstraints(minHeight: 60),
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                color: Og.redBg,
                                border: Border.all(color: Og.red, width: 1.4),
                              ),
                              alignment: Alignment.center,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '!! ${ogUpper(tr.buriedActive)} !!',
                                  style: ogHead(Og.red).copyWith(fontSize: 23, fontWeight: FontWeight.w400),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(tr.buriedBeacon, style: ogStyle(13, Og.mid)),
                            const SizedBox(height: 26),
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: '${ogUpper(tr.buriedCall)} ',
                                    style: const TextStyle(color: Og.text),
                                  ),
                                  TextSpan(text: tr.buriedCallInfo(b.sent, hhmm(b.next))),
                                ],
                              ),
                              style: ogStyle(13, Og.mid),
                            ),
                            HatchPanel(
                              title: tr.buriedEnergy,
                              decode: false,
                              top: 26,
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 15),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(bat, style: ogStyle(13, Og.text)),
                                  const SizedBox(height: 6),
                                  Text(tr.buriedEco, style: ogStyle(13, Og.mid)),
                                ],
                              ),
                            ),
                            const SizedBox(height: 32),
                            Text(ogUpper(tr.tipsTitle), style: ogStyle(13, Og.text)),
                            const SizedBox(height: 5),
                            for (final t in tr.buriedTips)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: OgBullet(t, color: Og.mid),
                              ),
                          ],
                        ),
                        Column(
                          children: [
                            const SizedBox(height: 20),
                            OgButton(tr.buriedSendNow, color: Og.red, outline: true, onTap: s.buriedSendNow),
                            OgHoldButton(tr.buriedStop, plain: true, onHold: s.stopBuried),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
