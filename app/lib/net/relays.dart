import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

/// Oeffentliche Nostr-Relays fuer den Internet-Weg (Punkt 14b). Mehrere
/// zugleich: faellt einer aus, tragen die anderen.
const defaultRelays = [
  'wss://relay.damus.io',
  'wss://nos.lol',
  'wss://nostr.mom',
  'wss://offchain.pub',
  'wss://relay.primal.net',
];

/// Ereignis-Art der OffGrid-Rahmen (wie im Rust-Teil `nostr::KIND`).
const ogKind = 7368;

/// Eine Websocket-Verbindung zu einem Relay (im Test nachgebaut).
abstract class RelaySocket {
  Stream<String> get messages;
  void send(String text);
  Future<void> close();
}

typedef RelayConnect = Future<RelaySocket> Function(String url);

class _WsSocket implements RelaySocket {
  _WsSocket(this.ch);
  final WebSocketChannel ch;
  @override
  Stream<String> get messages => ch.stream.map((m) => m is String ? m : utf8.decode(m as List<int>));
  @override
  void send(String text) => ch.sink.add(text);
  @override
  Future<void> close() async => ch.sink.close();
}

Future<RelaySocket> wsConnect(String url) async {
  final ch = WebSocketChannel.connect(Uri.parse(url));
  await ch.ready.timeout(const Duration(seconds: 15));
  return _WsSocket(ch);
}

enum RelayState { off, connecting, up, failed }

/// Art der Internetverbindung des Handys.
enum NetLink { none, wifi, mobile }

class _Relay {
  _Relay(this.url);
  final String url;
  RelayState state = RelayState.off;
  RelaySocket? sock;
  StreamSubscription<String>? sub;
  Timer? retry;
  int fails = 0;
}

/// Verbindet sich mit mehreren Relays, haelt die Verbindungen (mit
/// wachsender Pause bei Fehlern), sendet Ereignisse an alle und meldet
/// eingehende OffGrid-Ereignisse einmal (auch wenn mehrere Relays sie haben).
class RelayPool {
  RelayPool(List<String> urls, {RelayConnect? connect}) : _connect = connect ?? wsConnect {
    _relays = [for (final u in urls) _Relay(u)];
  }

  final RelayConnect _connect;
  late final List<_Relay> _relays;
  bool _running = false;

  /// Eingehend: Inhalt (base64), Antwort-Marke, Zeit (s).
  void Function(String content, String reply, int createdS)? onEvent;

  /// Anzahl verbundener Relays hat sich geaendert.
  void Function()? onChange;

  /// Protokoll (Hinweise der Relays, Fehler).
  void Function(String line)? onLog;

  List<String> _tags = const [];
  List<String> _fresh = const [];
  int _freshSince = 0;
  int _since = 0;
  final _seen = <String>{};
  final _seenOrder = <String>[];

  /// Gesendet, waehrend kein Relay da war: beim naechsten Verbinden nachreichen.
  final _queue = <String>[];
  static const queueMax = 200;

  int get up => _relays.where((r) => r.state == RelayState.up).length;
  int get total => _relays.length;
  bool get running => _running;
  List<(String, RelayState)> get relays => [for (final r in _relays) (r.url, r.state)];

  void start() {
    if (_running) return;
    _running = true;
    for (final r in _relays) {
      unawaited(_open(r));
    }
  }

  Future<void> stop() async {
    _running = false;
    for (final r in _relays) {
      r.retry?.cancel();
      await r.sub?.cancel();
      await r.sock?.close();
      r
        ..sock = null
        ..sub = null
        ..state = RelayState.off;
    }
    _queue.clear();
    onChange?.call();
  }

  /// Netz ist (wieder) da: abgebrochene Relays sofort neu versuchen statt
  /// die Pause abzuwarten.
  void kick() {
    if (!_running) return;
    for (final r in _relays) {
      if (r.state != RelayState.failed) continue;
      r.retry?.cancel();
      r.fails = 0;
      unawaited(_open(r));
    }
  }

  /// Abo setzen bzw. ersetzen: Ereignisse mit diesen Marken ab [sinceS].
  /// [freshS]: so weit zurueck fuer Marken, die vorher nicht dabei waren.
  void subscribe(List<String> tags, int sinceS, [int? freshS]) {
    if (_listEq(tags, _tags) && sinceS >= _since) return;
    final had = _tags.toSet();
    _fresh = freshS == null || freshS >= sinceS ? const [] : [for (final t in tags) if (!had.contains(t)) t];
    _freshSince = freshS ?? sinceS;
    _tags = List.of(tags);
    _since = sinceS;
    for (final r in _relays) {
      if (r.state == RelayState.up) _req(r);
    }
  }

  /// Fertiges `["EVENT", ...]` an alle verbundenen Relays.
  void publish(String msg) {
    _remember(_idOf(msg));
    final live = _relays.where((r) => r.state == RelayState.up).toList();
    if (live.isEmpty) {
      if (_queue.length >= queueMax) _queue.removeAt(0);
      _queue.add(msg);
      return;
    }
    for (final r in live) {
      r.sock!.send(msg);
    }
  }

  Future<void> _open(_Relay r) async {
    if (!_running) return;
    r.state = RelayState.connecting;
    try {
      final s = await _connect(r.url);
      if (!_running) {
        await s.close();
        return;
      }
      r
        ..sock = s
        ..fails = 0
        ..state = RelayState.up;
      r.sub = s.messages.listen((m) => _onMessage(r, m), onDone: () => _lost(r), onError: (Object _) => _lost(r));
      _req(r);
      for (final m in _queue) {
        s.send(m);
      }
      if (_relays.where((x) => x.state == RelayState.up).length == 1) _queue.clear();
      onChange?.call();
    } catch (e) {
      onLog?.call('relay ${_host(r.url)}: $e');
      _lost(r);
    }
  }

  void _lost(_Relay r) {
    final was = r.state;
    unawaited(r.sub?.cancel());
    r
      ..sub = null
      ..sock = null
      ..state = RelayState.failed
      ..fails += 1;
    if (was == RelayState.up) onChange?.call();
    if (!_running) return;
    // 2 s, 4 s, 8 s ... hoechstens 2 min
    final wait = Duration(seconds: (1 << r.fails.clamp(1, 7)).clamp(2, 120));
    r.retry?.cancel();
    r.retry = Timer(wait, () => _open(r));
  }

  void _req(_Relay r) {
    if (_tags.isEmpty) return;
    r.sock?.send(jsonEncode([
      'REQ',
      'og',
      {
        'kinds': [ogKind],
        '#x': _tags,
        'since': _since,
      },
      if (_fresh.isNotEmpty)
        {
          'kinds': [ogKind],
          '#x': _fresh,
          'since': _freshSince,
        },
    ]));
  }

  void _onMessage(_Relay r, String m) {
    final List<dynamic> j;
    try {
      j = jsonDecode(m) as List<dynamic>;
    } catch (_) {
      return;
    }
    if (j.isEmpty) return;
    switch (j[0]) {
      case 'EVENT' when j.length >= 3 && j[2] is Map:
        final ev = j[2] as Map<String, dynamic>;
        if (ev['kind'] != ogKind) return;
        final id = ev['id'] as String? ?? '';
        if (!_remember(id)) return;
        String? reply;
        for (final t in (ev['tags'] as List<dynamic>? ?? const [])) {
          if (t is List && t.length >= 2 && t[0] == 'r') reply = t[1] as String;
        }
        onEvent?.call(ev['content'] as String? ?? '', reply ?? '', ev['created_at'] as int? ?? 0);
      case 'OK' when j.length >= 3 && j[2] == false:
        onLog?.call('relay ${_host(r.url)}: ${j.length > 3 ? j[3] : 'abgelehnt'}');
      case 'NOTICE' || 'CLOSED':
        onLog?.call('relay ${_host(r.url)}: ${j.last}');
    }
  }

  /// true, wenn neu.
  bool _remember(String id) {
    if (id.isEmpty || !_seen.add(id)) return false;
    _seenOrder.add(id);
    if (_seenOrder.length > 4000) _seen.remove(_seenOrder.removeAt(0));
    return true;
  }

  static String _idOf(String msg) {
    final i = msg.indexOf('"id":"');
    return i < 0 ? '' : msg.substring(i + 6, msg.indexOf('"', i + 6));
  }

  static String _host(String url) => Uri.tryParse(url)?.host ?? url;

  static bool _listEq(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
