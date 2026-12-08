import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

/// Einfacher Schluessel-Wert-Speicher (Profil, Kontakte, Chats, Modus).
abstract class KeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);

  /// Alles loeschen (Schnell-Loeschen im Schutzmodus).
  Future<void> clear();
}

/// Dateien im App-Verzeichnis (nicht in iCloud gesichert: Application Support).
class FileStore implements KeyValueStore {
  Directory? _dir;

  Future<Directory> _d() async {
    if (_dir != null) return _dir!;
    final base = await getApplicationSupportDirectory();
    final d = Directory('${base.path}/offgrid');
    await d.create(recursive: true);
    return _dir = d;
  }

  @override
  Future<String?> read(String key) async {
    final f = File('${(await _d()).path}/$key.json');
    return await f.exists() ? f.readAsString() : null;
  }

  @override
  Future<void> clear() async {
    final d = await _d();
    if (await d.exists()) await d.delete(recursive: true);
    _dir = null;
  }

  @override
  Future<void> write(String key, String value) async {
    final f = File('${(await _d()).path}/$key.json');
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(value, flush: true);
    await tmp.rename(f.path);
  }
}

/// Im Speicher, fuer Tests.
class MemStore implements KeyValueStore {
  final data = <String, String>{};

  @override
  Future<String?> read(String key) async => data[key];

  @override
  Future<void> write(String key, String value) async => data[key] = value;

  @override
  Future<void> clear() async => data.clear();
}

/// Der geheime Schluessel liegt im Schluesselbund (iOS Keychain / Android Keystore).
abstract class SecretStore {
  Future<List<int>?> read();
  Future<void> write(List<int> secret);
  Future<void> clear();
}

class KeychainSecret implements SecretStore {
  static const _s = FlutterSecureStorage();
  static const _k = 'og.identity.v1';

  @override
  Future<List<int>?> read() async {
    final v = await _s.read(key: _k);
    if (v == null || v.length != 64) return null;
    return [for (var i = 0; i < 64; i += 2) int.parse(v.substring(i, i + 2), radix: 16)];
  }

  @override
  Future<void> write(List<int> secret) =>
      _s.write(key: _k, value: secret.map((b) => b.toRadixString(16).padLeft(2, '0')).join());

  @override
  Future<void> clear() => _s.delete(key: _k);
}

class MemSecret implements SecretStore {
  List<int>? v;

  @override
  Future<List<int>?> read() async => v;

  @override
  Future<void> write(List<int> secret) async => v = secret;

  @override
  Future<void> clear() async => v = null;
}
