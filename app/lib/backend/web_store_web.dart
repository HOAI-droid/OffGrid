import 'package:web/web.dart' as web;

import 'storage.dart';

/// Schluessel-Wert-Speicher im localStorage des Browsers (Praefix `og.`).
class WebStore implements KeyValueStore {
  @override
  Future<String?> read(String key) async => web.window.localStorage.getItem('og.$key');

  @override
  Future<void> write(String key, String value) async => web.window.localStorage.setItem('og.$key', value);

  @override
  Future<void> remove(String key) async => web.window.localStorage.removeItem('og.$key');

  @override
  Future<void> clear() async {
    final ls = web.window.localStorage;
    final keys = [for (var i = 0; i < ls.length; i++) ls.key(i)].whereType<String>().where((k) => k.startsWith('og.')).toList();
    for (final k in keys) {
      ls.removeItem(k);
    }
  }
}
