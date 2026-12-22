// App weitergeben ohne Internet: ein kleiner Webserver auf dem Handy.
//
//   /                 Startseite (Sprache des Handys): App laden oder im Browser mitmachen
//   /offgrid.apk      die installierte App selbst (nur Android)
//   /guest/           schlanke Notfall-Seite fuer Browser (assets/guest, ~250 kB):
//                     Nachrichten, Notfallbausteine, Notruf, "ich bin in sicherheit", Suche
//   /mesh             WebSocket: Browser-Gaeste haengen sich als Verbindung ans Mesh
//
// Der Browser-Gast hat einen eigenen Schluessel und einen eigenen Kern (og-web als
// WebAssembly, ohne Threads, laeuft auch ueber http); das Handy leitet nur Stuecke
// weiter wie bei jedem anderen Nachbarn.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../map/pack.dart' show MapPack;
import '../backend/phrases.dart';
import '../l10n/strings.dart';

/// Dateien der Gast-Seite (index.html, og_web.js, og_web_bg.wasm).
const guestFiles = ['index.html', 'og_web.js', 'og_web_bg.wasm'];

const _types = {
  'html': 'text/html; charset=utf-8',
  'js': 'text/javascript; charset=utf-8',
  'mjs': 'text/javascript; charset=utf-8',
  'wasm': 'application/wasm',
  'json': 'application/json',
  'css': 'text/css',
  'png': 'image/png',
  'ico': 'image/x-icon',
  'ttf': 'font/ttf',
  'otf': 'font/otf',
};

String _type(String path) => _types[path.split('.').last.toLowerCase()] ?? 'application/octet-stream';

class ShareServer {
  ShareServer({required this.asset, this.apk, this.onGuest, this.port = defaultPort, this.loopback = false});

  /// Gut zu merken und zu tippen: http://192.168.43.1:8080
  static const defaultPort = 8080;

  /// Datei der Gast-Seite laden (null = fehlt in diesem Build).
  final Future<Uint8List?> Function(String name) asset;

  /// Pfad der installierten APK (nur Android, sonst null).
  final Future<String?> Function()? apk;

  /// Ein Browser-Gast hat sich verbunden.
  final void Function(WebSocket ws, String from)? onGuest;

  final int port;

  /// Nur 127.0.0.1 (Tests).
  final bool loopback;

  HttpServer? _server;

  /// Angebotene Kartenpakete: Name -> (Beschreibung, Paket).
  final maps = <String, (Map<String, Object>, MapPack)>{};

  /// gzip-komprimierte Dateien der Gast-Seite (index.html ohne Texte).
  final _gz = <String, Uint8List?>{};
  String? _apkPath;

  /// Zaehler fuer die Anzeige.
  int apkLoads = 0, webLoads = 0, guests = 0;

  int? get boundPort => _server?.port;
  bool get running => _server != null;

  Future<Uint8List?> _file(String name) async {
    if (_gz.containsKey(name)) return _gz[name];
    final raw = await asset(name);
    return _gz[name] = raw == null ? null : Uint8List.fromList(gzip.encode(raw));
  }

  /// Gibt es die Gast-Seite in diesem Build (der WebAssembly-Kern wird beim Bauen erzeugt)?
  Future<bool> get hasWeb async {
    for (final f in guestFiles) {
      if (await _file(f) == null) return false;
    }
    return true;
  }

  Future<String?> get _apk async {
    if (_apkPath != null) return _apkPath;
    final p = await apk?.call();
    if (p != null && File(p).existsSync()) _apkPath = p;
    return _apkPath;
  }

  Future<bool> get hasApk async => await _apk != null;

  /// Adressen zum Oeffnen im Browser, z. B. `http://192.168.43.1:8080/`.
  Future<List<String>> urls() async {
    final p = boundPort;
    if (p == null) return const [];
    if (loopback) return ['http://127.0.0.1:$p/'];
    try {
      final ifs = await NetworkInterface.list(type: InternetAddressType.IPv4);
      return sortAddresses([
        for (final i in ifs)
          for (final a in i.addresses)
            if (!a.isLoopback && !a.isLinkLocal) (i.name, a.address),
      ]).map((a) => 'http://$a${p == 80 ? '' : ':$p'}/').toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> start() async {
    if (_server != null) return;
    final host = loopback ? InternetAddress.loopbackIPv4 : InternetAddress.anyIPv4;
    try {
      _server = await HttpServer.bind(host, port);
    } catch (_) {
      _server = await HttpServer.bind(host, 0);
    }
    _server!.listen((r) => _handle(r).catchError((Object _) {}));
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
  }

  Future<void> _handle(HttpRequest r) async {
    final path = r.uri.path;
    final res = r.response;
    if (path == '/mesh' && WebSocketTransformer.isUpgradeRequest(r)) {
      final ws = await WebSocketTransformer.upgrade(r);
      guests++;
      onGuest?.call(ws, r.connectionInfo?.remoteAddress.address ?? 'browser');
      return;
    }
    if (path == '/' || path == '/index.html') {
      res.headers
        ..contentType = ContentType.html
        ..set(HttpHeaders.cacheControlHeader, 'no-cache');
      res.write(landingPage(hasApk: await hasApk, hasWeb: await hasWeb));
      return res.close();
    }
    if (path == '/offgrid.apk') {
      final p = await _apk;
      if (p == null) return _notFound(res);
      final f = File(p);
      apkLoads++;
      res.headers
        ..set(HttpHeaders.contentTypeHeader, 'application/vnd.android.package-archive')
        ..set('content-disposition', 'attachment; filename="OffGrid.apk"')
        ..contentLength = await f.length();
      await res.addStream(f.openRead());
      return res.close();
    }
    if (path == '/maps.json') {
      res.headers
        ..contentType = ContentType.json
        ..set(HttpHeaders.cacheControlHeader, 'no-cache');
      res.write(jsonEncode([for (final e in maps.entries) {...e.value.$1, 'id': e.key}]));
      return res.close();
    }
    if (path.startsWith('/maps/') && path.endsWith('.ogk')) {
      final m = maps[path.substring(6, path.length - 4)];
      if (m == null) return _notFound(res);
      res.headers
        ..set(HttpHeaders.contentTypeHeader, 'application/octet-stream')
        ..contentLength = m.$2.size;
      await res.addStream(m.$2.stream());
      return res.close();
    }
    if (path == '/guest') {
      res.redirect(Uri.parse('/guest/'), status: HttpStatus.found);
      return;
    }
    if (path.startsWith('/guest/')) {
      var rel = path.substring(7);
      if (rel.isEmpty) rel = 'index.html';
      if (!guestFiles.contains(rel)) return _notFound(res);
      Uint8List? body;
      var gz = false;
      if (rel == 'index.html') {
        // Texte in der Sprache dieses Handys einsetzen
        final raw = await asset(rel);
        if (raw == null) return _notFound(res);
        webLoads++;
        body = utf8.encode(utf8.decode(raw).replaceFirst('<!--OG_STRINGS-->', '<script>window.OG=${guestStrings()}</script>'));
      } else {
        body = await _file(rel);
        if (body == null) return _notFound(res);
        gz = true;
      }
      // fast jeder Browser nimmt gzip; sonst entpacken
      if (gz && !(r.headers.value(HttpHeaders.acceptEncodingHeader) ?? '').contains('gzip')) {
        body = Uint8List.fromList(gzip.decode(body));
        gz = false;
      }
      res.headers
        ..set(HttpHeaders.contentTypeHeader, _type(rel))
        ..set(HttpHeaders.cacheControlHeader, rel == 'index.html' ? 'no-cache' : 'max-age=86400');
      if (gz) res.headers.set(HttpHeaders.contentEncodingHeader, 'gzip');
      res.headers.contentLength = body.length;
      res.add(body);
      return res.close();
    }
    return _notFound(res);
  }

  Future<void> _notFound(HttpResponse res) {
    res.statusCode = HttpStatus.notFound;
    res.write('404');
    return res.close();
  }
}

/// Mobilfunk und VPN weg (dort kommt niemand hin), WLAN/Hotspot zuerst;
/// das Handy mit dem Hotspot ist meist die `.1` im Netz.
List<String> sortAddresses(List<(String, String)> all) {
  final mobile = RegExp(r'^(rmnet|ccmni|pdp|v4-|tun|ppp|dummy|clat|ipsec|wwan)');
  int rank((String, String) a) {
    final (name, ip) = a;
    var r = 0;
    if (RegExp(r'^(ap|swlan|softap|wlan|en|eth|bridge)').hasMatch(name)) r -= 2;
    if (ip.endsWith('.1')) r -= 1;
    return r;
  }

  final ok = all.where((a) => !mobile.hasMatch(a.$1)).toList()..sort((a, b) => rank(a).compareTo(rank(b)));
  return [for (final a in ok) a.$2];
}

String _esc(String s) => const HtmlEscape().convert(s);

/// Startseite in der Sprache des Handys, das weitergibt.
String landingPage({required bool hasApk, required bool hasWeb}) {
  final b = StringBuffer()
    ..write('<!doctype html><html lang="${tr.lang.name}"><head><meta charset="utf-8">'
        '<meta name="viewport" content="width=device-width,initial-scale=1">'
        '<title>OffGrid</title><style>'
        'body{background:#050605;color:#d8dce6;font:15px/1.5 ui-monospace,Menlo,Consolas,monospace;margin:0;padding:24px;max-width:560px}'
        'h1{color:#39ff88;font-size:22px;margin:0 0 4px}p{color:#9aa59c;margin:6px 0 14px}'
        'a.b{display:block;border:1px solid #39ff88;color:#39ff88;padding:14px;text-decoration:none;text-align:center;margin:8px 0}'
        'a.b.f{background:#39ff88;color:#050605;font-weight:bold}small{color:#7d8a80}'
        '</style></head><body>')
    ..write('<h1>OffGrid</h1><p>${_esc(tr.webIntro)}</p>');
  if (hasApk) {
    b.write('<a class="b f" href="/offgrid.apk">${_esc(tr.webGetApk)}</a><small>${_esc(tr.webApkHint)}</small>');
  }
  if (hasWeb) {
    b.write('<a class="b${hasApk ? '' : ' f'}" href="/guest/">${_esc(tr.webOpenBrowser)}</a>'
        '<small>${_esc(tr.webBrowserHint)}</small>');
  }
  if (!hasApk && !hasWeb) b.write('<p>${_esc(tr.webNothing)}</p>');
  b.write('</body></html>');
  return b.toString();
}

/// Texte fuer die Gast-Seite (JSON, `%s` = Platzhalter), in der Sprache des Handys.
String guestStrings() {
  // Zahlen-Platzhalter ueber einen Merker, damit die Uebersetzungen nur einmal existieren
  String n(String Function(int) f) => f(987654).replaceAll('987654', '%s');
  String s1(String Function(String) f) => f('\u0000').replaceAll('\u0000', '%s');
  return jsonEncode({
    'lang': tr.lang.name,
    'title': tr.guestTitle,
    'intro': tr.guestIntro,
    'yourName': tr.guestYourName,
    'start': tr.guestStart,
    'connecting': tr.guestConnecting,
    'connected': s1(tr.guestConnected),
    'lost': tr.guestLost,
    'waiting': tr.guestWaiting,
    'chatWith': s1(tr.guestChatWith),
    'write': tr.guestWrite,
    'send': '[ ${tr.send} ]',
    'tabChat': tr.guestTabChat,
    'tabSos': tr.notfallTabs[0],
    'tabSafe': tr.notfallTabs[1],
    'tabSeek': tr.seekTag,
    'phrasesTitle': tr.phrasesTitle,
    'cats': tr.phraseCats,
    'catalog': [for (final d in phraseCatalog) [d.code, d.cat.index, d.def]],
    'phrases': {for (final e in tr.phrases.entries) '${e.key}': e.value},
    'sosTitle': tr.sosTitle,
    'noGps': tr.guestNoGps,
    'sosCodes': tr.sosCodes,
    'sosIdle': tr.guestSosIdle,
    'sosArmed': tr.guestSosArmed,
    'sosInNet': n(tr.sosInNet),
    'positionUnknown': tr.positionUnknown,
    'safeTitle': tr.safeTitle,
    'safeInfo': tr.safeInfo,
    'safeStatus': tr.safeStatus,
    'safePeople': tr.safePeople,
    'people0': tr.safePeopleN(0),
    'people1': tr.safePeopleN(1),
    'peopleN': n(tr.safePeopleN),
    'safeName': tr.safeName,
    'safeSend': tr.safeSend,
    'safeSent': s1(tr.safeSent),
    'seekHint': tr.seekHint,
    'seekSend': tr.seekSend,
    'seekSent': s1(tr.seekSent),
    'seekTooShort': tr.seekTooShort,
    'safeInNet': n(tr.safeInNet),
    'seekingYou': s1(tr.seekingYou),
    'seekingYouAct': tr.seekingYouAct,
  }).replaceAll('</', '<\\/');
}
