import 'dart:async';

import 'package:flutter/foundation.dart';

/// Ein Kontakt.
class Contact {
  const Contact({
    required this.index,
    required this.name,
    required this.handle,
    required this.fingerprint,
    required this.logoStyle,
    required this.logoVariant,
    required this.hops,
  });
  final int index;
  final String name, handle, fingerprint;
  final int logoStyle, logoVariant, hops;
}

enum EvKind { message, delivered, read, typing }

class MeshEv {
  const MeshEv(this.kind, {this.peer = 0, this.msgId = 0, this.text = '', this.hops = 0});
  final EvKind kind;
  final int peer, msgId, hops;
  final String text;
}

class Sent {
  const Sent({required this.msgId, required this.textBytes, required this.packedBytes, required this.wireBytes});
  final int msgId, textBytes, packedBytes, wireBytes;
}

class Stats {
  const Stats({this.txFrames = 0, this.txBytes = 0, this.stored = 0});
  final int txFrames, txBytes, stored;
}

/// Schnittstelle zum Kern. In der App: Rust (og-core), in Tests: [FakeBackend].
abstract class Backend {
  /// Index 0 = ich.
  List<Contact> get contacts;
  Sent sendText(int peer, String text);
  void markRead(int msgId);
  List<MeshEv> step(int ms);
  int packedSize(String text);
  Stats get stats;
  /// Name der Implementierung fuer die Anzeige.
  String get engine;
}

/// Ersatz ohne Rust: gleiche Abfolge (unterwegs -> zugestellt -> gelesen -> Antwort),
/// feste Zeiten, Groessen grob geschaetzt (Faktor 0.4 wie og-pack im Mittel).
class FakeBackend implements Backend {
  int _now = 0, _id = 0x100, _frames = 0;
  final _todo = <(int, MeshEv)>[];

  @override
  final contacts = const [
    Contact(index: 0, name: 'ich', handle: 'ich#5a21', fingerprint: '5a21 77c0 19de 04b2', logoStyle: 0, logoVariant: 0xa21, hops: 0),
    Contact(index: 1, name: 'ben', handle: 'ben#b31c', fingerprint: 'b31c 0e4a 92f1 6d03', logoStyle: 8, logoVariant: 0x31c, hops: 1),
    Contact(index: 2, name: 'anna', handle: 'anna#9b6e', fingerprint: '9b6e 4c1a e7d2 3b90', logoStyle: 6, logoVariant: 0xb6e, hops: 2),
    Contact(index: 3, name: 'cara', handle: 'cara#2e77', fingerprint: '2e77 a0b9 15c4 8f2e', logoStyle: 7, logoVariant: 0xe77, hops: 1),
    Contact(index: 4, name: 'camp', handle: 'camp#5a21', fingerprint: '5a21 d3e8 6b07 c4a1', logoStyle: 11, logoVariant: 0xa21, hops: 2),
  ];

  @override
  String get engine => 'fake';

  @override
  int packedSize(String text) => text.isEmpty ? 0 : (text.length * .4).ceil() + 1;

  @override
  Sent sendText(int peer, String text) {
    final id = ++_id;
    final hops = contacts[peer].hops;
    _frames += hops;
    _todo
      ..add((_now + 400 * hops, MeshEv(EvKind.delivered, peer: peer, msgId: id)))
      ..add((_now + 1500, MeshEv(EvKind.typing, peer: peer)))
      ..add((_now + 2000, MeshEv(EvKind.read, peer: peer, msgId: id)))
      ..add((_now + 3500, MeshEv(EvKind.message, peer: peer, msgId: ++_id, text: 'ok, verstanden', hops: hops)));
    final p = packedSize(text);
    return Sent(msgId: id, textBytes: text.length, packedBytes: p, wireBytes: 28 + 2 + p);
  }

  @override
  void markRead(int msgId) {}

  @override
  List<MeshEv> step(int ms) {
    _now += ms;
    final due = _todo.where((e) => e.$1 <= _now).toList();
    _todo.removeWhere((e) => e.$1 <= _now);
    return [for (final e in due) e.$2];
  }

  @override
  Stats get stats => Stats(txFrames: _frames, txBytes: _frames * 60);
}

enum Receipt { waiting, inMesh, delivered, read }

/// Eine Chat-Nachricht in der Ansicht.
class Msg {
  Msg({required this.out, required this.text, required this.at, this.msgId = 0, this.hops = 0, this.bytes = 0, this.sticker});
  final bool out;
  final String text;
  final DateTime at;
  final int msgId, hops, bytes;
  final int? sticker;
  Receipt receipt = Receipt.waiting;
  bool readByMe = false;
}

/// Haelt Chats und laesst den Kern im Takt laufen.
class ChatStore extends ChangeNotifier {
  ChatStore(this.backend, {this.autoTick = true}) {
    if (autoTick) _timer = Timer.periodic(const Duration(milliseconds: 100), (_) => tick(100));
  }

  final Backend backend;
  final bool autoTick;
  Timer? _timer;
  final chats = <int, List<Msg>>{};
  final typing = <int>{};
  int? open;

  List<Msg> of(int peer) => chats.putIfAbsent(peer, () => []);

  int unread(int peer) => of(peer).where((m) => !m.out && !m.readByMe).length;

  Msg? last(int peer) => of(peer).isEmpty ? null : of(peer).last;

  /// Sticker gehen als Text "[sticker:N]" durch die Demo; spaeter eigener Inhaltstyp (1 B).
  void send(int peer, String text, {int? sticker}) {
    final body = sticker != null ? '[sticker:$sticker]' : text;
    final s = backend.sendText(peer, body);
    final m = Msg(out: true, text: text, at: DateTime.now(), msgId: s.msgId, bytes: sticker != null ? 30 : s.wireBytes, sticker: sticker)
      ..receipt = Receipt.inMesh;
    of(peer).add(m);
    notifyListeners();
  }

  void openChat(int? peer) {
    open = peer;
    if (peer != null) _readAll(peer);
    notifyListeners();
  }

  void _readAll(int peer) {
    for (final m in of(peer)) {
      if (!m.out && !m.readByMe) {
        m.readByMe = true;
        backend.markRead(m.msgId);
      }
    }
  }

  void tick(int ms) {
    final ev = backend.step(ms);
    if (ev.isEmpty) return;
    for (final e in ev) {
      switch (e.kind) {
        case EvKind.message:
          typing.remove(e.peer);
          final st = RegExp(r'^\[sticker:(\d+)\]$').firstMatch(e.text);
          of(e.peer).add(Msg(
            out: false,
            text: st != null ? '' : e.text,
            sticker: st != null ? int.parse(st.group(1)!) : null,
            at: DateTime.now(),
            msgId: e.msgId,
            hops: e.hops,
          ));
          if (open == e.peer) _readAll(e.peer);
        case EvKind.typing:
          typing.add(e.peer);
        case EvKind.delivered || EvKind.read:
          final r = e.kind == EvKind.read ? Receipt.read : Receipt.delivered;
          for (final l in chats.values) {
            for (final m in l) {
              if (m.out && m.msgId == e.msgId && m.receipt.index < r.index) m.receipt = r;
            }
          }
      }
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
