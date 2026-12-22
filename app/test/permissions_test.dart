// iOS beendet eine App sofort, wenn sie auf etwas zugreift, ohne den Grund dafuer
// in Info.plist zu nennen (so ist sie im Dezember 2026 beim ersten Start mit
// Bluetooth abgestuerzt). Fehlt ein Text, soll das hier auffallen und nicht erst
// auf dem Handy. Dasselbe fuer die Rechte unter Android.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Baustein in pubspec.yaml -> was er auf dem iPhone braucht.
const _ios = {
  'og_ble': ['NSBluetoothAlwaysUsageDescription', 'NSLocalNetworkUsageDescription'],
  'geolocator': ['NSLocationWhenInUseUsageDescription'],
  'image_picker': ['NSCameraUsageDescription', 'NSPhotoLibraryUsageDescription'],
  'record': ['NSMicrophoneUsageDescription'],
  'sensors_plus': ['NSMotionUsageDescription'],
  'bonsoir': ['NSLocalNetworkUsageDescription'],
};

const _android = {
  'og_ble': ['BLUETOOTH_SCAN', 'BLUETOOTH_CONNECT', 'BLUETOOTH_ADVERTISE', 'NEARBY_WIFI_DEVICES'],
  'geolocator': ['ACCESS_FINE_LOCATION'],
  'record': ['RECORD_AUDIO'],
  'web_socket_channel': ['INTERNET'],
};

void main() {
  final pub = File('pubspec.yaml').readAsStringSync();
  bool uses(String p) => RegExp('^  $p:', multiLine: true).hasMatch(pub);

  test('iphone: jeder zugriff hat einen text in Info.plist', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    for (final MapEntry(key: p, value: keys) in _ios.entries) {
      expect(uses(p), isTrue, reason: '$p nicht mehr in pubspec.yaml: hier streichen');
      for (final k in keys) {
        final text = RegExp('<key>$k</key>\\s*<string>([^<]*)</string>').firstMatch(plist)?.group(1) ?? '';
        expect(text.trim().length, greaterThan(20), reason: '$k fehlt oder ist leer (fuer $p)');
      }
    }
    // Suche im WLAN: ohne diese Eintraege findet iOS nichts
    for (final s in ['_offgrid._tcp', '_offgrid-mesh._tcp', '_offgrid-mesh._udp']) {
      expect(plist, contains('<string>$s</string>'));
    }
  });

  test('android: rechte im manifest', () {
    final m = [
      'android/app/src/main/AndroidManifest.xml',
      'packages/og_ble/android/src/main/AndroidManifest.xml',
    ].map((f) => File(f).readAsStringSync()).join();
    for (final MapEntry(key: p, value: keys) in _android.entries) {
      expect(uses(p), isTrue, reason: '$p nicht mehr in pubspec.yaml: hier streichen');
      for (final k in keys) {
        expect(m, contains('android.permission.$k"'), reason: '$k fehlt (fuer $p)');
      }
    }
  });
}
