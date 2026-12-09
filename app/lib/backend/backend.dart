import '../net/meshtastic.dart';
import 'dart:async';
import 'dart:math' as math;
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import 'attach.dart';
import 'phrases.dart';
import 'storage.dart';

export 'attach.dart';
export 'phrases.dart';
import '../l10n/strings.dart';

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
/// [EvKind.sos]: Notruf irgendwo im Netz ([MeshEv.attach] mit Position, [MeshEv.peer] = Kontakt oder 0).
/// [EvKind.safe]: Sicherheitsmeldung ("ich bin in sicherheit", [AttachKind.safe]).
/// [EvKind.seek]: jemand sucht nach einem Namen ([AttachKind.seek], Suchbegriff in [Attach.text]).
enum EvKind { message, delivered, read, typing, changed, sos, safe, seek, found, map }

/// Funksignal eines verschuetteten Handys in der Naehe (Suchmodus fuer Retter).
///
/// Die Signalstaerke schwankt stark (Koerper, Truemmer, Ausrichtung); deshalb
/// geglaettet und mit Verlauf, wie bei einem Lawinensuchgeraet.
class BuriedSignal {
  BuriedSignal(this.adv);

  /// Werbe-Name, z. B. `OG9B6E01`.
  final String adv;

  /// Schluessel (Hex) und Name, sobald verbunden (HELLO).
  String? key, name;

  /// Geglaettete Signalstaerke in dBm.
  double? rssi;
  DateTime? last;

  /// Geglaettete Werte, aelteste zuerst (hoechstens [historyLen]).
  final history = <double>[];
  static const historyLen = 40;

  void add(DateTime t, int dbm) {
    final r = rssi;
    rssi = r == null ? dbm.toDouble() : r * .7 + dbm * .3;
    last = t;
    history.add(rssi!);
    if (history.length > historyLen) history.removeAt(0);
  }

  /// +1 waermer, -1 kaelter, 0 gleich (gegen den Wert ~6 Messungen vorher, 3 dB Schwelle).
  int get trend {
    if (history.length < 4) return 0;
    final d = history.last - history[math.max(0, history.length - 7)];
    return d > 3 ? 1 : d < -3 ? -1 : 0;
  }

  /// Grobe Entfernung aus der Signalstaerke (1 m = -59 dBm, Daempfung 2,5).
  /// Unter Truemmern oft weit daneben; nur zum Vergleichen geeignet.
  double get meters => math.pow(10, (-59 - (rssi ?? -100)) / 25).toDouble();

  /// 0..10 fuer Balken und Tonfolge (-100 dBm .. -40 dBm).
  int get level => (((rssi ?? -100) + 100) / 6).round().clamp(0, 10);
}

/// Gefunden-Meldung eines Retters.
class FoundReport {
  const FoundReport({required this.found, required this.finder, required this.timeS});
  final String found, finder;
  final int timeS;
}

/// Punkt der Lagekarte.
class MapPoint {
  const MapPoint({
    required this.id,
    required this.kind,
    required this.lat,
    required this.lon,
    required this.timeS,
    this.yes = 1,
    this.no = 0,
    this.mine = -1,
    int? lastYesS,
  }) : lastYesS = lastYesS ?? timeS;
  final int id, kind, timeS, yes, no, lastYesS;
  final double lat, lon;

  /// meine Stimme: -1 keine, 0 stimmt nicht mehr, 1 stimmt
  final int mine;
}

/// Arten der Lagekarte (Nummern wie im Protokoll, og-core `wire::mark_kind`).
abstract final class MarkKinds {
  static const water = 0, food = 1, shelter = 2, doctor = 3, power = 4, network = 5, meeting = 6;
  static const danger = 7, blocked = 8, fire = 9, flood = 10, collapse = 11;
  static const count = 12;

  /// Zeichen auf der Karte.
  static const symbols = ['~', '%', '^', '+', '=', '))', '()', '/!', 'xx', '**', '~~', '##'];

  /// Gefahren werden als gerasterte Flaeche gezeichnet (Radius in Metern).
  static double area(int k) => switch (k) {
        fire => 250,
        flood => 400,
        collapse => 120,
        danger => 200,
        _ => 0,
      };

  static bool hazard(int k) => k >= danger;

  /// Gueltigkeit in Stunden (wie im Kern).
  static int lifeH(int k) => switch (k) {
        fire => 6,
        food || power || network => 12,
        shelter || meeting || collapse => 72,
        _ => 24,
      };
}

/// Schutzmodus: normal, leise (wirbt nicht, sendet nichts von selbst),
/// unsichtbar (nur empfangen).
abstract final class Protect {
  static const normal = 0, quiet = 1, hidden = 2;
}

class MeshEv {
  const MeshEv(this.kind, {this.peer = 0, this.msgId = 0, this.text = '', this.hops = 0, this.sticker, this.attach});
  final EvKind kind;
  final int peer, msgId, hops;
  final String text;
  final int? sticker;
  final Attach? attach;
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

  /// Position, Treffpunkt, Umfrage, Stimme, Sensoren, Foto, Sprache.
  Sent sendAttach(int peer, Attach a);

  /// Signierter Notruf an alle; liefert die Nachrichten-ID.
  int sendSos(double lat, double lon, double accM, int code);

  /// "Ich bin in Sicherheit" offen an alle. [status] 0..4 ([Strings.safeStatus]),
  /// [people] 0 = nur ich. Position nur mit [at], der Kern rundet sie auf ~1 km.
  int sendSafe(int status, int people, String name, {({double lat, double lon})? at});

  /// Personensuche (mind. 2 Zeichen). Handys mit passenden Meldungen senden sie erneut.
  int sendSeek(String query);

  /// Alle bekannten Sicherheitsmeldungen (je Absender die neueste), neueste zuerst.
  List<Attach> get safes => const [];

  /// Verschuettet-Modus: Kennzeichen in der Bluetooth-Werbung, sparsam werben
  /// und suchen. Ohne Bluetooth (Browser, Demo) ohne Wirkung.
  void setBuried(bool on) {}

  /// Suchmodus fuer Retter: Bluetooth sucht so schnell wie moeglich.
  void setSearch(bool on) {}

  /// Verschuettete Handys in der Naehe, staerkstes Signal zuerst.
  List<BuriedSignal> get buriedNearby => const [];

  /// Werbe-Name, unter dem der Schluessel (Hex) verschuettet wirbt.
  String? buriedAdvName(String key) => null;

  /// Person (Schluessel Hex) als gefunden melden.
  void sendFound(String key) {}

  List<FoundReport> get founds => const [];

  /// Schutzmodus ([Protect]).
  int get protect => Protect.normal;
  void setProtect(int mode) {}

  /// Leise, aber alle ~60 s kurz sichtbar (damit sich zwei leise Handys finden).
  bool get quietBlink => false;
  void setQuietBlink(bool on) {}

  /// Lagekarte: Punkt setzen (Art [MarkKinds]); liefert die ID.
  int sendMark(int kind, double lat, double lon) => throw UnsupportedError('lagekarte');

  /// "stimmt" / "stimmt nicht mehr".
  void voteMark(int id, bool yes) {}

  List<MapPoint> get mapPoints => const [];

  /// Foto (RGBA) → ASCII-Inhalt zum Senden. [contrast] 1 = automatisch
  /// (0,25..4), [brightness] -1..1.
  /// [dots]: Punktbild (2x2 Pixel je Zeichen, 4 Stufen), sonst ASCII.
  Attach photo(Uint8List rgba, int width, int height,
          {int cols = 64,
          int levels = 16,
          bool color = true,
          double contrast = 1,
          double brightness = 0,
          bool dots = false}) =>
      asciiPhotoDart(rgba, width, height, cols, levels, color,
          contrast: contrast, brightness: brightness, dots: dots);

  /// Aufnahme (16 bit mono) → Sprach-Inhalt (Codec2).
  Attach voice(Int16List pcm, int sampleRate) => throw UnsupportedError('sprache braucht den rust-kern');

  /// Sprach-Inhalt → WAV zum Abspielen.
  Uint8List voiceWav(Attach a) => throw UnsupportedError('sprache braucht den rust-kern');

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
  String get status => tr.simulation;

  /// Letzte Meldungen der Funkschicht.
  List<String> get log => const [];

  /// Nachbarn als Kontakt aufnehmen (Schluessel aus dem HELLO).
  void addContact(String key) {}

  /// Eigenes Profil aendern.
  void setProfile(String name, int logoStyle, int logoVariant) {}

  /// WLAN: eigene Adressen (`ip:port`), leer ohne WLAN.
  List<String> get wlanAddresses => const [];

  /// WLAN: von Hand mit einem Handy verbinden (`ip` oder `ip:port`).
  Future<bool> wlanConnect(String address) async => false;

  /// Meshtastic-Weg (Funkgeraet per Bluetooth), null wenn nicht moeglich.
  MeshtasticTransport? get meshtastic => null;

  /// Mit einem Meshtastic-Geraet koppeln und es fuer das naechste Mal merken.
  Future<void> meshtasticConnect(String device) async {}

  /// Meshtastic-Geraet trennen und vergessen.
  Future<void> meshtasticForget() async {}

  Future<void> dispose() async {}
}

/// Ersatz ohne Rust: gleiche Abfolge (unterwegs -> zugestellt -> gelesen -> Antwort),
/// feste Zeiten, Groessen grob geschaetzt (Faktor 0.4 wie og-pack im Mittel).
class FakeBackend extends Backend {
  int _now = 0, _id = 0x100, _rid = 0x8000, _frames = 0;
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

  int _queue(int peer, MeshEv? reply) {
    final id = ++_id;
    final hops = contacts[peer].hops;
    _frames += hops;
    _todo
      ..add((_now + 400 * hops, MeshEv(EvKind.delivered, peer: peer, msgId: id)))
      ..add((_now + 1500, MeshEv(EvKind.typing, peer: peer)))
      ..add((_now + 2000, MeshEv(EvKind.read, peer: peer, msgId: id)));
    if (reply != null) _todo.add((_now + 3500, reply));
    return id;
  }

  @override
  Sent sendText(int peer, String text) {
    final id = _queue(peer, MeshEv(EvKind.message, peer: peer, msgId: ++_rid, text: tr.demoReply, hops: contacts[peer].hops));
    final p = packedSize(text);
    return Sent(msgId: id, textBytes: text.length, packedBytes: p, wireBytes: 28 + 2 + p);
  }

  @override
  Sent sendAttach(int peer, Attach a) {
    final hops = contacts[peer].hops;
    final reply = switch (a.kind) {
      AttachKind.poll => MeshEv(EvKind.message, peer: peer, msgId: ++_rid, hops: hops, attach: Attach.vote(a.num, peer % a.options.length)),
      AttachKind.vote => null,
      AttachKind.phrases => MeshEv(EvKind.message, peer: peer, msgId: ++_rid, hops: hops, attach: Attach.phrases(const [(82, null)])),
      _ => MeshEv(EvKind.message, peer: peer, msgId: ++_rid, text: tr.demoReply, hops: hops),
    };
    final id = _queue(peer, reply);
    final bytes = switch (a.kind) {
      AttachKind.image => 4 + a.data.length,
      AttachKind.voice => 1 + a.data.length,
      AttachKind.poll => 4 + packedSize([a.text, ...a.options].join(' ')),
      AttachKind.phrases => phraseBytes(a.phrases),
      _ => 12,
    };
    return Sent(msgId: id, textBytes: 0, packedBytes: bytes, wireBytes: 29 + bytes);
  }

  @override
  int sendSos(double lat, double lon, double accM, int code) => ++_id;

  /// Zuletzt gesetzter Verschuettet-Modus (fuer Tests).
  bool buried = false;

  @override
  void setBuried(bool on) => buried = on;

  /// Suchmodus an? (fuer Tests)
  bool searching = false;

  @override
  void setSearch(bool on) => searching = on;

  /// Signale fuer Tests und Vorschau, von aussen gefuellt.
  final signals = <BuriedSignal>[];

  @override
  List<BuriedSignal> get buriedNearby => [...signals]..sort((a, b) => (b.rssi ?? -999).compareTo(a.rssi ?? -999));

  @override
  String? buriedAdvName(String key) => key.length < 6 ? null : 'OG${key.substring(0, 6).toUpperCase()}';

  final _founds = <FoundReport>[];

  @override
  void sendFound(String key) {
    if (_founds.any((f) => f.found == key)) return;
    _founds.insert(0, FoundReport(found: key, finder: 'me', timeS: _t0 + _now ~/ 1000));
    _frames++;
  }

  @override
  List<FoundReport> get founds => List.unmodifiable(_founds);

  int _protect = Protect.normal;

  @override
  int get protect => _protect;

  @override
  void setProtect(int mode) => _protect = mode;

  bool _blink = false;

  @override
  bool get quietBlink => _blink;

  @override
  void setQuietBlink(bool on) => _blink = on;

  final _points = <MapPoint>[
    const MapPoint(id: 0x51, kind: MarkKinds.water, lat: 50.1150, lon: 8.6950, timeS: _t0 - 5400, yes: 4, lastYesS: _t0 - 1200),
    const MapPoint(id: 0x52, kind: MarkKinds.flood, lat: 50.1040, lon: 8.6720, timeS: _t0 - 3000, yes: 2),
    const MapPoint(id: 0x53, kind: MarkKinds.meeting, lat: 50.1185, lon: 8.6790, timeS: _t0 - 7200, yes: 7, no: 1),
    const MapPoint(id: 0x54, kind: MarkKinds.blocked, lat: 50.1090, lon: 8.6880, timeS: _t0 - 60000, yes: 1, no: 3),
  ];

  @override
  List<MapPoint> get mapPoints => List.unmodifiable(_points);

  @override
  int sendMark(int kind, double lat, double lon) {
    final id = 0x100 + _points.length;
    _points.insert(0, MapPoint(id: id, kind: kind, lat: lat, lon: lon, timeS: _t0 + _now ~/ 1000, mine: 1));
    _frames++;
    return id;
  }

  @override
  void voteMark(int id, bool yes) {
    final i = _points.indexWhere((p) => p.id == id);
    if (i < 0) return;
    final p = _points[i];
    var (y, n) = (p.yes, p.no);
    if (p.mine == 1) y--;
    if (p.mine == 0) n--;
    if (yes) {
      y++;
    } else {
      n++;
    }
    _points[i] = MapPoint(
        id: p.id, kind: p.kind, lat: p.lat, lon: p.lon, timeS: p.timeS, yes: y, no: n, mine: yes ? 1 : 0,
        lastYesS: yes ? _t0 + _now ~/ 1000 : p.lastYesS);
    _frames++;
  }

  // wie im Demo-Mesh: anna ist sicher (2 personen), camp nordtor ist eine unterkunft
  final _safes = <Attach>[
    const Attach(AttachKind.safe, text: 'camp nordtor', num: 2, choice: 14, timeS: _t0 - 900, key: 'c4a1d3e8'),
    const Attach(AttachKind.safe, text: 'anna', num: 0, choice: 2, timeS: _t0 - 1800, key: '9b6e4c1a'),
  ];

  /// 2026-12-07 12:40 UTC (Uhr der Tests)
  static const _t0 = 1796647200;

  @override
  List<Attach> get safes => List.unmodifiable(_safes);

  @override
  int sendSafe(int status, int people, String name, {({double lat, double lon})? at}) {
    _safes
      ..removeWhere((a) => a.key == 'me')
      ..insert(
          0,
          Attach(AttachKind.safe,
              text: name, num: status, choice: people, lat: at?.lat ?? 0, lon: at?.lon ?? 0, accM: at == null ? 0 : 1000,
              timeS: _t0 + _now ~/ 1000, key: 'me'));
    _frames++;
    return ++_id;
  }

  @override
  int sendSeek(String query) {
    final q = query.trim().toLowerCase();
    if (q.length < 2) throw ArgumentError('suche');
    _frames++;
    // passende Meldungen kommen als Antwort zurueck
    for (final a in _safes) {
      if (a.key != 'me' && a.text.toLowerCase().contains(q)) {
        final peer = contacts.indexWhere((c) => c.name == a.text);
        _todo.add((_now + 1200, MeshEv(EvKind.safe, peer: peer < 0 ? 0 : peer, msgId: ++_rid, hops: 2, attach: a)));
      }
    }
    return ++_id;
  }

  /// Ereignis von aussen einspeisen (Tests, Vorschau).
  void inject(MeshEv e, {int afterMs = 0}) => _todo.add((_now + afterMs, e));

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
  Msg({required this.out, required this.text, required this.at, this.msgId = 0, this.hops = 0, this.bytes = 0, this.sticker, this.attach});
  final bool out;
  final String text;
  final DateTime at;
  final int msgId, hops, bytes;
  final int? sticker;
  final Attach? attach;

  /// Bei Umfragen: Kontakt-Index (0 = ich) → gewaehlte Antwort.
  final votes = <int, int>{};

  /// Text fuer Chatliste.
  String get summary => attach?.summary ?? (sticker != null ? '[sticker]' : text);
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
        if (attach != null) 'x': attach!.toJson(),
        if (votes.isNotEmpty) 'v': {for (final e in votes.entries) '${e.key}': e.value},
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
        attach: j['x'] == null ? null : Attach.fromJson(j['x'] as Map<String, dynamic>),
      )
        ..votes.addAll({for (final e in ((j['v'] as Map<String, dynamic>?) ?? const {}).entries) int.parse(e.key): e.value as int})
        ..receipt = Receipt.values[j['r'] as int]
        ..readByMe = j['rm'] as bool;
}

const _stickerRe = r'^\[sticker:(\d+)\]$';

/// Haelt Chats und laesst den Kern im Takt laufen.
/// Mit [store] werden Chats gespeichert (Schluessel = oeffentlicher Schluessel des Kontakts).
class ChatStore extends ChangeNotifier {
  ChatStore(this.backend, {this.autoTick = true, this.store, DateTime Function()? clock}) : clock = clock ?? DateTime.now {
    if (autoTick) _timer = Timer.periodic(const Duration(milliseconds: 100), (_) => tick(100));
    _refreshSafes();
    _refreshMap();
  }

  final Backend backend;
  final bool autoTick;
  final KeyValueStore? store;
  final DateTime Function() clock;
  Timer? _timer, _save;
  final chats = <int, List<Msg>>{};
  final typing = <int>{};
  int? open;

  /// Empfangene Notrufe, neueste zuletzt.
  final sos = <SosAlert>[];

  /// Sicherheitsmeldungen im Netz (je Absender die neueste), neueste zuerst. Quelle ist der Kern.
  List<Attach> safes = const [];

  /// Absender-Schluessel → Kontakt-Index (aus den Ereignissen gelernt).
  final safePeer = <String, int>{};

  /// Schluessel meiner eigenen Meldung (nach dem ersten Senden).
  String? mySafeKey;

  /// Jemand sucht nach meinem Namen und ich habe noch nichts gemeldet.
  ({String query, int hops, DateTime at})? seekingMe;

  /// Seite im Notfall-Bereich (0 notruf, 1 sicher, 2 personen); die Shell setzt sie z. B. vom Banner aus.
  int notfallPage = 0;

  /// Letzte eigene Position (fuer Entfernung zu Notrufen und Treffpunkten).
  ({double lat, double lon, double acc})? here;

  /// Gewuenschter Kartenausschnitt (z. B. aus einer Chat-Blase); die Karte holt ihn ab.
  ({double lat, double lon})? mapFocus;

  /// Ort auf der Karte zeigen: schliesst den Chat, die Shell wechselt zur Karte.
  void showOnMap(double lat, double lon) {
    mapFocus = (lat: lat, lon: lon);
    open = null;
    notifyListeners();
  }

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

  /// Position, Treffpunkt, Umfrage, Foto, Sprache ... senden.
  Msg? sendAttach(int peer, Attach a) {
    final Sent s;
    try {
      s = backend.sendAttach(peer, a);
    } catch (e) {
      debugPrint('senden fehlgeschlagen: $e');
      return null;
    }
    final m = Msg(out: true, text: '', at: clock(), msgId: s.msgId, bytes: s.wireBytes, attach: a)..receipt = Receipt.inMesh;
    of(peer).add(m);
    _changed();
    return m;
  }

  /// In einer Umfrage abstimmen (eigene oder fremde).
  void vote(int peer, Msg poll, int choice) {
    final a = poll.attach;
    if (a == null || a.kind != AttachKind.poll || choice < 0 || choice >= a.options.length) return;
    if (poll.votes[0] == choice) return;
    poll.votes[0] = choice;
    try {
      backend.sendAttach(peer, Attach.vote(a.num, choice));
    } catch (e) {
      debugPrint('stimme fehlgeschlagen: $e');
    }
    _changed();
  }

  /// Notruf an alle senden. Ein erneuter Notruf ersetzt den eigenen alten
  /// in der Liste (mit Zaehler), statt sie zu verlaengern.
  int sendSos(double lat, double lon, double accM, int code) {
    final id = backend.sendSos(lat, lon, accM, code);
    _addSos(SosAlert(
        mine: true,
        peer: 0,
        hops: 0,
        at: clock(),
        attach: Attach(AttachKind.sos, lat: lat, lon: lon, accM: accM, num: code, timeS: clock().millisecondsSinceEpoch ~/ 1000)));
    _changed();
    return id;
  }

  /// Gleicher Absender → altes Element ersetzen und mitzaehlen ("3x gesendet").
  void _addSos(SosAlert a) {
    final i = sos.indexWhere((o) => a.mine ? o.mine : !o.mine && o.attach.key.isNotEmpty && o.attach.key == a.attach.key);
    if (i >= 0) {
      final old = sos.removeAt(i);
      a.count = old.count + 1;
      // Wiederholung desselben Notrufs: nicht erneut als Banner melden
      a.seen = old.seen && old.attach.num == a.attach.num;
    }
    sos.add(a);
  }

  // ---------------------------------------------------------- suchmodus (retter)

  /// Gefunden-Meldungen im Netz (Quelle: Kern).
  List<FoundReport> founds = const [];

  /// Wer hat diese Person (Schluessel Hex) gefunden? null = noch niemand.
  FoundReport? foundOf(String key) => founds.where((f) => f.found == key).firstOrNull;

  /// Suchmodus offen? Bluetooth sucht dann schnell.
  bool get searching => _searching;
  bool _searching = false;

  void setSearching(bool on) {
    if (on == _searching) return;
    _searching = on;
    // ohne Benachrichtigung: wird beim Auf-/Abbau der Seite gerufen
    backend.setSearch(on);
  }

  /// Notruf (falls bekannt), der zu einem Signal gehoert: ueber den Werbe-Namen.
  SosAlert? sosFor(BuriedSignal s) {
    final k = s.key;
    for (final a in sos.reversed) {
      if (a.mine) continue;
      if (k != null && a.attach.key == k) return a;
      if (a.attach.key.isNotEmpty && backend.buriedAdvName(a.attach.key) == s.adv) return a;
    }
    return null;
  }

  /// Schluessel zu einem Signal: aus der Verbindung oder dem Notruf.
  String? keyOf(BuriedSignal s) => s.key ?? sosFor(s)?.attach.key;

  /// Kurzname zu einem Schluessel (Hex): du, Kontakt oder unbekannt#xxxx.
  String whoKey(String key) {
    final c = backend.contacts;
    if (key == 'me' || (c.isNotEmpty && c.first.key == key)) return tr.you;
    final k = c.where((x) => x.key.isNotEmpty && x.key == key).firstOrNull;
    if (k != null) return k.handle;
    return '${tr.unknown}#${key.length >= 4 ? key.substring(0, 4) : '????'}';
  }

  /// Person als gefunden melden (an alle; andere Retter sehen es).
  void markFound(String key) {
    backend.sendFound(key);
    founds = backend.founds;
    _changed();
  }

  // ---------------------------------------------------------- lagekarte

  /// Punkte der Lagekarte (Quelle: Kern), neueste zuerst.
  List<MapPoint> points = const [];

  void _refreshMap() {
    try {
      points = backend.mapPoints;
      founds = backend.founds;
    } catch (_) {}
  }

  /// Punkt setzen; null bei Erfolg, sonst der Fehler.
  String? addPoint(int kind, double lat, double lon) {
    try {
      backend.sendMark(kind, lat, lon);
    } catch (e) {
      return '$e';
    }
    _refreshMap();
    _changed();
    return null;
  }

  void votePoint(MapPoint p, bool yes) {
    backend.voteMark(p.id, yes);
    _refreshMap();
    _changed();
  }

  // ---------------------------------------------------------- schutzmodus

  int get protect => backend.protect;

  void setProtect(int mode) {
    backend.setProtect(mode);
    _changed();
  }

  bool get quietBlink => backend.quietBlink;

  void setQuietBlink(bool on) {
    backend.setQuietBlink(on);
    _changed();
  }

  // ---------------------------------------------------------- verschuettet

  /// Laufender Verschuettet-Modus, sonst null.
  BuriedMode? buried;

  /// Verschuettet-Modus starten: sofort Notruf (Code [sosBuriedCode]), dann
  /// in wachsenden Abstaenden ([buriedInterval]) wiederholen; Bluetooth wirbt
  /// mit Kennzeichen und spart Strom. Die Position ist die letzte bekannte –
  /// unter Truemmern findet GPS meist nichts, und Suchen kostet Akku.
  void startBuried({double lat = 0, double lon = 0, double accM = sosNoFixAcc, int? battery}) {
    if (buried != null) return;
    buried = BuriedMode(since: clock(), lat: lat, lon: lon, accM: accM);
    if (battery != null) buried!.battery(clock(), battery);
    backend.setBuried(true);
    _buriedSend();
  }

  void stopBuried() {
    if (buried == null) return;
    buried = null;
    backend.setBuried(false);
    _changed();
  }

  /// Akkustand melden (die Oberflaeche fragt ihn alle paar Minuten ab).
  void buriedBattery(int level) {
    buried?.battery(clock(), level);
    _changed();
  }

  /// Sofort einen Notruf senden (Knopf "jetzt senden"); der Takt beginnt neu.
  void buriedSendNow() {
    if (buried != null) _buriedSend();
  }

  void _buriedSend() {
    final b = buried!;
    sendSos(b.lat, b.lon, b.accM, sosBuriedCode);
    b.sent++;
    b.last = clock();
    b.next = b.last!.add(buriedInterval(b.last!.difference(b.since)));
    _changed();
  }

  /// "Ich bin in Sicherheit" senden; beantwortet auch eine laufende Suche nach mir.
  void sendSafe(int status, int people, String name, {({double lat, double lon})? at}) {
    try {
      backend.sendSafe(status, people, name, at: at);
    } catch (e) {
      debugPrint('meldung fehlgeschlagen: $e');
      return;
    }
    _refreshSafes();
    // die neueste ist meine
    if (safes.isNotEmpty) mySafeKey = safes.first.key;
    seekingMe = null;
    _changed();
  }

  /// Meine Meldung (falls schon gesendet).
  Attach? get mySafe => mySafeKey == null ? null : safes.where((a) => a.key == mySafeKey).firstOrNull;

  /// Im Netz nach einem Namen suchen. false bei zu kurzem Begriff.
  bool seek(String query) {
    final q = query.trim();
    if (q.length < 2) return false;
    try {
      backend.sendSeek(q);
    } catch (e) {
      debugPrint('suche fehlgeschlagen: $e');
      return false;
    }
    _changed();
    return true;
  }

  void _refreshSafes() {
    try {
      safes = backend.safes;
    } catch (e) {
      debugPrint('meldungen nicht lesbar: $e');
    }
  }

  /// Gleiche Regel wie im Kern: Teilwort, ohne Gross/Klein, mind. 2 Zeichen.
  static bool nameMatches(String name, String query) {
    final q = query.trim().toLowerCase();
    return q.length >= 2 && name.toLowerCase().contains(q);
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
    final b = buried;
    if (b != null && !clock().isBefore(b.next)) _buriedSend();
    final ev = backend.step(ms);
    if (ev.isEmpty) return;
    for (final e in ev) {
      switch (e.kind) {
        case EvKind.message when e.attach?.kind == AttachKind.vote:
          typing.remove(e.peer);
          final v = e.attach!;
          for (final m in of(e.peer).reversed) {
            if (m.attach?.kind == AttachKind.poll && m.attach!.num == v.num && v.choice < m.attach!.options.length) {
              m.votes[e.peer] = v.choice;
              break;
            }
          }
        case EvKind.message when e.attach != null:
          typing.remove(e.peer);
          of(e.peer).add(Msg(out: false, text: '', attach: e.attach, at: clock(), msgId: e.msgId, hops: e.hops));
          if (open == e.peer) _readAll(e.peer);
        case EvKind.sos:
          _addSos(SosAlert(mine: false, peer: e.peer, hops: e.hops, at: clock(), attach: e.attach!));
        case EvKind.safe:
          if (e.peer > 0 && e.attach != null) safePeer[e.attach!.key] = e.peer;
          _refreshSafes();
        case EvKind.seek:
          final q = e.attach?.text ?? '';
          if (mySafeKey == null && nameMatches(backend.contacts.first.name, q)) {
            seekingMe = (query: q, hops: e.hops, at: clock());
          }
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
        case EvKind.found || EvKind.map:
          _refreshMap();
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

/// Ein Notruf (eigener oder empfangener).
class SosAlert {
  SosAlert({required this.mine, required this.peer, required this.hops, required this.at, required this.attach});
  final bool mine;

  /// Kontakt-Index des Absenders, 0 = unbekannt bzw. ich.
  final int peer, hops;
  final DateTime at;
  final Attach attach;
  bool seen = false;

  /// Wie oft dieser Absender schon gerufen hat (Wiederholungen werden zusammengefasst).
  int count = 1;
}

/// SOS-Code "verschuettet" (letzter Eintrag in `tr.sosCodes`, nicht im Auswahlfeld).
const sosBuriedCode = 6;

/// So viele Codes stehen im Notruf zur Wahl.
const sosPickable = 6;

/// Genauigkeit "ohne Position" (Empfaenger zeigen "position unbekannt").
const sosNoFixAcc = 10000.0;

/// Abstand der Notruf-Wiederholung im Verschuettet-Modus: anfangs oft
/// (Helfer sind am ehesten in den ersten Stunden in der Naehe), spaeter
/// seltener. Das Lebenszeichen in der Bluetooth-Werbung laeuft ohnehin ständig.
Duration buriedInterval(Duration since) => since < const Duration(hours: 1)
    ? const Duration(minutes: 10)
    : since < const Duration(hours: 6)
        ? const Duration(minutes: 20)
        : const Duration(minutes: 30);

/// Zustand des Verschuettet-Modus.
class BuriedMode {
  BuriedMode({required this.since, required this.lat, required this.lon, required this.accM}) : next = since;
  final DateTime since;
  final double lat, lon, accM;
  int sent = 0;
  DateTime? last;
  DateTime next;

  /// Akkustaende (Zeit, Prozent) seit Beginn.
  final samples = <(DateTime, int)>[];

  /// Angenommener Verbrauch in %/h bei dunklem Bildschirm und sparsamem
  /// Bluetooth, bis genug gemessen ist. Grobe Annahme; echte Werte haengen
  /// stark vom Handy ab.
  static const assumedDrain = 0.8;

  void battery(DateTime t, int level) {
    if (samples.isEmpty || samples.last.$2 != level) samples.add((t, level));
  }

  int? get level => samples.isEmpty ? null : samples.last.$2;

  /// Gemessener Verbrauch in %/h, sobald mind. 30 min und 2 % Abnahme vorliegen.
  double? get measuredDrain {
    if (samples.length < 2) return null;
    final (t0, l0) = samples.first;
    final (t1, l1) = samples.last;
    final h = t1.difference(t0).inMinutes / 60;
    if (h < .5 || l0 - l1 < 2) return null;
    return (l0 - l1) / h;
  }

  /// Geschaetzte Restlaufzeit, null ohne Akkustand.
  Duration? get left {
    final l = level;
    if (l == null) return null;
    final rate = measuredDrain ?? assumedDrain;
    return Duration(minutes: (l / rate * 60).round());
  }
}
