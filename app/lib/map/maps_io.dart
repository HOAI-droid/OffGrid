// Handy: Pakete als Dateien, Kacheln von OpenFreeMap.
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:og_ble/og_ble.dart';
import 'package:path_provider/path_provider.dart';

import 'find.dart';
import 'maps.dart';
import 'pack.dart';

PackStore? packStore() => FilePackStore();
TileSource? tileSource() => OpenFreeMap();

class FilePackStore implements PackStore {
  Directory? _dir;

  Future<Directory> _d() async {
    if (_dir != null) return _dir!;
    final base = await getApplicationSupportDirectory();
    final d = Directory('${base.path}/offgrid-maps');
    await d.create(recursive: true);
    await OgStorage.noBackup(d.path);
    return _dir = d;
  }

  Future<File> _f(String name) async => File('${(await _d()).path}/$name');

  @override
  Future<List<String>> list() async {
    final out = <String>[];
    await for (final e in (await _d()).list()) {
      if (e is! File) continue;
      final n = e.uri.pathSegments.last;
      // Reste einer abgebrochenen Uebernahme
      if (n.endsWith('.tmp') || n.startsWith('eingang-') || n.startsWith('fertig-')) {
        await e.delete();
      } else if (n.endsWith('.ogk')) {
        out.add(n.substring(0, n.length - 4));
      }
    }
    return out;
  }

  @override
  Future<PackReader?> open(String id) async => _reader(await _f('$id.ogk'));

  Future<PackReader?> _reader(File f) async => await f.exists() ? FileReader(await f.open(), f.path) : null;

  @override
  Future<void> write(String id, Stream<List<int>> bytes) async {
    final f = await _f('$id.ogk');
    final tmp = File('${f.path}.tmp');
    final out = await tmp.open(mode: FileMode.write);
    try {
      await for (final c in bytes) {
        await out.writeFrom(c);
      }
      await out.flush();
    } finally {
      await out.close();
    }
    await tmp.rename(f.path);
  }

  @override
  Future<void> rename(String from, String to) async => (await _f('$from.ogk')).rename((await _f('$to.ogk')).path);

  @override
  Future<void> delete(String id) async {
    final f = await _f('$id.ogk');
    if (await f.exists()) await f.delete();
  }

  @override
  Future<void> appendPart(String id, Uint8List record) async =>
      (await _f('$id.part')).writeAsBytes(record, mode: FileMode.append, flush: true);

  @override
  Future<PackReader?> openPart(String id) async => _reader(await _f('$id.part'));

  @override
  Future<void> truncatePart(String id, int length) async {
    final f = await (await _f('$id.part')).open(mode: FileMode.append);
    try {
      await f.truncate(length);
    } finally {
      await f.close();
    }
  }

  @override
  Future<void> deletePart(String id) async {
    final f = await _f('$id.part');
    if (await f.exists()) await f.delete();
  }
}

/// Liest einzelne Stuecke aus der Datei; das Paket bleibt auf dem Speicher.
class FileReader implements PackReader {
  FileReader(this._f, this.path) : length = _f.lengthSync();
  final RandomAccessFile _f;
  @override
  final String path;
  bool _closed = false;
  @override
  final int length;

  @override
  Uint8List range(int off, int len) {
    if (off < 0 || off + len > length) throw RangeError('kartenpaket');
    _f.setPositionSync(off);
    return _f.readSync(len);
  }

  @override
  void close() {
    if (_closed) return;
    _closed = true;
    _f.closeSync();
  }
}

/// Umwandeln neben der Oberflaeche: sonst ruckelt die App beim Laden.
Future<Uint8List> convertAside(Uint8List raw, int zoom) => Isolate.run(() => convertTile(raw, zoom));

/// Ein ganzes Paket nach Orten durchsehen, neben der Oberflaeche und mit
/// eigenem Zugriff auf die Datei.
Future<List<Spot>> indexAside(String path, bool streets) => Isolate.run(() {
      final r = FileReader(File(path).openSync(), path);
      try {
        return indexPack(MapPack.open(r), streets: streets);
      } finally {
        r.close();
      }
    });

/// https://openfreemap.org – frei, ohne Konto. Kartenstand aus der TileJSON.
class OpenFreeMap implements TileSource {
  static const _base = 'https://tiles.openfreemap.org/planet';
  final _http = HttpClient()
    ..userAgent = 'OffGrid'
    ..connectionTimeout = const Duration(seconds: 15);
  String _template = '';

  @override
  Future<String> version() async {
    final j = jsonDecode(utf8.decode(await _get(_base))) as Map<String, dynamic>;
    _template = (j['tiles'] as List).first as String;
    final m = RegExp(r'/planet/([^/]+)/').firstMatch(_template);
    return m?.group(1) ?? '';
  }

  @override
  Future<Uint8List> fetch(String version, int z, int x, int y) async {
    final t = _template.isNotEmpty && _template.contains(version) ? _template : '$_base/$version/{z}/{x}/{y}.pbf';
    return _get(t.replaceAll('{z}', '$z').replaceAll('{x}', '$x').replaceAll('{y}', '$y'), allowEmpty: true);
  }

  Future<Uint8List> _get(String url, {bool allowEmpty = false}) async {
    final req = await _http.getUrl(Uri.parse(url));
    final res = await req.close().timeout(const Duration(seconds: 30));
    final b = BytesBuilder(copy: false);
    await for (final c in res.timeout(const Duration(seconds: 30))) {
      b.add(c);
    }
    if (res.statusCode == 204 || res.statusCode == 404 && allowEmpty) return Uint8List(0);
    if (res.statusCode != 200) throw HttpException('http ${res.statusCode}', uri: Uri.parse(url));
    return b.toBytes();
  }
}

/// Einfaches GET im lokalen Netz (Karten von einem anderen Handy).
Stream<List<int>> httpStream(String url) async* {
  final c = HttpClient()..connectionTimeout = const Duration(seconds: 4);
  try {
    final req = await c.getUrl(Uri.parse(url));
    final res = await req.close().timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) throw HttpException('http ${res.statusCode}');
    yield* res.timeout(const Duration(seconds: 30));
  } finally {
    c.close(force: true);
  }
}

Future<Uint8List> httpGet(String url) async {
  final b = BytesBuilder(copy: false);
  await for (final x in httpStream(url)) {
    b.add(x);
  }
  return b.toBytes();
}
