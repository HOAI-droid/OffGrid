import '../src/rust/api/demo.dart' as rs;
import '../l10n/strings.dart';
import 'backend.dart';
import 'payload_map.dart';

/// Kern in Rust (og-core): echte Kompression, Verschluesselung, Mesh-Weiterleitung.
/// Funk ist noch simuliert (Demo-Mesh: ich - ben - anna, ich - cara - camp).
class RustBackend extends Backend with RustMedia {
  RustBackend([int seed = 7]) : _m = rs.DemoMesh(seed: BigInt.from(seed)) {
    contacts = [
      for (final p in _m.peers())
        Contact(
          index: p.index,
          name: p.name,
          handle: p.handle,
          fingerprint: p.fingerprint,
          logoStyle: p.logoStyle,
          logoVariant: p.logoVariant,
          hops: p.hops,
        ),
    ];
  }

  final rs.DemoMesh _m;
  Lang? _lang;

  @override
  late final List<Contact> contacts;

  @override
  String get status => '${tr.simulation}: ich - ben - anna, ich - cara - camp';

  @override
  String get engine => 'og-core';

  @override
  int packedSize(String text) => rs.packedSize(text: text);

  @override
  Sent sendText(int peer, String text) {
    final s = _m.sendText(peer: peer, text: text);
    return Sent(msgId: s.msgId, textBytes: s.textBytes, packedBytes: s.packedBytes, wireBytes: s.wireBytes);
  }

  @override
  Sent sendAttach(int peer, Attach a) => sentOf(_m.send(peer: peer, payload: toPayload(a)));

  @override
  int sendSos(double lat, double lon, double accM, int code) => _m.sendSos(lat: lat, lon: lon, accM: accM, code: code);

  @override
  int sendSafe(int status, int people, String name, {({double lat, double lon})? at}) =>
      _m.sendSafe(status: status, people: people, name: name);

  @override
  int sendSeek(String query) => _m.sendSeek(query: query);

  @override
  List<Attach> get safes => [for (final p in _m.safes()) fromPayload(p)!];

  @override
  int sendMark(int kind, double lat, double lon) => _m.sendMark(kind: kind, lat: lat, lon: lon);

  @override
  void voteMark(int id, bool yes) => _m.vote(mark: id, yes: yes);

  @override
  List<MapPoint> get mapPoints => [
        for (final m in _m.marks())
          MapPoint(
              id: m.id, kind: m.kind, lat: m.lat, lon: m.lon, timeS: m.timeS, yes: m.yes, no: m.no, mine: m.mine,
              lastYesS: m.lastYesS),
      ];

  @override
  void markRead(int msgId) => _m.markRead(msgId: msgId);

  @override
  List<MeshEv> step(int ms) {
    // Demo-Kontakte antworten in der eingestellten Sprache
    if (_lang != tr.lang) _m.setLang(lang: (_lang = tr.lang).name);
    return [
      for (final e in _m.step(ms: BigInt.from(ms)))
        MeshEv(
          switch (e.kind) {
            rs.MeshEventKind.message => EvKind.message,
            rs.MeshEventKind.delivered => EvKind.delivered,
            rs.MeshEventKind.read => EvKind.read,
            rs.MeshEventKind.typing => EvKind.typing,
            rs.MeshEventKind.sos => EvKind.sos,
            rs.MeshEventKind.safe => EvKind.safe,
            rs.MeshEventKind.seek => EvKind.seek,
          },
          peer: e.peer,
          msgId: e.msgId,
          text: e.text,
          hops: e.hops,
          attach: fromPayload(e.payload),
        ),
    ];
  }

  @override
  Stats get stats {
    final s = _m.stats();
    return Stats(txFrames: s.txFrames.toInt(), txBytes: s.txBytes.toInt(), stored: s.stored);
  }
}
