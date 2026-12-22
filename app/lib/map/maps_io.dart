// Handy: Pakete als Dateien, Kacheln von OpenFreeMap.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:og_ble/og_ble.dart';
import 'package:path_provider/path_provider.dart';

import 'maps.dart';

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
  Future<List<String>> list() async => [
        await for (final e in (await _d()).list())
          if (e is File && e.path.endsWith('.ogk')) e.uri.pathSegments.last.replaceAll('.ogk', '')
      ];

  @override
  Future<Uint8List?> read(String id) async {
    final f = await _f('$id.ogk');
    return await f.exists() ? f.readAsBytes() : null;
  }

  @override
  Future<void> write(String id, Uint8List bytes) async {
    final f = await _f('$id.ogk');
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    await tmp.rename(f.path);
  }

  @override
  Future<void> delete(String id) async {
    final f = await _f('$id.ogk');
    if (await f.exists()) await f.delete();
  }

  @override
  Future<void> appendPart(String id, Uint8List record) async =>
      (await _f('$id.part')).writeAsBytes(record, mode: FileMode.append, flush: true);

  @override
  Future<Uint8List?> readPart(String id) async {
    final f = await _f('$id.part');
    return await f.exists() ? f.readAsBytes() : null;
  }

  @override
  Future<void> deletePart(String id) async {
    final f = await _f('$id.part');
    if (await f.exists()) await f.delete();
  }
}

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
Future<Uint8List> httpGet(String url) async {
  final c = HttpClient()..connectionTimeout = const Duration(seconds: 4);
  try {
    final req = await c.getUrl(Uri.parse(url));
    final res = await req.close().timeout(const Duration(seconds: 10));
    final b = BytesBuilder(copy: false);
    await for (final x in res.timeout(const Duration(seconds: 30))) {
      b.add(x);
    }
    if (res.statusCode != 200) throw HttpException('http ${res.statusCode}');
    return b.toBytes();
  } finally {
    c.close(force: true);
  }
}
