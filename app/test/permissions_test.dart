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

/// Bausteine, die keinen Eintrag brauchen: Dateien und Teilen laufen ueber die
/// Auswahl des Systems.
const _none = ['file_picker', 'share_plus'];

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

  test('iphone: erlaubnis-fragen in allen 6 sprachen', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    final keys = RegExp(r'<key>(NS\w+UsageDescription)</key>').allMatches(plist).map((m) => m.group(1)!).toSet();
    final project = File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();
    final seen = <String>{};
    for (final l in ['en', 'de', 'es', 'fr', 'pt', 'tr']) {
      // ohne Eintrag im Projekt landet die Datei nicht in der App
      expect(project, contains('path = $l.lproj/InfoPlist.strings;'), reason: l);
      final texts = {
        for (final m in RegExp(r'^(\w+) = "([^"]+)";$', multiLine: true).allMatches(File('ios/Runner/$l.lproj/InfoPlist.strings').readAsStringSync())) m.group(1)!: m.group(2)!,
      };
      expect(texts.keys.toSet(), keys, reason: l);
      for (final t in texts.values) {
        expect(t.length, greaterThan(20), reason: l);
        expect(seen.add(t), isTrue, reason: '$l: nicht uebersetzt: $t');
      }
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

  test('teilen und dateien: kein zugriff auf alle dateien des handys', () {
    for (final p in _none) {
      expect(uses(p), isTrue, reason: '$p nicht mehr in pubspec.yaml: hier streichen');
    }
    final m = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(m, isNot(contains('EXTERNAL_STORAGE')));
  });

  test('kontakt-link: offgrid:// oeffnet die app auf beiden systemen', () {
    final m = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(m, contains('<data android:scheme="offgrid"/>'));
    expect(m, contains('android:name="flutter_deeplinking_enabled" android:value="true"'));
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist, matches(RegExp(r'<key>CFBundleURLSchemes</key>\s*<array>\s*<string>offgrid</string>')));
    expect(plist, matches(RegExp(r'<key>FlutterDeepLinkingEnabled</key>\s*<true/>')));
  });

  test('standort teilen darf mit dem handy in der tasche weiterlaufen', () {
    expect(File('ios/Runner/Info.plist').readAsStringSync(), matches(RegExp(r'UIBackgroundModes</key>\s*<array>[^/]*(</string>[^/]*)*<string>location</string>')));
    final m = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(m, contains('android.permission.FOREGROUND_SERVICE_LOCATION'));
  });
}
