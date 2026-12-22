import '../net/meshtastic.dart';
import '../net/relays.dart';
import 'dart:async';
import 'dart:math' as math;
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import 'attach.dart';
import 'storage.dart';

export 'attach.dart';
export 'phrases.dart';
import '../l10n/strings.dart';

part 'live_share.dart';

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
    this.sosKey = '',
    this.viaLink = false,
    this.blocked = false,
  });
  final int index;
  final String name, handle, fingerprint;
  final int logoStyle, logoVariant, hops;

  /// Oeffentlicher Schluessel (Hex).
  final String key;

  /// Vorlaeufiger Kontakt aus einem Notruf (nicht geprueft): Schluessel des
  /// Notruf-Absenders (bei Helfern meines Notrufs: mein eigener). Gilt, solange
  /// der Notruf bekannt ist (bis 72 h nach der Entwarnung), ausser man behaelt ihn.
  final String sosKey;
  bool get fromSos => sosKey.isNotEmpty;

  /// Hat meinen Kontakt-Link benutzt, und ich habe es noch nicht bestaetigt.
  final bool viaLink;

  /// Blockiert: private Nachrichten kommen nicht an, seine Nachrichten in
  /// Gruppen sind ausgeblendet. Notrufe kommen immer an.
  final bool blocked;

  Contact copyWith({int? index, String? name, String? handle, int? logoStyle, int? logoVariant, int? hops, String? sosKey, bool? viaLink, bool? blocked}) =>
      Contact(
        index: index ?? this.index,
        name: name ?? this.name,
        handle: handle ?? this.handle,
        fingerprint: fingerprint,
        logoStyle: logoStyle ?? this.logoStyle,
        logoVariant: logoVariant ?? this.logoVariant,
        hops: hops ?? this.hops,
        key: key,
        sosKey: sosKey ?? this.sosKey,
        viaLink: viaLink ?? this.viaLink,
        blocked: blocked ?? this.blocked,
      );

  Map<String, Object> toJson() => {
        'key': key,
        if (sosKey.isNotEmpty) 'sos': sosKey,
        if (viaLink) 'ln': true,
        if (blocked) 'bl': true,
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
        sosKey: j['sos'] as String? ?? '',
        viaLink: j['ln'] == true,
        blocked: j['bl'] == true,
      );
}

/// "Ich komme" zu einem Notruf.
class SosHelper {
  const SosHelper({required this.key, required this.name, required this.etaMin, required this.timeS, this.lat, this.lon});

  /// Helfer (Schluessel Hex) und sein Name (leer, wenn er unsichtbar ist).
  final String key, name;

  /// Minuten bis zur Ankunft, 0 = ohne Angabe; ab [timeS] gerechnet.
  final int etaMin, timeS;
  final double? lat, lon;

  /// Voraussichtliche Ankunft, null ohne Zeitangabe.
  DateTime? get arrives => etaMin == 0 ? null : DateTime.fromMillisecondsSinceEpoch((timeS + etaMin * 60) * 1000);
}

/// Notruf mit Rueckkanal, wie der Kern ihn kennt (eigener oder fremder).
class SosInfo {
  const SosInfo({
    required this.key,
    required this.mine,
    required this.lat,
    required this.lon,
    required this.accM,
    required this.code,
    required this.timeS,
    this.msgId = 0,
    this.battery,
    int? firstS,
    this.count = 1,
    this.hops = 0,
    this.heard = 0,
    this.endedS,
    this.coming = const [],
  }) : firstS = firstS ?? timeS;
  final String key;
  final bool mine;
  final double lat, lon, accM;
  final int code, timeS, firstS, count, hops, msgId;
  final int? battery;

  /// Eigener Notruf: so viele Handys haben ihn angezeigt.
  final int heard;

  /// Entwarnung ("ich bin in sicherheit"), falls gesendet.
  final int? endedS;
  final List<SosHelper> coming;
}

/// Ein Geraet in Funkreichweite, das sich per HELLO vorgestellt hat.
/// Stand eines LoRa-Moduls: Sendezeit dieser Stunde (%), wartende und fuer
/// die Handys aufgehobene Rahmen.
class LoraState {
  const LoraState({required this.airtime, required this.queued, required this.held});

  /// Aus dem Ereignis der Bruecke: % | wartend << 8 | aufgehoben << 16.
  factory LoraState.packed(int v) => LoraState(airtime: v & 0xff, queued: (v >> 8) & 0xff, held: (v >> 16) & 0xff);
  final int airtime, queued, held;
}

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
    this.rate = 0,
    this.lora,
    this.trust = 0,
  });
  final int link;
  final String key, name, handle, fingerprint;
  final int logoStyle, logoVariant, rssi;

  /// Zuletzt gemessene Empfangsrate (Bytes/s) bei einer groesseren Uebertragung, 0 = noch keine.
  final int rate;

  /// Stand eines LoRa-Moduls (meldet es alle 30 s), sonst null.
  final LoraState? lora;

  /// 0 hat sich mit seinem Schluessel ausgewiesen, 1 weist sich nicht aus
  /// (LoRa-Modul), 2 aeltere Version.
  final int trust;
  bool get proved => trust == 0;

  /// Aeltere Version: Notrufe kommen an, normale Nachrichten nicht.
  bool get outdated => trust == 2;

  /// Ein LoRa-Modul (kein Handy): meldet seinen Stand oder heisst "lora-xxxx".
  bool get module => lora != null || name.startsWith('lora-');

  Nearby withRssi(int r) => _copy(rssi: r);
  Nearby withRate(int bytesPerS) => _copy(rate: bytesPerS);
  Nearby withLora(LoraState s) => _copy(lora: s);

  Nearby _copy({int? rssi, int? rate, LoraState? lora}) => Nearby(
        link: link,
        key: key,
        name: name,
        handle: handle,
        fingerprint: fingerprint,
        logoStyle: logoStyle,
        logoVariant: logoVariant,
        rssi: rssi ?? this.rssi,
        rate: rate ?? this.rate,
        lora: lora ?? this.lora,
        trust: trust,
      );

  /// "42 kB/s" bzw. "850 B/s".
  static String rateText(int bytesPerS) =>
      bytesPerS >= 1000 ? '${(bytesPerS / 1000).round()} kB/s' : '$bytesPerS B/s';
}

/// [EvKind.changed]: Kontakte, Nachbarn oder Funkzustand haben sich geaendert.
/// [EvKind.sos]: Notruf irgendwo im Netz ([MeshEv.attach] mit Position, [MeshEv.peer] = Kontakt oder 0).
/// [EvKind.safe]: Sicherheitsmeldung ("ich bin in sicherheit", [AttachKind.safe]).
/// [EvKind.seek]: jemand sucht nach einem Namen ([AttachKind.seek], Suchbegriff in [Attach.text]).
/// [EvKind.sosHelp]: "gehoert" oder "ich komme" zu einem Notruf ([Backend.sosList] neu lesen).
/// [EvKind.group]: eine Gruppe hat sich geaendert (Mitglieder, Admins, Zustellstand).
/// [EvKind.groupRemoved]: ich wurde aus [MeshEv.group] entfernt ([MeshEv.from] = von wem).
/// [EvKind.linked]: [MeshEv.peer] hat meinen Kontakt-Link benutzt.
/// [EvKind.renumbered]: nach einem Umzug hat meine Nachricht [MeshEv.msgId] in [MeshEv.group] die Nummer [MeshEv.hops].
enum EvKind {
  message, delivered, read, typing, changed, sos, safe, seek, found, map, sosHelp, handed, group, groupRemoved, linked, renumbered //
}

/// Zusatz einer Nachricht: worauf sie antwortet und wann sie sich loescht.
class Extra {
  const Extra({this.reply, this.replyKey = '', this.ttl});

  /// Nummer der Nachricht, auf die geantwortet wird; in Gruppen dazu die ersten
  /// 8 Zeichen vom Schluessel ihres Absenders ([replyKey]). Der Text selbst
  /// wird nicht mitgeschickt: jeder zeigt, was er selbst hat.
  final int? reply;
  final String replyKey;

  /// Loescht sich nach so vielen Minuten (null: bleibt).
  final int? ttl;

  bool get isEmpty => reply == null && ttl == null;
}

/// Kontakt aus einem Kontakt-Link.
class LinkCard {
  const LinkCard(
      {required this.key,
      required this.name,
      required this.handle,
      required this.fingerprint,
      required this.logoStyle,
      required this.logoVariant,
      required this.code});
  final String key, name, handle, fingerprint;
  final int logoStyle, logoVariant;

  /// Der Teil des Links hinter dem `#`.
  final String code;
}

/// Mitglied einer Gruppe.
class GroupMember {
  const GroupMember({
    required this.key,
    required this.name,
    required this.handle,
    required this.logoStyle,
    required this.logoVariant,
    this.admin = false,
  });

  /// Schluessel (Hex); Name leer, solange er nicht bekannt ist.
  final String key, name, handle;
  final int logoStyle, logoVariant;
  final bool admin;
}

/// Gruppe mit gemeinsamem Schluessel (Punkt 10). Hoechstens [maxMembers].
class GroupInfo {
  const GroupInfo({required this.id, required this.name, required this.founder, required this.members, this.admin = false});

  /// Gruppen-ID (32 Hex-Zeichen).
  final String id, name;

  /// Schluessel des Gruenders.
  final String founder;
  final List<GroupMember> members;

  /// Ich bin Admin (darf entfernen und Admins ernennen).
  final bool admin;

  static const maxMembers = 16;

  bool get full => members.length >= maxMembers;
  GroupMember? member(String key) => members.where((m) => m.key == key).firstOrNull;
}

/// Zustellstand einer eigenen Gruppen-Nachricht bei einem Mitglied.
class GroupReceipt {
  const GroupReceipt({required this.key, required this.delivered, required this.read});
  final String key;
  final bool delivered, read;
}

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

  /// Letzte rohe Messung (dBm) und Anzahl aller Messungen (fuer den Peiler).
  int? raw;
  int samples = 0;

  void add(DateTime t, int dbm) {
    raw = dbm;
    samples++;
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

  /// 0 schwach, 1 mittel, 2 stark.
  int get strength => level >= 7 ? 2 : level >= 4 ? 1 : 0;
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
    this.yesKnown = 0,
    this.mine = -1,
    int? lastYesS,
  }) : lastYesS = lastYesS ?? timeS;
  final int id, kind, timeS, yes, no, lastYesS;
  final double lat, lon;

  /// so viele von [yes] sind Kontakte von mir
  final int yesKnown;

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
  const MeshEv(this.kind,
      {this.peer = 0,
      this.msgId = 0,
      this.text = '',
      this.hops = 0,
      this.sticker,
      this.attach,
      this.module = false,
      this.group = '',
      this.from = '',
      this.timeS = 0,
      this.wrap = const Extra(),
      this.timer});
  final EvKind kind;

  /// Antwort auf ..., loescht sich nach ...
  final Extra wrap;

  /// Der Chat loescht Nachrichten ab jetzt nach so vielen Minuten (0: nicht mehr).
  final int? timer;

  /// Gruppen-Nachricht: Gruppe (ID) und Absender (Schluessel); [msgId] ist
  /// seine laufende Nummer. Leer bei 1:1-Nachrichten.
  final String group, from;

  /// Gruppen-Nachricht: Absendezeit (s); nachgeholte Nachrichten sind aelter.
  final int timeS;

  /// [EvKind.handed]: an ein LoRa-Modul uebergeben (dort gehen Foto und Sprache nicht weiter).
  final bool module;
  final int peer, msgId, hops;
  final String text;
  final int? sticker;
  final Attach? attach;

  MeshEv withPeer(int p) => MeshEv(kind,
      peer: p, msgId: msgId, text: text, hops: hops, sticker: sticker, attach: attach, module: module, group: group, from: from, timeS: timeS, wrap: wrap, timer: timer);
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
/// * [LiveBackend]: echter Knoten ueber Bluetooth, WLAN, LoRa und Internet.
/// * [FakeBackend]: ohne Rust, nur in den Widget-Tests.
/// Was dem Funk fehlt: Bluetooth aus, keine Berechtigung, kein Bluetooth im
/// Geraet, Browser ohne Web Bluetooth, oder (Browser) noch kein Geraet gewaehlt.
enum RadioIssue { off, unauthorized, unsupported, browser, pick }

abstract class Backend {
  /// Index 0 = ich.
  List<Contact> get contacts;
  Sent sendText(int peer, String text, {Extra wrap = const Extra()});
  Sent sendSticker(int peer, int sticker, {Extra wrap = const Extra()}) => sendText(peer, '[sticker:$sticker]', wrap: wrap);
  void markRead(int msgId);

  /// Der Chat loescht Nachrichten kuenftig nach [minutes] (0: nicht mehr).
  Sent sendTimer(int peer, int minutes) => throw UnsupportedError('timer');

  /// Eine noch nicht zugestellte Nachricht nicht mehr weiter senden.
  void cancel(int msgId) {}

  // ------------------------------------------------------- kontakt-link

  /// Meine Kontakt-Karte (Teil des Links hinter dem `#`). [renew]: eine neue;
  /// der alte Link geht dann nicht mehr.
  String myCard({bool renew = false}) => throw UnsupportedError('link');

  /// Kontakt-Karte in einem Link oder Text finden; null: keine (oder verstuemmelt).
  LinkCard? readCard(String text) => null;

  /// Text eines QR-Codes auf einem Foto (RGBA); null: keiner zu erkennen.
  Future<String?> readQr(Uint8List rgba, int width, int height) async => null;

  /// Kontakt aus einer Karte aufnehmen und mich bei ihm vorstellen. Liefert den
  /// Kontakt-Index (-1: der eigene Link).
  int linkContact(LinkCard card) => -1;

  /// Schluessel, bei denen meine Vorstellung noch nicht angekommen ist.
  Set<String> get linkWaiting => const {};

  // --------------------------------------------------------- sicherung

  /// Zustand des Funk-Kerns fuer eine Sicherung (ohne fremde Nachrichten).
  Uint8List backupState() => Uint8List(0);

  /// Position, Treffpunkt, Umfrage, Stimme, Sensoren, Foto, Sprache.
  Sent sendAttach(int peer, Attach a, {Extra wrap = const Extra()});

  /// Signierter Notruf an alle; liefert die Nachrichten-ID. Ein weiterer
  /// Notruf vor der Entwarnung gehoert zur selben Reihe (neue Position, Akku).
  int sendSos(double lat, double lon, double accM, int code, {int? battery});

  /// Eigener und fremde Notrufe mit "gehoert", "ich komme" und Entwarnung.
  List<SosInfo> get sosList => const [];

  /// "Ich komme" zum Notruf von [sosKey], an alle. [etaMin] 0 = ohne Zeit.
  void sendComing(String sosKey, int etaMin, {({double lat, double lon})? at}) {}

  /// Auf einen Notruf antworten, ohne Kontakt zu sein: der Absender wird
  /// vorlaeufiger Kontakt. Liefert den Kontakt-Index (-1, wenn es nicht geht).
  int sosContact(String sosKey) => -1;

  /// Vorlaeufigen Kontakt (aus einem Notruf, ueber meinen Link) dauerhaft behalten.
  void keepContact(int peer) {}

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

  /// Internet als zusaetzlicher Weg (oeffentliche Relays). Im Schutzmodus
  /// leise/unsichtbar immer aus.
  bool get netOn => false;
  void setNetOn(bool on) {}

  /// Fotos und Sprache auch ueber Mobilfunk (aus: nur im WLAN).
  bool get netMobile => true;
  void setNetMobile(bool on) {}

  /// Gerade uebers Internet erreichbar (mindestens ein Relay verbunden).
  /// Dann gehen Nachrichten auch ohne Bluetooth raus.
  bool get online => false;

  /// Verbundene Relays von allen; null, wenn es den Internet-Weg nicht gibt.
  ({int up, int total})? get netState => null;

  /// Relays mit Zustand (fuer die Technik-Ansicht).
  List<(String, RelayState)> get relays => const [];

  /// Eigene Position: Gebiet fuer Notrufe ueber das Internet.
  void setArea(double lat, double lon) {}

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

  /// Wann [step] das naechste Mal etwas zu tun hat; null = unbekannt (der
  /// [ChatStore] weckt dann im Sicherheitstakt). Kommen vorher Daten, ruft das
  /// Backend [onWake].
  DateTime? nextDue() => null;

  /// Daten kamen an: der Store soll gleich [step] rufen.
  void Function()? onWake;

  /// Akku-Lage: App sichtbar? Durchhalte-Modus? Bluetooth und Pruef-Takte richten
  /// sich danach (PROTOKOLL 6.1).
  void setPower({required bool foreground, required bool endurance}) {}

  int packedSize(String text);
  Stats get stats;

  /// Name der Implementierung fuer die Anzeige.
  String get engine;

  /// Echter Funk (true); false nur in Tests.
  bool get live => false;

  /// Warum gerade nichts gesendet werden kann; null = Funk bereit.
  RadioIssue? get radioIssue => null;

  /// Mindestens eine Verbindung (Nachbar oder Meshtastic-Geraet): Nachrichten
  /// gehen sofort raus. Sonst warten sie, bis jemand in Reichweite kommt.
  bool get connected => true;

  /// Funk neu anstossen: Berechtigung erneut erfragen bzw. Bluetooth-Einstellung
  /// oeffnen ([radioIssue] sagt, was fehlt).
  Future<void> fixRadio() async {}

  /// Geraete in Reichweite (nur [live]).
  List<Nearby> get nearby => const [];

  /// Nur LoRa ist da (Module, Meshtastic), kein Handy per Bluetooth/WLAN:
  /// Fotos, Sprache und Skizzen warten dann.
  bool get onlyLora => false;

  /// Zustand des Funks, z. B. "ble an · 2 nachbarn".
  String get status => '';

  /// Letzte Meldungen der Funkschicht.
  List<String> get log => const [];

  /// Nachbarn als Kontakt aufnehmen (Schluessel aus dem HELLO).
  void addContact(String key) {}

  /// Kontakt loeschen: private Nachrichten von ihm kommen nicht mehr an. Alle
  /// folgenden Kontakte ruecken einen Platz auf.
  void removeContact(int peer) {}

  /// Kontakt blockieren oder wieder zulassen ([Contact.blocked]).
  void setBlocked(int peer, bool on) {}

  /// Name der Datei zu einem Chat (`c:<Schluessel>`, `g:<Gruppe>`), der nicht
  /// verraet, zu wem er gehoert.
  String fileTag(String id) => id.replaceAll(':', '_');

  /// Eigenes Profil aendern.
  void setProfile(String name, int logoStyle, int logoVariant) {}

  // ------------------------------------------------------------ gruppen (10)

  /// Meine Gruppen.
  List<GroupInfo> get groups => const [];

  /// Neue Gruppe (ich bin Gruender und Admin); liefert die ID.
  String groupCreate(String name) => throw UnsupportedError('gruppen');

  /// Kontakt [peer] einladen (als 1:1-Nachricht mit "beitreten").
  Sent groupInvite(String group, int peer) => throw UnsupportedError('gruppen');

  /// Einladung ([AttachKind.invite]) annehmen; liefert die ID.
  String groupJoin(Attach invite) => throw UnsupportedError('gruppen');

  /// An die Gruppe senden; [Sent.msgId] ist meine laufende Nummer.
  Sent groupSendText(String group, String text, {Extra wrap = const Extra()}) => throw UnsupportedError('gruppen');
  Sent groupSendSticker(String group, int sticker, {Extra wrap = const Extra()}) =>
      groupSendText(group, '[sticker:$sticker]', wrap: wrap);
  Sent groupSendAttach(String group, Attach a, {Extra wrap = const Extra()}) => throw UnsupportedError('gruppen');
  Sent groupSendTimer(String group, int minutes) => throw UnsupportedError('gruppen');

  void groupLeave(String group) {}
  void groupRemove(String group, String member) {}
  void groupMakeAdmin(String group, String member) {}

  /// Bis Nummer [seq] von [from] gelesen.
  void groupMarkRead(String group, String from, int seq) {}

  /// Wer hat meine Nachricht [seq] (je anderes Mitglied).
  List<GroupReceipt> groupReceipts(String group, int seq) => const [];

  /// WLAN: eigene Adressen (`ip:port`), leer ohne WLAN.
  List<String> get wlanAddresses => const [];

  /// WLAN-Nachbarn (IP-Adressen), z. B. um dort angebotene Karten zu finden.
  List<String> get lanHosts => const [];

  /// WLAN: von Hand mit einem Handy verbinden (`ip` oder `ip:port`).
  Future<bool> wlanConnect(String address) async => false;

  /// Meshtastic-Weg (Funkgeraet per Bluetooth), null wenn nicht moeglich.
  MeshtasticTransport? get meshtastic => null;

  /// Mit einem Meshtastic-Geraet koppeln und es fuer das naechste Mal merken.
  Future<void> meshtasticConnect(String device) async {}

  /// Meshtastic-Geraet trennen und vergessen.
  Future<void> meshtasticForget() async {}

  /// Zustand des Funks jetzt sichern (App geht in den Hintergrund).
  Future<void> persist() async {}

  Future<void> dispose() async {}
}

/// Zustellstand einer eigenen Nachricht. Reihenfolge = gespeicherter Index.
/// * waiting: noch auf diesem Handy
/// * inMesh: unterwegs, mindestens ein anderes Geraet hat sie
/// * delivered / read: beim Empfaenger angekommen / geoeffnet
/// * failed: nach [msgLife] ohne Quittung – nicht angekommen
enum Receipt { waiting, inMesh, delivered, read, failed }

/// So lange traegt das Netz eine Nachricht weiter (Kern: 24 h).
const msgLife = Duration(hours: 24);

/// Ab hier "unterwegs" mit Hinweis, dass das Netz weiter traegt.
const msgLongWay = Duration(hours: 1);

/// Eine Chat-Nachricht in der Ansicht.
class Msg {
  Msg(
      {required this.out,
      required this.text,
      required this.at,
      this.msgId = 0,
      this.hops = 0,
      this.bytes = 0,
      this.sticker,
      this.attach,
      this.from = '',
      this.wrap = const Extra(),
      this.timer});
  final bool out;

  /// Gruppen-Chat: Absender (Schluessel) einer fremden Nachricht; [msgId] ist seine laufende Nummer.
  final String from;
  final String text;
  final DateTime at;

  /// Nur nach einem Umzug aendert sie sich ([EvKind.renumbered]).
  int msgId;
  final int hops, bytes;
  final int? sticker;

  /// Aendert sich nur beim geteilten Standort ([LiveShares]).
  Attach? attach;

  /// Antwort auf ..., loescht sich nach ...
  Extra wrap;

  /// Keine Nachricht, sondern: der Chat loescht ab jetzt nach so vielen Minuten (0: nicht mehr).
  final int? timer;

  /// Ab dann wird geloescht (ms seit 1970); 0: die Zeit laeuft noch nicht.
  int until = 0;

  /// Die Zeit bis zum Loeschen beginnt: beim Absender mit dem Senden, beim
  /// Empfaenger mit dem Lesen.
  void startClock(DateTime now) {
    final t = wrap.ttl;
    if (t != null && until == 0) until = now.millisecondsSinceEpoch + t * 60000;
  }

  /// Bei Umfragen: Kontakt-Index (0 = ich) → gewaehlte Antwort.
  final votes = <int, int>{};

  /// Text fuer Chatliste.
  String get summary => timer != null ? tr.timerSet(timer!) : attach?.summary ?? (sticker != null ? '[sticker]' : place?.name ?? text);

  /// Ein geschickter Ort (siehe [PlaceNote]).
  PlaceNote? get place => attach == null && sticker == null ? PlaceNote.of(text) : null;
  Receipt receipt = Receipt.waiting;
  bool readByMe = false;

  /// Wann welcher Zustand erreicht wurde (Receipt-Index → ms seit 1970).
  final times = <int, int>{};

  /// Zustand setzen, wenn er weiter ist als der jetzige; mit Zeit.
  bool advance(Receipt r, DateTime at) {
    int rank(Receipt x) => switch (x) {
          Receipt.waiting => 0,
          Receipt.inMesh || Receipt.failed => 1,
          Receipt.delivered => 2,
          Receipt.read => 3,
        };
    // nie zurueck; "nicht angekommen" nur aus wartet/unterwegs, Quittung geht immer noch vor
    if (r == receipt || rank(r) < rank(receipt) || (rank(r) == rank(receipt) && r != Receipt.failed)) return false;
    if (r == Receipt.read && !times.containsKey(Receipt.delivered.index)) {
      times[Receipt.delivered.index] = at.millisecondsSinceEpoch;
    }
    if (rank(r) >= 2 && !times.containsKey(Receipt.inMesh.index)) times[Receipt.inMesh.index] = at.millisecondsSinceEpoch;
    receipt = r;
    times[r.index] = at.millisecondsSinceEpoch;
    return true;
  }

  DateTime? timeOf(Receipt r) => times[r.index] == null ? null : DateTime.fromMillisecondsSinceEpoch(times[r.index]!);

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
        if (from.isNotEmpty) 'f': from,
        'q': ?wrap.reply,
        if (wrap.replyKey.isNotEmpty) 'qk': wrap.replyKey,
        'tl': ?wrap.ttl,
        if (until > 0) 'un': until,
        'tm': ?timer,
        if (times.isNotEmpty) 'ts': {for (final e in times.entries) '${e.key}': e.value},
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
        from: j['f'] as String? ?? '',
        wrap: Extra(reply: j['q'] as int?, replyKey: j['qk'] as String? ?? '', ttl: j['tl'] as int?),
        timer: j['tm'] as int?,
      )
        ..until = j['un'] as int? ?? 0
        ..votes.addAll({for (final e in ((j['v'] as Map<String, dynamic>?) ?? const {}).entries) int.parse(e.key): e.value as int})
        ..receipt = Receipt.values[j['r'] as int]
        ..readByMe = j['rm'] as bool
        ..times.addAll({for (final e in ((j['ts'] as Map<String, dynamic>?) ?? const {}).entries) int.parse(e.key): e.value as int});
}

/// Einstellungen eines Chats; bleiben auf diesem Handy.
class ChatSet {
  /// Keine Mitteilungen.
  bool mute = false;

  /// Nachrichten loeschen sich nach so vielen Minuten; 0: nein, null: nie eingestellt.
  int? ttl;

  /// Hier geloeschte fremde Nachrichten (`nummer:absender`): bietet ein Nachbar
  /// sie nach einem Absturz noch einmal an, kommen sie nicht wieder.
  final dead = <String>[];
  static const deadMax = 200;

  void bury(Msg m) {
    dead.add('${m.msgId}:${m.from}');
    // es kommen noch Staende nach
    if (m.attach case final a? when a.kind == AttachKind.live) dead.add('live${a.num}:${m.from}');
    if (dead.length > deadMax) dead.removeRange(0, dead.length - deadMax);
  }

  Map<String, Object> toJson() => {if (mute) 'm': true, 't': ?ttl, if (dead.isNotEmpty) 'd': dead};

  static ChatSet fromJson(Map<String, dynamic> j) => ChatSet()
    ..mute = j['m'] == true
    ..ttl = j['t'] as int?
    ..dead.addAll((j['d'] as List<dynamic>? ?? const []).cast<String>());
}

/// Wie lange Nachrichten bleiben koennen (Minuten; 0: fuer immer).
const ttlChoices = [0, 60, 24 * 60, 7 * 24 * 60];

const _stickerRe = r'^\[sticker:(\d+)\]$';

/// Ein Ort aus der Kartensuche.
class FoundPlace {
  const FoundPlace({required this.lat, required this.lon, required this.name, required this.kind, required this.sign, this.wide = false});
  final double lat, lon;

  /// `engel-apotheke` und `apotheke` bzw. `straße · mainz`.
  final String name, kind;

  /// Zeichen auf der Karte.
  final String sign;

  /// Ein ganzer Ort: weiter weg ansehen.
  final bool wide;
}

/// Haelt Chats und laesst den Kern im Takt laufen.
/// Mit [store] werden Chats gespeichert (Schluessel = oeffentlicher Schluessel des Kontakts).
class ChatStore extends ChangeNotifier {
  ChatStore(this.backend, {this.autoTick = true, this.store, DateTime Function()? clock}) : clock = clock ?? DateTime.now {
    _lastTick = this.clock();
    if (autoTick) {
      backend.onWake = wake;
      _schedule();
    }
    _refreshSafes();
    _refreshMap();
    _refreshGroups();
  }

  final Backend backend;
  final bool autoTick;
  final KeyValueStore? store;
  final DateTime Function() clock;
  Timer? _timer, _save;

  /// Standort fuer eine Weile teilen.
  late final live = LiveShares(this);
  final chats = <int, List<Msg>>{};
  final typing = <int>{};
  int? open;

  /// Gespeicherter Stand je Chat (`c:<Schluessel>`, `g:<Gruppe>`): nur was sich
  /// geaendert hat, wird geschrieben.
  final _written = <String, int>{};

  /// Chats, deren Datei schon gelesen ist (neue Kontakte: noch nicht).
  final _loaded = <String>{};
  String _listed = '{"g":{}}';

  /// Es gibt noch die eine grosse Datei aelterer Versionen.
  bool _legacy = false;
  Future<void> _writing = Future.value();

  /// So viele Nachrichten je Chat bleiben gespeichert.
  static const keepMsgs = 500;

  /// Datei eines Chats; [tag] aus [Backend.fileTag].
  static String fileOf(String tag) => 'chat.$tag';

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
  ({double lat, double lon, double acc})? get here => _here;
  set here(({double lat, double lon, double acc})? h) {
    _here = h;
    if (h != null) backend.setArea(h.lat, h.lon);
  }

  ({double lat, double lon, double acc})? _here;

  /// Gewuenschter Kartenausschnitt (z. B. aus einer Chat-Blase); die Karte holt ihn ab.
  ({double lat, double lon})? mapFocus;

  /// Treffer der Kartensuche: bleibt auf der Karte, bis man ihn schliesst.
  FoundPlace? found;
  String mapQuery = '';

  /// Kartenausschnitt vor der Suche; nach dem Zurueck wieder da.
  ({double lat, double lon, double zoom})? mapCam;

  /// Hierfuer die genaue Umgebungskarte laden (aus der Suche).
  ({double lat, double lon})? mapLoadAt;

  /// Ort auf der Karte zeigen: schliesst den Chat, die Shell wechselt zur Karte.
  void showOnMap(double lat, double lon) {
    mapFocus = (lat: lat, lon: lon);
    open = null;
    notifyListeners();
  }

  List<Msg> of(int peer) => chats.putIfAbsent(peer, () => []);

  /// Eigenes Foto/Sprache wartet, und es ist nur LoRa da (dort geht es nicht).
  bool waitsOffLora(Msg m) =>
      m.out &&
      m.receipt == Receipt.waiting &&
      (m.attach?.kind == AttachKind.image || m.attach?.kind == AttachKind.voice) &&
      backend.onlyLora;

  /// Nachrichten zum Anzeigen: in Gruppen ohne die von Blockierten. Sie bleiben
  /// gespeichert und sind wieder da, wenn die Blockierung aufgehoben wird.
  List<Msg> shown(int peer) {
    final l = of(peer);
    if (!isGroup(peer)) return l;
    final b = _blocked();
    return b.isEmpty ? l : [for (final m in l) if (!b.contains(m.from)) m];
  }

  Set<String> _blocked() => {for (final c in backend.contacts) if (c.blocked) c.key};

  int unread(int peer) => shown(peer).where((m) => !m.out && !m.readByMe).length;

  Msg? last(int peer) => shown(peer).lastOrNull;

  /// Gespeicherte Chats laden (nur im Funk-Modus).
  Future<void> load() async {
    await _loadPower();
    _syncSos();
    if (await store?.read('verified') case final v?) {
      try {
        verified.addAll((jsonDecode(v) as List<dynamic>).cast<String>());
      } catch (_) {
        // unlesbar: dann gilt niemand als geprueft
      }
    }
    final st = store;
    if (st == null) return;
    for (final e in (await readJson(st, 'chatset', <String, dynamic>{})).entries) {
      try {
        _sets[e.key] = ChatSet.fromJson(e.value as Map<String, dynamic>);
      } catch (_) {
        // unlesbar: Vorgaben
      }
    }
    // Gruppen-Chats (auch solche, aus denen ich entfernt wurde: der Verlauf bleibt)
    _refreshGroups();
    final list = await readJson(st, 'chatlist', <String, dynamic>{});
    _addGroupNames(list['g']);
    if (list.isNotEmpty) _listed = jsonEncode(list);
    // aeltere Versionen: alle Chats in einer Datei
    final raw = await st.read('chats');
    final old = raw == null ? const <String, dynamic>{} : await readJson(st, 'chats', <String, dynamic>{});
    _legacy = raw != null;
    for (final k in old.keys) {
      if (k.startsWith('g:')) groupPeer(k.substring(2));
    }
    _addGroupNames(old['gnames']);
    var bad = false;
    for (final id in _chatIds()) {
      if (await _loadChat(id)) continue;
      final l = old[id.startsWith('c:') ? id.substring(2) : id];
      if (l == null) continue;
      final (msgs, broken) = _parse(l);
      bad = bad || broken;
      chats[_peerOf(id)!] = msgs;
    }
    if (bad) await putAside(st, 'chats', raw!);
    _purge();
    await live.load();
    if (_legacy) await flush();
    notifyListeners();
  }

  void _addGroupNames(Object? j) {
    if (j is! Map<String, dynamic>) return;
    for (final e in j.entries) {
      if (e.value case final String n) {
        groupPeer(e.key);
        _groupNames.putIfAbsent(e.key, () => n);
      }
    }
  }

  /// Eine unlesbare Nachricht kostet nur sich selbst, nicht den ganzen Verlauf
  /// (zweiter Wert: etwas war unlesbar).
  static (List<Msg>, bool) _parse(Object? l) {
    final out = <Msg>[];
    if (l is! List<dynamic>) return (out, true);
    var bad = false;
    for (final m in l) {
      try {
        out.add(Msg.fromJson(m as Map<String, dynamic>));
      } catch (_) {
        bad = true;
      }
    }
    return (out, bad);
  }

  List<String> _chatIds() => [
        for (final c in backend.contacts.skip(1))
          if (c.key.isNotEmpty) 'c:${c.key}',
        for (final g in _slotGroup.values) 'g:$g',
      ];

  int? _peerOf(String id) {
    final k = id.substring(2);
    if (id.startsWith('g:')) return _groupSlot[k];
    final i = backend.contacts.indexWhere((c) => c.key == k);
    return i > 0 ? i : null;
  }

  String _file(String id) => fileOf(backend.fileTag(id));

  /// Datei eines Chats lesen und vor das setzen, was inzwischen ankam.
  /// false: es gibt keine.
  Future<bool> _loadChat(String id) async {
    _loaded.add(id);
    final raw = await store!.read(_file(id));
    if (raw == null || raw.isEmpty) return false;
    var (msgs, bad) = (<Msg>[], true);
    try {
      (msgs, bad) = _parse(jsonDecode(raw));
    } on FormatException {
      // ganz unlesbar
    }
    if (bad) await putAside(store!, _file(id), raw);
    final p = _peerOf(id);
    if (p == null) return true;
    _written[id] = _stamp(msgs);
    of(p).insertAll(0, msgs);
    if (msgs.any((m) => m.until > 0)) _purgeAt = 0;
    return true;
  }

  /// Kennzahl ueber alles, was sich an einem Verlauf aendern kann.
  static int _stamp(List<Msg> l) {
    var h = l.length;
    for (final m in l) {
      h = Object.hash(h, m.msgId, m.at.millisecondsSinceEpoch, m.receipt.index, m.readByMe, m.times.length, m.until,
          m.votes.isEmpty ? 0 : Object.hashAllUnordered([for (final v in m.votes.entries) Object.hash(v.key, v.value)]));
    }
    return h;
  }

  /// Alles, was in eine Sicherung gehoert: Datei → Inhalt. Nachrichten, die sich
  /// selbst loeschen, bleiben draussen: sie kaemen sonst mit der Sicherung wieder.
  Map<String, String> backupFiles() => {
        for (final id in _chatIds())
          if (_peerOf(id) case final p?)
            if ([for (final m in chats[p] ?? const <Msg>[]) if (m.wrap.ttl == null) m] case final l when l.isNotEmpty)
              _file(id): jsonEncode([for (final m in l.length > keepMsgs ? l.sublist(l.length - keepMsgs) : l) m.toJson()]),
      };

  /// Geaenderte Chats jetzt sichern (App geht in den Hintergrund, Loeschen).
  Future<void> flush() {
    _save?.cancel();
    _save = null;
    return _writing = _writing.then((_) => _writeChats());
  }

  Future<void> _writeChats() async {
    final st = store;
    if (st == null) return;
    var ok = true;
    Future<void> tryTo(Future<void> Function() f, void Function() undo) async {
      try {
        await f();
      } catch (e) {
        // Speicher voll (Browser): beim naechsten Mal wieder versuchen
        debugPrint('chats: ${e.runtimeType}');
        ok = false;
        undo();
      }
    }

    // Browser: fuer beides zugleich ist oft kein Platz
    if (_legacy && kIsWeb) await tryTo(() => st.remove('chats'), () {});
    final live = <String>{};
    for (final id in _chatIds()) {
      // neuer Kontakt: vielleicht liegt sein Verlauf noch hier (Kontaktliste war unlesbar)
      if (!_loaded.contains(id) && await _loadChat(id)) notifyListeners();
      final p = _peerOf(id);
      final l = p == null ? null : chats[p];
      if (l == null || l.isEmpty) continue;
      live.add(id);
      final keep = l.length > keepMsgs ? l.sublist(l.length - keepMsgs) : l;
      final stamp = _stamp(keep), before = _written[id];
      if (stamp == before) continue;
      _written[id] = stamp;
      await tryTo(() => st.write(_file(id), jsonEncode([for (final m in keep) m.toJson()])),
          () => before == null ? _written.remove(id) : _written[id] = before);
    }
    for (final id in [..._written.keys]) {
      if (live.contains(id)) continue;
      final before = _written.remove(id)!;
      if (_peerOf(id) == null) _loaded.remove(id);
      await tryTo(() => st.remove(_file(id)), () => _written[id] = before);
    }
    final list = jsonEncode({
      'g': {
        for (final id in _slotGroup.values)
          id: ?_groupNames[id]
      }
    });
    if (list != _listed) {
      final before = _listed;
      _listed = list;
      await tryTo(() => st.write('chatlist', list), () => _listed = before);
    }
    if (_legacy && ok) await tryTo(() => st.remove('chats'), () {});
    if (ok) _legacy = false;
  }

  /// Nur die Anzeige: nichts zu senden, nichts zu speichern.
  void _show() => notifyListeners();

  void _changed() {
    notifyListeners();
    // eine Eingabe (senden, Modus ...) soll sofort raus, nicht erst beim naechsten Takt
    if (autoTick && !_ticking) wake();
    if (store != null) _save ??= Timer(const Duration(milliseconds: 500), () => unawaited(flush()));
  }

  /// Eigene Nachricht eintragen; meine Zeit bis zum Loeschen beginnt.
  Msg _mine(int peer, Sent s, {String text = '', int? sticker, Attach? attach, Extra wrap = const Extra(), int? timer}) {
    final now = clock();
    final m = Msg(
        out: true, text: text, at: now, msgId: s.msgId, bytes: s.wireBytes, sticker: sticker, attach: attach, wrap: wrap, timer: timer)
      ..times[Receipt.waiting.index] = now.millisecondsSinceEpoch;
    _startClock(m);
    of(peer).add(m);
    _sentToGroup(peer, m);
    _changed();
    return m;
  }

  /// Zusatz fuer eine neue Nachricht in diesem Chat: [reply] ist die Nachricht,
  /// auf die sie antwortet.
  Extra _wrap(int peer, Msg? reply) {
    final t = ttlOf(peer);
    return Extra(
      reply: reply?.msgId,
      replyKey: reply == null || !isGroup(peer) ? '' : _short(_author(reply)),
      ttl: t == 0 ? null : t,
    );
  }

  bool send(int peer, String text, {int? sticker, Msg? reply}) => _send(peer, text, sticker, _wrap(peer, reply)) != null;

  Msg? _send(int peer, String text, int? sticker, Extra w) {
    final Sent s;
    try {
      final g = _group(peer);
      s = g != null
          ? (sticker != null ? backend.groupSendSticker(g, sticker, wrap: w) : backend.groupSendText(g, text, wrap: w))
          : sticker != null
              ? backend.sendSticker(peer, sticker, wrap: w)
              : backend.sendText(peer, text, wrap: w);
    } catch (e) {
      debugPrint('senden fehlgeschlagen: $e');
      return null;
    }
    return _mine(peer, s, text: text, sticker: sticker, wrap: w);
  }

  /// Position, Treffpunkt, Umfrage, Foto, Sprache ... senden.
  Msg? sendAttach(int peer, Attach a, {Msg? reply}) => _sendAttach(peer, a, _wrap(peer, reply));

  Msg? _sendAttach(int peer, Attach a, Extra w) {
    final Sent s;
    try {
      final g = _group(peer);
      s = g != null ? backend.groupSendAttach(g, a, wrap: w) : backend.sendAttach(peer, a, wrap: w);
    } catch (e) {
      debugPrint('senden fehlgeschlagen: $e');
      return null;
    }
    return _mine(peer, s, attach: a, wrap: w);
  }

  /// Nicht angekommene Nachricht nochmal senden (neue Nachricht, die alte verschwindet).
  void resend(int peer, Msg m) {
    if (!m.out || m.receipt != Receipt.failed || m.attach?.kind == AttachKind.live) return;
    final l = of(peer);
    final i = l.indexOf(m);
    if (i < 0) return;
    l.removeAt(i);
    final t = ttlOf(peer);
    final w = Extra(reply: m.wrap.reply, replyKey: m.wrap.replyKey, ttl: t == 0 ? null : t);
    final n = m.timer != null
        ? _sendTimer(peer, m.timer!)
        : m.attach != null
            ? _sendAttach(peer, m.attach!, w)
            : _send(peer, m.text, m.sticker, w);
    if (n == null) l.insert(i, m);
    _changed();
  }

  // ------------------------------------------------- antworten, loeschen

  /// Schluessel des Absenders einer Gruppen-Nachricht.
  String _author(Msg m) => m.out ? backend.contacts.first.key : m.from;
  static String _short(String key) => key.length > 8 ? key.substring(0, 8) : key;

  /// Die Nachricht, auf die [m] antwortet; null, wenn sie hier nicht (mehr) ist.
  Msg? quoted(int peer, Msg m) {
    final id = m.wrap.reply;
    if (id == null) return null;
    final g = isGroup(peer);
    return shown(peer).reversed.where((x) => x.msgId == id && x.timer == null && (!g || _short(_author(x)) == m.wrap.replyKey)).firstOrNull;
  }

  /// Eine Nachricht auf diesem Handy loeschen. Eine eigene, die noch nicht
  /// ankam, wird auch nicht weiter gesendet.
  void deleteMsg(int peer, Msg m) {
    live.forget([m]);
    if (m.out && !isGroup(peer) && (m.receipt == Receipt.waiting || m.receipt == Receipt.inMesh)) backend.cancel(m.msgId);
    if (!of(peer).remove(m)) return;
    if (!m.out) {
      _setOf(peer).bury(m);
      _saveSets();
    }
    _changed();
    // nicht erst in einer halben Sekunde: weg ist weg
    unawaited(flush());
  }

  // --------------------------------------------- einstellungen je chat

  /// `c:<Schluessel>` oder `g:<Gruppe>` → Einstellungen.
  final _sets = <String, ChatSet>{};

  String _idOf(int peer) {
    if (_group(peer) case final g?) return 'g:$g';
    final c = backend.contacts[peer];
    return 'c:${c.key.isEmpty ? c.handle : c.key}';
  }

  ChatSet? _set(int peer) => peer >= backend.contacts.length || (peer < 0 && _group(peer) == null) ? null : _sets[_idOf(peer)];
  ChatSet _setOf(int peer) => _sets.putIfAbsent(_idOf(peer), ChatSet.new);
  void _saveSets() => unawaited(store?.write('chatset', jsonEncode({for (final e in _sets.entries) e.key: e.value.toJson()})) ??
      Future<void>.value());

  /// Stumm: keine Mitteilungen (Notrufe immer).
  bool muted(int peer) => _set(peer)?.mute ?? false;

  void setMuted(int peer, bool on) {
    _setOf(peer).mute = on;
    _saveSets();
    notifyListeners();
  }

  /// Nachrichten loeschen sich nach so vielen Minuten; 0: nein.
  int ttlOf(int peer) => _set(peer)?.ttl ?? 0;

  /// Fuer beide Seiten (Gruppe: alle) umstellen. false: ging nicht.
  bool setTtl(int peer, int minutes) => ttlOf(peer) == minutes || _sendTimer(peer, minutes) != null;

  Msg? _sendTimer(int peer, int minutes) {
    final Sent s;
    try {
      final g = _group(peer);
      s = g != null ? backend.groupSendTimer(g, minutes) : backend.sendTimer(peer, minutes);
    } catch (e) {
      debugPrint('timer fehlgeschlagen: $e');
      return null;
    }
    _gotTtl(peer, minutes);
    return _mine(peer, s, timer: minutes);
  }

  void _gotTtl(int peer, int minutes) {
    _setOf(peer).ttl = minutes;
    _saveSets();
  }

  /// Ankommende Nachricht: Einstellung uebernehmen. Wer spaeter in eine Gruppe
  /// kommt, kennt sie noch nicht und lernt sie von der ersten Nachricht.
  void _learnTtl(int peer, MeshEv e) {
    if (e.timer != null) {
      _gotTtl(peer, e.timer!);
    } else if (e.wrap.ttl != null && _set(peer)?.ttl == null) {
      _gotTtl(peer, e.wrap.ttl!);
    }
  }

  /// Wann die naechste Nachricht faellig ist (ms seit 1970).
  int? _purgeAt;

  void _startClock(Msg m) {
    // geteilter Standort: erst, wenn er zu Ende ist
    if (m.attach case final a? when a.kind == AttachKind.live && a.choice == 0) return;
    m.startClock(clock());
    if (m.until > 0 && m.until < (_purgeAt ?? 1 << 52)) _purgeAt = m.until;
  }

  /// Abgelaufene Nachrichten loeschen. Eigene bleiben, solange sie noch auf dem
  /// Weg sind: sonst erfuehre man nie, dass sie nicht ankamen.
  void _purge() {
    final now = clock(), ms = now.millisecondsSinceEpoch;
    int? next;
    var any = false, buried = false;
    for (final e in chats.entries) {
      e.value.removeWhere((m) {
        if (m.until == 0) return false;
        final under = m.out && (m.receipt == Receipt.waiting || m.receipt == Receipt.inMesh) && now.difference(m.at) < msgLife;
        if (m.until > ms || under) {
          // unterwegs: jede Minute wieder nachsehen ([_expire])
          if (!under && (next == null || m.until < next!)) next = m.until;
          return false;
        }
        any = true;
        if (!m.out && (e.key < 0 || e.key < backend.contacts.length)) {
          _setOf(e.key).bury(m);
          buried = true;
        }
        return true;
      });
    }
    _purgeAt = next;
    if (buried) _saveSets();
    if (!any) return;
    _changed();
    unawaited(flush());
  }

  // ------------------------------------------------------------- suchen

  /// Treffer in allen Chats, neueste zuerst; dazu Kontakte und Gruppen, deren
  /// Name passt. Alle Woerter muessen vorkommen.
  ({List<int> chats, List<(int, Msg)> msgs}) search(String query, {int max = 100}) {
    final words = _fold(query).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return (chats: const [], msgs: const []);
    bool hit(String t) {
      final f = _fold(t);
      return words.every(f.contains);
    }

    final peers = [...groupChats, for (final c in backend.contacts.skip(1)) c.index];
    final msgs = <(int, Msg)>[
      for (final p in peers)
        for (final m in shown(p))
          if (m.timer == null && m.sticker == null && hit([m.summary, ...?m.attach?.options].join(' '))) (p, m),
    ]..sort((x, y) => y.$2.at.compareTo(x.$2.at));
    return (
      chats: [for (final p in peers) if (hit(isGroup(p) ? groupName(p) : backend.contacts[p].handle)) p],
      msgs: msgs.length > max ? msgs.sublist(0, max) : msgs,
    );
  }

  /// Gross/klein und Akzente egal ("Muller" findet "müller").
  static String _fold(String s) =>
      [for (final r in s.toLowerCase().runes) if (r != 0x307) _plain[r] ?? String.fromCharCode(r)].join();

  static final _plain = {
    for (final (to, from) in const [
      ('a', 'àáâãäå'), ('c', 'ç'), ('e', 'èéêë'), ('i', 'ìíîïı'), ('n', 'ñ'), ('o', 'òóôõöø'), ('u', 'ùúûü'), //
      ('y', 'ýÿ'), ('g', 'ğ'), ('s', 'ş'), ('oe', 'œ'), ('ae', 'æ'), ('ss', 'ß'),
    ])
      for (final r in from.runes) r: to,
  };

  /// Nachricht, zu der der Chat springen soll (aus der Suche, aus einem Zitat).
  Msg? target;

  void openAt(int peer, Msg m) {
    target = m;
    openChat(peer);
  }

  /// Schon lange unterwegs (Hinweis wird angezeigt).
  final _longWay = Set<Msg>.identity();

  /// Eigene Nachrichten, die zu lange ohne Quittung sind: nicht angekommen.
  /// Neu "lange unterwegs": Ansicht auffrischen.
  void _expire() {
    final now = clock();
    var any = false, show = false;
    // Gruppen-Nachrichten verfallen nicht: Mitglieder holen sie bis zu 7 Tage nach
    for (final l in [for (final e in chats.entries) if (e.key > 0) e.value]) {
      for (final m in l) {
        if (!m.out) continue;
        if ((m.receipt == Receipt.waiting || m.receipt == Receipt.inMesh) && now.difference(m.at) >= msgLife) {
          any = m.advance(Receipt.failed, now) || any;
        } else if (m.receipt == Receipt.inMesh && now.difference(m.timeOf(Receipt.inMesh) ?? m.at) >= msgLongWay) {
          show = _longWay.add(m) || show;
        }
      }
    }
    _longWay.removeWhere((m) => m.receipt != Receipt.inMesh);
    _purge();
    if (any) {
      _changed();
    } else if (show) {
      notifyListeners();
    }
  }

  /// In einer Umfrage abstimmen (eigene oder fremde).
  void vote(int peer, Msg poll, int choice) {
    final a = poll.attach;
    if (a == null || a.kind != AttachKind.poll || choice < 0 || choice >= a.options.length) return;
    if (poll.votes[0] == choice) return;
    poll.votes[0] = choice;
    try {
      final g = _group(peer);
      g != null ? backend.groupSendAttach(g, Attach.vote(a.num, choice)) : backend.sendAttach(peer, Attach.vote(a.num, choice));
    } catch (e) {
      debugPrint('stimme fehlgeschlagen: $e');
    }
    _changed();
  }

  /// Notruf an alle senden. Ein erneuter Notruf ersetzt den eigenen alten
  /// in der Liste (mit Zaehler), statt sie zu verlaengern. Bis zur Entwarnung
  /// wiederholt er sich alle [sosRepeat] mit frischer Position und Akkustand.
  int sendSos(double lat, double lon, double accM, int code, {int? battery}) {
    if (battery != null) _sosBattery = battery;
    final id = backend.sendSos(lat, lon, accM, code, battery: battery ?? _sosBattery);
    _sosLast = clock();
    _sosCode = code;
    _addSos(SosAlert(
        mine: true,
        peer: 0,
        hops: 0,
        at: clock(),
        attach: Attach(AttachKind.sos,
            lat: lat,
            lon: lon,
            accM: accM,
            num: code,
            battery: battery ?? _sosBattery,
            key: backend.contacts.first.key,
            timeS: clock().millisecondsSinceEpoch ~/ 1000)));
    _syncSos();
    _changed();
    return id;
  }

  // ---------------------------------------------------------- rueckkanal zum notruf

  /// So oft wiederholt sich ein laufender Notruf.
  static const sosRepeat = Duration(minutes: 5);
  DateTime? _sosLast;
  int _sosCode = 0;
  int? _sosBattery;
  bool _refixing = false;

  /// Frische Position bzw. Akkustand fuer Wiederholungen (setzt die Sitzung).
  Future<({double lat, double lon, double acc})?> Function()? locate;
  Future<int?> Function()? battery;

  /// Mein Notruf (auch nach der Entwarnung, bis er verfaellt), sonst null.
  SosAlert? get mySos => sos.where((a) => a.mine).lastOrNull;

  /// Mein Notruf laeuft (keine Entwarnung).
  bool get sosActive => mySos != null && !mySos!.ended;

  /// Fremde Notrufe, die noch laufen.
  List<SosAlert> get openSos => sos.where((a) => !a.mine && !a.ended).toList();

  /// Ist etwas los? Dann zeigt die Chatliste oben die Lage. Im Alltag nicht.
  bool get crisis => openSos.isNotEmpty || safes.isNotEmpty || seekingMe != null || sosActive || mySafeKey != null;

  /// Lage aufgeklappt. Standard: zugeklappt (eine unauffaellige Zeile).
  bool lageOpen = false;

  void setLageOpen(bool on) {
    lageOpen = on;
    notifyListeners();
  }

  /// Meine "ich komme"-Meldung zu einem Notruf, sonst null.
  SosHelper? myComing(SosAlert a) {
    final me = backend.contacts.first.key;
    return a.coming.where((h) => h.key == me).firstOrNull;
  }

  /// Notruf wiederholen: Position und Akku frisch holen, sonst die letzten.
  Future<void> _repeatSos() async {
    _refixing = true;
    _sosLast = clock();
    try {
      final f = await locate?.call();
      if (f != null) here = f;
      final b = await battery?.call();
      if (b != null) _sosBattery = b;
    } catch (_) {}
    _refixing = false;
    final m = mySos;
    if (m == null || m.ended || buried != null) return;
    final h = here;
    sendSos(h?.lat ?? m.attach.lat, h?.lon ?? m.attach.lon, h?.acc ?? m.attach.accM, _sosCode);
  }

  /// "SOS beenden": Entwarnung an alle (als "ich bin in sicherheit").
  void endSos() {
    stopBuried();
    final me = backend.contacts.first;
    // unsichtbar: ohne Namen
    sendSafe(0, 0, backend.protect >= Protect.hidden ? '' : me.name);
    _syncSos();
    _changed();
  }

  /// "Ich komme" (an alle). [etaMin] 0 = ohne Zeit; [at] = eigener Standort, nur auf Wunsch.
  void comeTo(SosAlert a, int etaMin, {({double lat, double lon})? at}) {
    if (a.mine || a.attach.key.isEmpty) return;
    backend.sendComing(a.attach.key, etaMin, at: at);
    _syncSos();
    _changed();
  }

  /// Chat mit dem Absender eines Notrufs; ohne Kontakt wird er vorlaeufiger
  /// Kontakt. Liefert den Kontakt-Index oder -1.
  int replyTo(SosAlert a) {
    if (a.mine) return -1;
    if (a.peer > 0) return a.peer;
    final c = backend.contacts;
    final known = c.indexWhere((x) => x.key.isNotEmpty && x.key == a.attach.key);
    if (known > 0) return known;
    final i = backend.sosContact(a.attach.key);
    if (i > 0) a.peer = i;
    _changed();
    return i;
  }

  /// Kontakt aus einem Kontakt-Link aufnehmen; liefert den Kontakt-Index oder -1.
  int linkContact(LinkCard card) {
    final int i;
    try {
      i = backend.linkContact(card);
    } catch (e) {
      debugPrint('kontakt-link: $e');
      return -1;
    }
    _changed();
    return i;
  }

  /// Vorlaeufigen Kontakt (aus einem Notruf, ueber meinen Link) dauerhaft behalten.
  void keepContact(int peer) {
    backend.keepContact(peer);
    _changed();
  }

  /// Liste mit dem Kern abgleichen: "gehoert", "ich komme", Entwarnung,
  /// neueste Position und Akku; nach einem Neustart auch die Notrufe selbst.
  void _syncSos() {
    final List<SosInfo> l;
    try {
      l = backend.sosList;
    } catch (_) {
      return;
    }
    if (l.isEmpty) return;
    for (final i in l) {
      var a = sos.where((o) => i.mine ? o.mine : !o.mine && o.attach.key == i.key).firstOrNull;
      final att = Attach(AttachKind.sos,
          lat: i.lat, lon: i.lon, accM: i.accM, num: i.code, timeS: i.timeS, battery: i.battery, key: i.key);
      if (a == null) {
        final p = backend.contacts.indexWhere((c) => c.key == i.key);
        a = SosAlert(
            mine: i.mine, peer: p > 0 ? p : 0, hops: i.hops, at: DateTime.fromMillisecondsSinceEpoch(i.timeS * 1000), attach: att)
          ..seen = true;
        sos.add(a);
      } else {
        a.attach = att;
        if (!i.mine) a.hops = i.hops;
      }
      a
        ..count = i.count
        ..heard = i.heard
        ..coming = i.coming
        ..endedS = i.endedS;
      if (i.mine && _sosLast == null) {
        _sosLast = DateTime.fromMillisecondsSinceEpoch(i.timeS * 1000);
        _sosCode = i.code;
        _sosBattery ??= i.battery;
      }
    }
    // was der Kern nicht mehr kennt (72 h nach der Entwarnung), faellt weg
    sos.removeWhere((o) => o.mine ? !l.any((i) => i.mine) : o.attach.key.isNotEmpty && !l.any((i) => !i.mine && i.key == o.attach.key));
    sos.sort((x, y) => x.attach.timeS.compareTo(y.attach.timeS));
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
    // unsichtbar: sofort nichts mehr teilen
    if (mode >= Protect.hidden) live.endAll();
    backend.setProtect(mode);
    _changed();
  }

  bool get quietBlink => backend.quietBlink;

  void setQuietBlink(bool on) {
    backend.setQuietBlink(on);
    _changed();
  }

  bool get netOn => backend.netOn;

  void setNetOn(bool on) {
    backend.setNetOn(on);
    _changed();
  }

  bool get netMobile => backend.netMobile;

  void setNetMobile(bool on) {
    backend.setNetMobile(on);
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
    sendSos(b.lat, b.lon, b.accM, sosBuriedCode, battery: b.level);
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

  /// Nachbarn als Kontakt aufnehmen. [compared]: der Code wurde auf beiden
  /// Handys verglichen, der Kontakt gilt als geprueft.
  void addContact(String key, {bool compared = false}) {
    backend.addContact(key);
    if (compared) setVerified(key);
    _changed();
  }

  /// Schluessel, deren Fingerabdruck persoenlich verglichen wurde.
  final verified = <String>{};

  void setVerified(String key) {
    if (key.isEmpty || !verified.add(key)) return;
    _saveVerified();
    notifyListeners();
  }

  void _saveVerified() => unawaited(store?.write('verified', jsonEncode([...verified])) ?? Future<void>.value());

  /// Verlauf mit einem Kontakt auf diesem Handy loeschen.
  void clearChat(int peer) {
    live.forget(of(peer));
    chats.remove(peer);
    _changed();
  }

  /// Kontakt und Verlauf loeschen. Rueckgaengig: neu hinzufuegen (der Verlauf
  /// bleibt weg).
  void removeContact(int peer) {
    final c = backend.contacts;
    if (peer <= 0 || peer >= c.length) return;
    final key = c[peer].key;
    live.forget(of(peer));
    if (_sets.remove(_idOf(peer)) != null) _saveSets();
    backend.removeContact(peer);
    // die folgenden Kontakte sind einen Platz aufgerueckt
    int? at(int p) => p == peer
        ? null
        : p > peer && p < _strangers
            ? p - 1
            : p;
    final old = Map.of(chats);
    chats.clear();
    for (final e in old.entries) {
      final p = at(e.key);
      if (p == null) continue;
      chats[p] = e.value;
      for (final m in e.value) {
        if (!m.votes.keys.any((k) => k >= peer)) continue;
        final v = Map.of(m.votes);
        m.votes.clear();
        for (final x in v.entries) {
          m.votes[at(x.key) ?? _stranger(key)] = x.value;
        }
      }
    }
    final typed = [for (final p in typing) ?at(p)];
    typing
      ..clear()
      ..addAll(typed);
    safePeer
      ..removeWhere((_, p) => p == peer)
      ..updateAll((_, p) => at(p)!);
    for (final a in sos) {
      a.peer = at(a.peer) ?? 0;
    }
    if (open case final o?) open = at(o);
    if (verified.remove(key)) _saveVerified();
    _changed();
    // nicht erst in einer halben Sekunde: weg ist weg
    unawaited(flush());
  }

  /// Blockieren oder wieder zulassen: Kontakt und Verlauf bleiben.
  void setBlocked(int peer, bool on) {
    if (on) live.forget(of(peer));
    backend.setBlocked(peer, on);
    if (on) typing.remove(peer);
    _changed();
  }

  /// Eigenes Profil aendern (Name, Logo).
  void setProfile(String name, int logoStyle, int logoVariant) {
    backend.setProfile(name, logoStyle, logoVariant);
    _changed();
  }

  void openChat(int? peer) {
    open = peer;
    if (peer == null) target = null;
    if (peer != null) _readAll(peer);
    _changed();
  }

  void _readAll(int peer) {
    final g = _group(peer);
    final upTo = <String, int>{};
    // einem Blockierten nicht verraten, dass ich seine alten Nachrichten oeffne
    final quiet = g == null && peer < backend.contacts.length && backend.contacts[peer].blocked;
    for (final m in shown(peer)) {
      if (!m.out && !m.readByMe) {
        m.readByMe = true;
        _startClock(m);
        if (g == null) {
          if (!quiet) backend.markRead(m.msgId);
        } else if (m.msgId > (upTo[m.from] ?? 0)) {
          upTo[m.from] = m.msgId;
        }
      }
    }
    for (final e in upTo.entries) {
      try {
        backend.groupMarkRead(g!, e.key, e.value);
      } catch (_) {}
    }
  }

  // ---------------------------------------------------------------- gruppen

  /// Gruppen-Chats haben negative Nummern (-1, -2 ...), Kontakte positive.
  final _groupSlot = <String, int>{};
  final _slotGroup = <int, String>{};
  int _nextSlot = -1;

  /// Meine Gruppen (Quelle: Kern).
  List<GroupInfo> groups = const [];

  /// Aus diesen Gruppen wurde ich entfernt (Gruppen-Chat → von wem).
  final removedBy = <int, String>{};

  static bool isGroup(int peer) => peer < 0;

  /// Chat-Nummer einer Gruppe (wird beim ersten Mal vergeben).
  int groupPeer(String id) {
    final p = _groupSlot[id];
    if (p != null) return p;
    _groupSlot[id] = _nextSlot;
    _slotGroup[_nextSlot] = id;
    return _nextSlot--;
  }

  String? _group(int peer) => peer < 0 ? _slotGroup[peer] : null;

  /// Gruppe eines Gruppen-Chats; null, wenn ich (nicht mehr) Mitglied bin.
  GroupInfo? groupOf(int peer) {
    final id = _group(peer);
    return id == null ? null : groups.where((g) => g.id == id).firstOrNull;
  }

  /// Alle Gruppen-Chats, die aelteste Gruppe zuerst (auch verlassene mit Verlauf).
  List<int> get groupChats => [
        for (final p in _slotGroup.keys.toList()..sort((a, b) => b.compareTo(a)))
          if (groupOf(p) != null || of(p).isNotEmpty) p
      ];

  void _refreshGroups() {
    try {
      groups = backend.groups;
    } catch (_) {
      return;
    }
    for (final g in groups) {
      groupPeer(g.id);
      _groupNames[g.id] = g.name;
    }
  }

  /// Namen der Gruppen (bleiben fuer den Verlauf, auch nach dem Entfernen).
  final _groupNames = <String, String>{};

  String groupName(int peer) {
    final id = _group(peer);
    return groupOf(peer)?.name ?? (id == null ? null : _groupNames[id]) ?? tr.groupTag;
  }

  /// Neue Gruppe gruenden und Kontakte einladen; liefert den Gruppen-Chat.
  int? createGroup(String name, Iterable<int> invite) {
    final n = name.trim();
    if (n.isEmpty) return null;
    final String id;
    try {
      id = backend.groupCreate(n);
    } catch (e) {
      debugPrint('gruppe fehlgeschlagen: $e');
      return null;
    }
    _refreshGroups();
    final p = groupPeer(id);
    for (final c in invite) {
      inviteToGroup(p, c);
    }
    _changed();
    return p;
  }

  /// Kontakt in eine Gruppe einladen: als Nachricht im 1:1-Chat.
  bool inviteToGroup(int group, int peer) {
    final id = _group(group), g = groupOf(group);
    if (id == null || g == null || g.full || peer <= 0) return false;
    final Sent s;
    try {
      s = backend.groupInvite(id, peer);
    } catch (e) {
      debugPrint('einladung fehlgeschlagen: $e');
      return false;
    }
    _mine(peer, s, attach: Attach(AttachKind.invite, text: g.name, num: g.members.length, key: id));
    return true;
  }

  /// Einladung annehmen; liefert den Gruppen-Chat oder null.
  int? joinGroup(Attach invite) {
    if (invite.kind != AttachKind.invite) return null;
    try {
      final id = backend.groupJoin(invite);
      _refreshGroups();
      final p = groupPeer(id);
      removedBy.remove(p);
      _changed();
      return p;
    } catch (e) {
      debugPrint('beitreten fehlgeschlagen: $e');
      return null;
    }
  }

  /// Schon Mitglied der Gruppe dieser Einladung? Dann ihr Chat.
  int? joinedGroup(Attach invite) {
    final p = _groupSlot[invite.key];
    return p != null && groupOf(p) != null ? p : null;
  }

  /// Austreten: die Gruppe und ihr Verlauf verschwinden hier.
  void leaveGroup(int peer) {
    final id = _group(peer);
    if (id == null) return;
    live.forget(of(peer));
    try {
      if (groupOf(peer) != null) backend.groupLeave(id);
    } catch (e) {
      debugPrint('austreten fehlgeschlagen: $e');
    }
    _refreshGroups();
    if (_sets.remove(_idOf(peer)) != null) _saveSets();
    chats.remove(peer);
    removedBy.remove(peer);
    _slotGroup.remove(peer);
    _groupSlot.remove(id);
    if (open == peer) open = null;
    _changed();
  }

  /// Mitglied entfernen (nur Admins).
  void removeMember(int peer, String key) {
    final id = _group(peer);
    if (id == null) return;
    try {
      backend.groupRemove(id, key);
    } catch (e) {
      debugPrint('entfernen fehlgeschlagen: $e');
    }
    _refreshGroups();
    _changed();
  }

  /// Mitglied zum Admin machen (nur Admins).
  void makeAdmin(int peer, String key) {
    final id = _group(peer);
    if (id == null) return;
    try {
      backend.groupMakeAdmin(id, key);
    } catch (e) {
      debugPrint('admin fehlgeschlagen: $e');
    }
    _refreshGroups();
    _changed();
  }

  /// Zustellstand meiner Gruppen-Nachricht [m]: bei wem angekommen, wer hat gelesen.
  List<GroupReceipt> groupReceipts(int peer, Msg m) {
    final id = _group(peer);
    if (id == null || !m.out) return const [];
    try {
      return backend.groupReceipts(id, m.msgId);
    } catch (_) {
      return const [];
    }
  }

  /// Name eines Gruppenmitglieds: Kontakt, Name aus der Gruppe oder unbekannt#xxxx.
  String memberName(int peer, String key) {
    final c = backend.contacts;
    if (c.isNotEmpty && c.first.key == key) return tr.you;
    final k = c.where((x) => x.key.isNotEmpty && x.key == key).firstOrNull;
    if (k != null) return k.handle;
    final m = groupOf(peer)?.member(key);
    if (m != null && m.handle.isNotEmpty) return m.handle;
    return '${tr.unknown}#${key.length >= 4 ? key.substring(0, 4) : '????'}';
  }

  /// Eine eigene Gruppen-Nachricht ist sofort bei allen in Reichweite.
  void _sentToGroup(int peer, Msg m) {
    if (peer < 0 && backend.connected) m.advance(Receipt.inMesh, clock());
  }

  /// Stimme in einer Gruppen-Umfrage: Kontakt-Index, sonst eine Zahl aus dem Schluessel.
  int _voter(String key) {
    final i = backend.contacts.indexWhere((c) => c.key.isNotEmpty && c.key == key);
    return i > 0 ? i : _stranger(key);
  }

  static const _strangers = 1000;
  static int _stranger(String key) => _strangers + (key.hashCode & 0xffffff);

  /// Schon da? Nach einem Absturz fehlt dem Kern bis zu einer Minute, dann
  /// bieten ihm Nachbarn dieselbe Nachricht noch einmal an.
  bool _twice(int peer, MeshEv e) {
    final l = of(peer);
    return l.reversed.take(200).any((m) => !m.out && m.msgId == e.msgId && m.from == e.from) ||
        (_set(peer)?.dead.contains('${e.msgId}:${e.from}') ?? false);
  }

  Msg? _groupMessage(MeshEv e) {
    final p = groupPeer(e.group);
    // Gruppe noch nicht bekannt (Aenderung kommt erst danach): jetzt lesen
    if (groupOf(p) == null) _refreshGroups();
    final l = of(p);
    final v = e.attach;
    if (v?.kind == AttachKind.live) {
      final m = live.got(p, e);
      if (m != null && open == p) _readAll(p);
      return m == null || _blocked().contains(e.from) ? null : m;
    }
    if (v?.kind == AttachKind.vote) {
      for (final m in l.reversed) {
        if (m.attach?.kind == AttachKind.poll && m.attach!.num == v!.num && v.choice < m.attach!.options.length) {
          m.votes[_voter(e.from)] = v.choice;
          break;
        }
      }
      return null;
    }
    if (_twice(p, e)) return null;
    if (!_blocked().contains(e.from)) _learnTtl(p, e);
    final st = e.attach == null ? (e.sticker ?? int.tryParse(RegExp(_stickerRe).firstMatch(e.text)?.group(1) ?? '')) : null;
    // nachgeholte Nachrichten an ihrer Zeit einsortieren (hoechstens bis jetzt)
    final now = clock();
    var at = e.timeS > 0 ? DateTime.fromMillisecondsSinceEpoch(e.timeS * 1000) : now;
    if (at.isAfter(now)) at = now;
    final m = Msg(
        out: false,
        text: e.attach != null || st != null ? '' : e.text,
        sticker: st,
        attach: e.attach,
        at: at,
        msgId: e.msgId,
        hops: e.hops,
        from: e.from,
        wrap: e.wrap,
        timer: e.timer);
    var i = l.length;
    while (i > 0 && l[i - 1].at.isAfter(at)) {
      i--;
    }
    l.insert(i, m);
    if (open == p) _readAll(p);
    return _blocked().contains(e.from) ? null : m;
  }

  /// Meine Nachricht hat nach einem Umzug eine andere Nummer (auch in Antworten darauf).
  void _renumbered(MeshEv e) {
    final me = _short(backend.contacts.first.key);
    for (final m in of(groupPeer(e.group))) {
      if (m.out && m.msgId == e.msgId) m.msgId = e.hops;
      final w = m.wrap;
      if (w.reply == e.msgId && w.replyKey == me) m.wrap = Extra(reply: e.hops, replyKey: me, ttl: w.ttl);
    }
  }

  /// Zustellstand eigener Gruppen-Nachrichten aus dem Kern: angekommen,
  /// sobald es einer hat; gelesen, wenn alle gelesen haben.
  void _syncGroupReceipts() {
    for (final p in _slotGroup.keys) {
      if (groupOf(p) == null) continue;
      final l = of(p);
      var n = 0;
      for (final m in l.reversed) {
        if (!m.out) continue;
        if (++n > 100) break;
        if (m.receipt == Receipt.read) continue;
        final r = groupReceipts(p, m);
        if (r.isEmpty) continue;
        if (r.every((x) => x.read)) {
          m.advance(Receipt.read, clock());
        } else if (r.any((x) => x.delivered)) {
          m.advance(Receipt.delivered, clock());
        }
      }
    }
  }

  // ------------------------------------------------------------------ takt

  /// Laengster Schlaf ohne Anlass: sichtbar, im Hintergrund, im Durchhalte-Modus.
  static const sleepForeground = Duration(seconds: 2);
  static const sleepBackground = Duration(seconds: 10);
  static const sleepEndurance = Duration(seconds: 30);

  /// Ab diesem Akkustand (Prozent) schlaegt die App den Durchhalte-Modus einmal vor.
  static const enduranceHintAt = 20;
  static const batteryEvery = Duration(minutes: 5);

  late DateTime _lastTick;
  bool _ticking = false, _wakeQueued = false;
  DateTime? _batteryChecked;
  final _wakes = <DateTime>[];

  bool _foreground = true;
  bool _endurance = false;

  /// Durchhalte-Modus wurde schon vorgeschlagen (bis der Akku wieder ueber 50 % ist).
  bool _hinted = false;

  /// Hinweis "Akku knapp, Durchhalte-Modus?" anzeigen.
  bool enduranceHint = false;

  /// Animationen an/aus (setzt die Sitzung auf den gemeinsamen Animationstakt).
  void Function(bool on)? onAnimate;

  /// Mitteilung bei neuer Nachricht, solange die App nicht sichtbar ist
  /// (Chat-Kennung, Titel, Text). Im Schutzmodus "unsichtbar" nie.
  Future<void> Function(String thread, String title, String text)? onNotify;

  void _notify(List<(int, Msg)> fresh, List<SosAlert> sosNew, List<int> linked) {
    final n = onNotify;
    if (n == null || _foreground || protect >= Protect.hidden) return;
    for (final a in sosNew) {
      n('sos', 'S O S', a.peer > 0 ? '${backend.contacts[a.peer].handle} · ${tr.lageSos(1)}' : tr.lageSos(1));
    }
    for (final p in linked) {
      final c = backend.contacts[p];
      n('c:${c.key}', c.handle, tr.linkUsed);
    }
    for (final (p, m) in fresh) {
      if (muted(p)) continue;
      if (p < 0) {
        n('g:${_group(p)}', groupName(p), '${memberName(p, m.from)}: ${m.summary}');
      } else if (p < backend.contacts.length) {
        n('c:${backend.contacts[p].key}', backend.contacts[p].handle, m.summary);
      }
    }
  }

  /// App sichtbar (die Sitzung setzt das aus dem Lebenszyklus).
  bool get foreground => _foreground;
  set foreground(bool v) {
    if (v == _foreground) return;
    _foreground = v;
    _applyPower();
    wake();
  }

  /// Durchhalte-Modus: Funk sparsam, keine Animationen, seltener aufwachen.
  bool get endurance => _endurance;
  Future<void> setEndurance(bool on) async {
    _endurance = on;
    if (on) enduranceHint = false;
    _applyPower();
    notifyListeners();
    wake();
    await store?.write('endurance', on ? '1' : '0');
  }

  /// Den Akku-Hinweis wegklicken (kommt erst nach einer Ladung wieder).
  void dismissEnduranceHint() {
    enduranceHint = false;
    notifyListeners();
  }

  void _applyPower() {
    backend.setPower(foreground: _foreground, endurance: _endurance);
    onAnimate?.call(_foreground && !_endurance);
  }

  Future<void> _loadPower() async {
    _endurance = await store?.read('endurance') == '1';
    _hinted = await store?.read('enduranceHinted') == '1';
    _applyPower();
  }

  /// Aufwachen pro Minute (gleitend), fuer die Anzeige im Mesh-Bildschirm.
  int get wakesPerMin {
    final from = clock().subtract(const Duration(minutes: 1));
    _wakes.removeWhere((t) => t.isBefore(from));
    return _wakes.length;
  }

  /// Wann der naechste Schritt faellig ist: frueheste Frist von Kern, Funk und App,
  /// hoechstens [sleepForeground]/[sleepBackground]/[sleepEndurance] spaeter.
  DateTime nextWake() {
    final now = clock();
    var due = now.add(_endurance ? sleepEndurance : (_foreground ? sleepForeground : sleepBackground));
    void at(DateTime? t) {
      if (t != null && t.isBefore(due)) due = t;
    }

    at(backend.nextDue());
    at(buried?.next);
    at(live.next);
    if (_purgeAt case final t?) at(DateTime.fromMillisecondsSinceEpoch(t));
    final last = _sosLast;
    if (buried == null && last != null && sosActive) at(last.add(sosRepeat));
    if (battery != null) at((_batteryChecked ?? now).add(batteryEvery));
    return due;
  }

  /// Sofort einen Schritt machen (neue Daten, Eingabe). Mehrere Anrufe fallen zusammen.
  void wake() {
    if (!autoTick || _wakeQueued) return;
    _wakeQueued = true;
    _timer?.cancel();
    _timer = Timer(Duration.zero, _wakeTick);
  }

  void _schedule() {
    _timer?.cancel();
    final wait = nextWake().difference(clock());
    _timer = Timer(wait.isNegative ? Duration.zero : wait, _wakeTick);
  }

  void _wakeTick() {
    _wakeQueued = false;
    final now = clock();
    _wakes.add(now);
    if (_wakes.length > 600) _wakes.removeRange(0, _wakes.length - 600);
    final ms = now.difference(_lastTick).inMilliseconds;
    tick(ms < 0 ? 0 : ms);
    _schedule();
  }

  /// Akku pruefen: bei <= [enduranceHintAt] % einmal den Durchhalte-Modus vorschlagen.
  Future<void> checkBattery() async {
    _batteryChecked = clock();
    final b = await battery?.call();
    if (b == null) return;
    if (b > 50 && _hinted) {
      _hinted = false;
      await store?.write('enduranceHinted', '0');
    }
    if (b <= enduranceHintAt && !_endurance && !_hinted) {
      _hinted = true;
      enduranceHint = true;
      notifyListeners();
      await store?.write('enduranceHinted', '1');
    }
  }

  DateTime? _expired;

  void tick(int ms) {
    _lastTick = clock();
    final ex = _expired;
    if (ex == null || clock().difference(ex) >= const Duration(minutes: 1)) {
      _expired = clock();
      _expire();
    }
    if (_purgeAt case final t? when clock().millisecondsSinceEpoch >= t) _purge();
    final bc = _batteryChecked;
    if (battery != null && (bc == null || !clock().isBefore(bc.add(batteryEvery)))) {
      _batteryChecked = clock();
      unawaited(checkBattery());
    }
    _ticking = true;
    try {
      _tick(ms);
    } finally {
      _ticking = false;
    }
  }

  void _tick(int ms) {
    live.tick();
    final b = buried;
    if (b != null && !clock().isBefore(b.next)) _buriedSend();
    final last = _sosLast;
    if (b == null && !_refixing && last != null && sosActive && clock().difference(last) >= sosRepeat) {
      unawaited(_repeatSos());
    }
    final ev = backend.step(ms);
    if (ev.isEmpty) return;
    var sync = false, groupsChanged = false;
    final fresh = <(int, Msg)>[];
    final sosNew = <SosAlert>[];
    final linked = <int>[];
    for (final e in ev) {
      if (e.kind == EvKind.sos || e.kind == EvKind.safe || e.kind == EvKind.sosHelp) sync = true;
      switch (e.kind) {
        case EvKind.message when e.group.isNotEmpty:
          final m = _groupMessage(e);
          if (m != null) fresh.add((groupPeer(e.group), m));
        case EvKind.group:
          groupsChanged = true;
        case EvKind.groupRemoved:
          groupsChanged = true;
          live.forget(of(groupPeer(e.group)));
          removedBy[groupPeer(e.group)] = e.from;
        case EvKind.message when e.attach?.kind == AttachKind.vote:
          typing.remove(e.peer);
          final v = e.attach!;
          for (final m in of(e.peer).reversed) {
            if (m.attach?.kind == AttachKind.poll && m.attach!.num == v.num && v.choice < m.attach!.options.length) {
              m.votes[e.peer] = v.choice;
              break;
            }
          }
        case EvKind.message when e.attach?.kind == AttachKind.live:
          typing.remove(e.peer);
          final m = live.got(e.peer, e);
          if (m == null) break;
          fresh.add((e.peer, m));
          if (open == e.peer) _readAll(e.peer);
        case EvKind.message when _twice(e.peer, e):
          break;
        case EvKind.sos:
          final a = SosAlert(mine: false, peer: e.peer, hops: e.hops, at: clock(), attach: e.attach!);
          _addSos(a);
          if (!a.seen) sosNew.add(a);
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
          _learnTtl(e.peer, e);
          final st = e.attach == null ? (e.sticker ?? int.tryParse(RegExp(_stickerRe).firstMatch(e.text)?.group(1) ?? '')) : null;
          final m = Msg(
            out: false,
            text: e.attach != null || st != null ? '' : e.text,
            sticker: st,
            attach: e.attach,
            at: clock(),
            msgId: e.msgId,
            hops: e.hops,
            wrap: e.wrap,
            timer: e.timer,
          );
          of(e.peer).add(m);
          fresh.add((e.peer, m));
          if (open == e.peer) _readAll(e.peer);
        case EvKind.linked:
          linked.add(e.peer);
        case EvKind.renumbered:
          _renumbered(e);
        case EvKind.typing:
          typing.add(e.peer);
        case EvKind.delivered || EvKind.read:
          final r = e.kind == EvKind.read ? Receipt.read : Receipt.delivered;
          for (final l in [for (final e in chats.entries) if (e.key > 0) e.value]) {
            for (final m in l) {
              if (m.out && m.msgId == e.msgId) m.advance(r, clock());
            }
          }
        case EvKind.handed:
          for (final l in [for (final e in chats.entries) if (e.key > 0) e.value]) {
            for (final m in l) {
              // Foto und Sprache an ein LoRa-Modul: dort geht es nicht weiter, also noch nicht unterwegs
              final bulk = m.attach?.kind == AttachKind.image || m.attach?.kind == AttachKind.voice;
              if (m.out && m.msgId == e.msgId && !(bulk && e.module)) m.advance(Receipt.inMesh, clock());
            }
          }
        case EvKind.found || EvKind.map:
          _refreshMap();
        case EvKind.changed || EvKind.sosHelp:
          break;
      }
    }
    if (sync) _syncSos();
    if (groupsChanged) {
      _refreshGroups();
      _syncGroupReceipts();
    }
    _notify(fresh, sosNew, linked);
    _changed();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _save?.cancel();
    live.dispose();
    if (backend.onWake == wake) backend.onWake = null;
    super.dispose();
  }
}

/// Ein Notruf (eigener oder empfangener).
class SosAlert {
  SosAlert({required this.mine, required this.peer, required this.hops, required this.at, required this.attach});
  final bool mine;

  /// Kontakt-Index des Absenders, 0 = unbekannt bzw. ich.
  int peer, hops;
  final DateTime at;

  /// Neueste Fassung (Position, Code, Akku, Absender-Schluessel).
  Attach attach;
  bool seen = false;

  /// Eigener Notruf: so viele Handys haben ihn angezeigt.
  int heard = 0;

  /// Wer unterwegs ist, neueste Meldung zuerst.
  List<SosHelper> coming = const [];

  /// Entwarnung (Sekunden seit 1970), falls gesendet.
  int? endedS;
  bool get ended => endedS != null;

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
