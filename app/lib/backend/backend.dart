import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'storage.dart';

/// Ein Kontakt. Index 0 in [Backend.contacts] bin ich selbst.
class Contact {
  const Contact({
    required this.index,
    required this.name,
    required this.handle,
    required this.fingerprint,
    required this.logoStyle,
    required this.logoVariant,
    required this.hops,
    this.key = '',
  });
  final int index;
  final String name, handle, fingerprint;
  final int logoStyle, logoVariant, hops;

  /// Oeffentlicher Schluessel (Hex). Leer im Demo-Modus.
  final String key;

  Contact copyWith({int? index, String? name, String? handle, int? logoStyle, int? logoVariant, int? hops}) => Contact(
        index: index ?? this.index,
        name: name ?? this.name,
        handle: handle ?? this.handle,
        fingerprint: fingerprint,
        logoStyle: logoStyle ?? this.logoStyle,
        logoVariant: logoVariant ?? this.logoVariant,
        hops: hops ?? this.hops,
        key: key,
      );

  Map<String, Object> toJson() => {
        'key': key,
        'name': name,
        'handle': handle,
        'fp': fingerprint,
        'ls': logoStyle,
        'lv': logoVariant,
        'hops': hops,
      };

  static Contact fromJson(int index, Map<String, dynamic> j) => Contact(
        index: index,
        key: j['key'] as String,
        name: j['name'] as String,
        handle: j['handle'] as String,
        fingerprint: j['fp'] as String,
        logoStyle: j['ls'] as int,
        logoVariant: j['lv'] as int,
        hops: j['hops'] as int? ?? 1,
      );
}

/// Ein Geraet in Funkreichweite, das sich per HELLO vorgestellt hat.
class Nearby {
  const Nearby({
    required this.link,
    required this.key,
    required this.name,
    required this.handle,
    required this.fingerprint,
    required this.logoStyle,
    required this.logoVariant,
    this.rssi = -70,
  });
  final int link;
  final String key, name, handle, fingerprint;
  final int logoStyle, logoVariant, rssi;

  Nearby withRssi(int r) => Nearby(
        link: link,
        key: key,
        name: name,
        handle: handle,
        fingerprint: fingerprint,
        logoStyle: logoStyle,
        logoVariant: logoVariant,
        rssi: r,
      );
}

/// [EvKind.changed]: Kontakte, Nachbarn oder Funkzustand haben sich geaendert.
enum EvKind { message, delivered, read, typing, changed }

class MeshEv {
  const MeshEv(this.kind, {this.peer = 0, this.msgId = 0, this.text = '', this.hops = 0, this.sticker});
  final EvKind kind;
  final int peer, msgId, hops;
  final String text;
  final int? sticker;
}

class Sent {
  const Sent({required this.msgId, required this.textBytes, required this.packedBytes, required this.wireBytes});
  final int msgId, textBytes, packedBytes, wireBytes;
}

class Stats {
  const Stats({this.txFrames = 0, this.txBytes = 0, this.stored = 0});
  final int txFrames, txBytes, stored;
}

/// Schnittstelle zum Kern.
/// * [RustBackend]: Demo-Mesh mit simulierten Kontakten (og-core).
/// * [LiveBackend]: echter Knoten ueber Bluetooth.
/// * [FakeBackend]: ohne Rust, fuer Widget-Tests.
abstract class Backend {
  /// Index 0 = ich.
  List<Contact> get contacts;
  Sent sendText(int peer, String text);
  Sent sendSticker(int peer, int sticker) => sendText(peer, '[sticker:$sticker]');
  void markRead(int msgId);
  List<MeshEv> step(int ms);
  int packedSize(String text);
  Stats get stats;

  /// Name der Implementierung fuer die Anzeige.
  String get engine;

  /// Echter Funk (true) oder Simulation.
  bool get live => false;

  /// Geraete in Reichweite (nur [live]).
  List<Nearby> get nearby => const [];

  /// Zustand des Funks, z. B. "ble an · 2 nachbarn".
  String get status => 'simulation';

  /// Letzte Meldungen der Funkschicht.
  List<String> get log => const [];

  /// Nachbarn als Kontakt aufnehmen (Schluessel aus dem HELLO).
  void addContact(String key) {}

  /// Eigenes Profil aendern.
  void setProfile(String name, int logoStyle, int logoVariant) {}

  Future<void> dispose() async {}
}

/// Ersatz ohne Rust: gleiche Abfolge (unterwegs -> zugestellt -> gelesen -> Antwort),
/// feste Zeiten, Groessen grob geschaetzt (Faktor 0.4 wie og-pack im Mittel).
class FakeBackend extends Backend {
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

  Map<String, Object?> toJson() => {
        'o': out,
        't': text,
        'at': at.millisecondsSinceEpoch,
        'id': msgId,
        'h': hops,
        'b': bytes,
        's': sticker,
        'r': receipt.index,
        'rm': readByMe,
      };

  static Msg fromJson(Map<String, dynamic> j) => Msg(
        out: j['o'] as bool,
        text: j['t'] as String,
        at: DateTime.fromMillisecondsSinceEpoch(j['at'] as int),
        msgId: j['id'] as int,
        hops: j['h'] as int,
        bytes: j['b'] as int,
        sticker: j['s'] as int?,
      )
        ..receipt = Receipt.values[j['r'] as int]
        ..readByMe = j['rm'] as bool;
}

const _stickerRe = r'^\[sticker:(\d+)\]$';

/// Haelt Chats und laesst den Kern im Takt laufen.
/// Mit [store] werden Chats gespeichert (Schluessel = oeffentlicher Schluessel des Kontakts).
class ChatStore extends ChangeNotifier {
  ChatStore(this.backend, {this.autoTick = true, this.store, DateTime Function()? clock}) : clock = clock ?? DateTime.now {
    if (autoTick) _timer = Timer.periodic(const Duration(milliseconds: 100), (_) => tick(100));
  }

  final Backend backend;
  final bool autoTick;
  final KeyValueStore? store;
  final DateTime Function() clock;
  Timer? _timer, _save;
  final chats = <int, List<Msg>>{};
  final typing = <int>{};
  int? open;

  List<Msg> of(int peer) => chats.putIfAbsent(peer, () => []);

  int unread(int peer) => of(peer).where((m) => !m.out && !m.readByMe).length;

  Msg? last(int peer) => of(peer).isEmpty ? null : of(peer).last;

  /// Gespeicherte Chats laden (nur im Funk-Modus).
  Future<void> load() async {
    final raw = await store?.read('chats');
    if (raw == null) return;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    for (final c in backend.contacts.skip(1)) {
      final l = j[c.key] as List<dynamic>?;
      if (l != null) chats[c.index] = [for (final m in l) Msg.fromJson(m as Map<String, dynamic>)];
    }
    notifyListeners();
  }

  void _changed() {
    notifyListeners();
    if (store == null) return;
    _save?.cancel();
    _save = Timer(const Duration(milliseconds: 500), () {
      final j = <String, Object>{};
      for (final c in backend.contacts.skip(1)) {
        final l = chats[c.index];
        // die letzten 500 pro Chat behalten
        if (l != null && c.key.isNotEmpty) j[c.key] = [for (final m in l.skip(l.length > 500 ? l.length - 500 : 0)) m.toJson()];
      }
      store!.write('chats', jsonEncode(j));
    });
  }

  void send(int peer, String text, {int? sticker}) {
    final Sent s;
    try {
      s = sticker != null ? backend.sendSticker(peer, sticker) : backend.sendText(peer, text);
    } catch (e) {
      debugPrint('senden fehlgeschlagen: $e');
      return;
    }
    final m = Msg(out: true, text: text, at: clock(), msgId: s.msgId, bytes: s.wireBytes, sticker: sticker)
      ..receipt = Receipt.inMesh;
    of(peer).add(m);
    _changed();
  }

  /// Nachbarn als Kontakt aufnehmen.
  void addContact(String key) {
    backend.addContact(key);
    _changed();
  }

  /// Eigenes Profil aendern (Name, Logo).
  void setProfile(String name, int logoStyle, int logoVariant) {
    backend.setProfile(name, logoStyle, logoVariant);
    _changed();
  }

  void openChat(int? peer) {
    open = peer;
    if (peer != null) _readAll(peer);
    _changed();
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
          final st = e.sticker ?? int.tryParse(RegExp(_stickerRe).firstMatch(e.text)?.group(1) ?? '');
          of(e.peer).add(Msg(
            out: false,
            text: st != null ? '' : e.text,
            sticker: st,
            at: clock(),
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
        case EvKind.changed:
          break;
      }
    }
    _changed();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _save?.cancel();
    super.dispose();
  }
}
