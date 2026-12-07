// Android-Teil von "app weitergeben" (MainActivity.kt): Pfad der eigenen APK und
// ein eigenes WLAN ohne Internet (LocalOnlyHotspot). Auf iOS gibt es beides nicht.
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class ShareNative {
  static const _m = MethodChannel('offgrid/share');

  static bool get android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<String?> apkPath() async {
    if (!android) return null;
    try {
      return await _m.invokeMethod<String>('apkPath');
    } catch (_) {
      return null;
    }
  }

  /// Eigenes WLAN starten: (name, passwort). Wirft bei Fehler (z. B. fehlende Erlaubnis).
  static Future<({String ssid, String password})> startHotspot() async {
    final r = await _m.invokeMapMethod<String, String?>('hotspotStart');
    return (ssid: r?['ssid'] ?? '', password: r?['password'] ?? '');
  }

  static Future<void> stopHotspot() async {
    if (android) await _m.invokeMethod<void>('hotspotStop');
  }
}

/// Inhalt eines WLAN-QR-Codes (Handy-Kameras verbinden damit direkt).
String wifiQr(String ssid, String password) {
  String e(String s) => s.replaceAllMapped(RegExp(r'[\;,:"]'), (m) => '\\${m[0]}');
  return 'WIFI:T:WPA;S:${e(ssid)};P:${e(password)};;';
}
