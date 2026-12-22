import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:og_ble/og_ble.dart';
import 'package:path_provider/path_provider.dart';

/// Einfacher Schluessel-Wert-Speicher (Profil, Kontakte, Chats, Modus).
abstract class KeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);

  /// Alles loeschen (Schnell-Loeschen im Schutzmodus).
  Future<void> clear();
}

/// Gespeichertes JSON lesen. Ist es unlesbar (Absturz beim Schreiben, voller
/// Speicher), kommt es unter `<key>.broken` beiseite und die App startet mit
/// [fallback], statt gar nicht mehr zu starten.
Future<T> readJson<T>(KeyValueStore kv, String key, T fallback) async {
  final raw = await kv.read(key);
  if (raw == null || raw.isEmpty) return fallback;
  try {
    return jsonDecode(raw) as T;
  } catch (e) {
    debugPrint('$key unlesbar: $e');
    await putAside(kv, key, raw);
    return fallback;
  }
}

/// Unlesbare Daten aufheben (geht mit [KeyValueStore.clear] mit weg).
Future<void> putAside(KeyValueStore kv, String key, String raw) async {
  try {
    await kv.write('$key.broken', raw);
  } catch (e) {
    debugPrint('$key.broken: $e');
  }
}

/// Laesst Schreibzugriffe nur durch, solange er offen ist. Beim Schnell-Loeschen
/// wird er zuerst geschlossen: nichts vom alten Zustand kommt danach zurueck.
class GatedStore implements KeyValueStore {
  GatedStore(this._kv);
  final KeyValueStore _kv;
  bool closed = false;

  @override
  Future<String?> read(String key) async => closed ? null : await _kv.read(key);

  @override
  Future<void> write(String key, String value) async {
    if (!closed) await _kv.write(key, value);
  }

  @override
  Future<void> clear() async {
    if (!closed) await _kv.clear();
  }
}

/// Dateien im App-Verzeichnis. Sie kommen in keine Sicherung: iOS schliesst
/// Application Support nicht von selbst aus (daher [OgStorage.noBackup]),
/// Android regelt es im Manifest.
class FileStore implements KeyValueStore {
  FileStore({Future<Directory> Function()? base}) : _base = base ?? getApplicationSupportDirectory;
  final Future<Directory> Function() _base;
  Directory? _dir;

  /// Alle Zugriffe nacheinander: zwei gleichzeitige Schreibvorgaenge haetten
  /// sonst dieselbe Zwischendatei.
  Future<void> _queue = Future.value();

  Future<T> _next<T>(Future<T> Function() f) {
    final r = _queue.then((_) => f());
    _queue = r.then((_) {}, onError: (Object _) {});
    return r;
  }

  Future<Directory> _d() async {
    if (_dir != null) return _dir!;
    final d = Directory('${(await _base()).path}/offgrid');
    await d.create(recursive: true);
    await OgStorage.noBackup(d.path);
    return _dir = d;
  }

  @override
  Future<String?> read(String key) => _next(() async {
        final f = File('${(await _d()).path}/$key.json');
        // kaputte Zeichen nicht als Fehler: das erkennt [readJson]
        return await f.exists() ? utf8.decode(await f.readAsBytes(), allowMalformed: true) : null;
      });

  @override
  Future<void> clear() => _next(() async {
        final d = await _d();
        _dir = null;
        if (await d.exists()) await d.delete(recursive: true);
      });

  @override
  Future<void> write(String key, String value) => _next(() async {
        final f = File('${(await _d()).path}/$key.json');
        final tmp = File('${f.path}.tmp');
        await tmp.writeAsString(value, flush: true);
        await tmp.rename(f.path);
      });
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

/// Der Schluessel fehlt, aber Kontakte oder Chats sind noch da. Dann keine neue
/// Identitaet anlegen: fuer alle Kontakte waere man sonst ein Fremder.
class IdentityLost implements Exception {
  const IdentityLost();

  @override
  String toString() => 'og.identity.v1: missing';
}

class KeychainSecret implements SecretStore {
  /// iPhone: lesbar, sobald das Handy seit dem Einschalten einmal entsperrt war.
  /// Der Standard ("nur entsperrt") laesst die App scheitern, wenn iOS sie bei
  /// gesperrtem Bildschirm im Hintergrund startet. Verlaesst das Geraet nicht.
  /// Android: bei einem Lesefehler nichts loeschen (Standard waere: alles).
  static const _s = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
    aOptions: AndroidOptions(resetOnError: false),
  );
  static const _k = 'og.identity.v1';

  @override
  Future<List<int>?> read() async {
    final v = await _s.read(key: _k);
    if (v == null || !RegExp(r'^[0-9a-f]{64}$').hasMatch(v)) return null;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) await _upgrade(v);
    return [for (var i = 0; i < 64; i += 2) int.parse(v.substring(i, i + 2), radix: 16)];
  }

  /// Eintraege aelterer Versionen liegen noch unter "nur entsperrt" (das Plugin
  /// findet sie trotzdem); neu schreiben stellt sie um. Misslingt es, bleibt der
  /// Schluessel im Speicher und wird noch einmal geschrieben.
  static Future<void> _upgrade(String v) async {
    for (var i = 0; i < 2; i++) {
      try {
        await _s.write(key: _k, value: v);
        if (await _s.read(key: _k) == v) return;
      } catch (e) {
        debugPrint('schluesselbund: ${e.runtimeType}');
      }
    }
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
