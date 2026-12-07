// Suche im WLAN per Bonjour/mDNS (iOS: Bonjour, Android: NSD).
// Dienst: _offgrid._tcp, Name = Werbe-Name des Handys (z. B. og9b6e01).
import 'package:bonsoir/bonsoir.dart';

import 'wlan.dart';

class BonjourDiscovery implements WlanDiscovery {
  static const type = '_offgrid._tcp';

  BonsoirBroadcast? _broadcast;
  BonsoirDiscovery? _discovery;

  @override
  Future<void> start(String name, int port, void Function(String name, String host, int port) found) async {
    final b = BonsoirBroadcast(service: BonsoirService(name: name, type: type, port: port));
    await b.initialize();
    await b.start();
    _broadcast = b;

    final d = BonsoirDiscovery(type: type);
    await d.initialize();
    d.eventStream?.listen((e) {
      switch (e) {
        case BonsoirDiscoveryServiceFoundEvent(:final service):
          if (service.name != name) service.resolve(d.serviceResolver);
        case BonsoirDiscoveryServiceResolvedEvent(:final service):
          final host = service.hostAddress ?? service.hostname;
          if (service.name != name && host != null) found(service.name, host, service.port);
        default:
      }
    });
    await d.start();
    _discovery = d;
  }

  @override
  Future<void> stop() async {
    await _discovery?.stop();
    await _broadcast?.stop();
    _discovery = null;
    _broadcast = null;
  }
}
