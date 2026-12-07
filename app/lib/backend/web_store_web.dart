import 'package:web/web.dart' as web;

import 'storage.dart';

/// Schluessel-Wert-Speicher im localStorage des Browsers (Praefix `og.`).
class WebStore implements KeyValueStore {
  @override
  Future<String?> read(String key) async => web.window.localStorage.getItem('og.$key');

  @override
  Future<void> write(String key, String value) async => web.window.localStorage.setItem('og.$key', value);
}
