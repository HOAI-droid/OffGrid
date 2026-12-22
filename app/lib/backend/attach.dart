// Inhalte ausser Text und Sticker: Position, Treffpunkt, Umfrage, Stimme,
// Sensoren, ASCII-Foto, Sprache, Notruf. Reines Dart (auch ohne Rust nutzbar),
// spiegelt `Payload` aus app/rust/src/api/content.rs.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import '../l10n/strings.dart';
import 'phrases.dart';

/// [invite]: Einladung in eine Gruppe (Name in [Attach.text], Mitglieder in
/// [Attach.num], Gruppen-ID in [Attach.key], Einladung in [Attach.data]).
/// [live]: Standort fuer eine Weile ([Attach.num] ID, [Attach.choice] 0 laeuft,
/// 1 beendet, 2 verstanden, [Attach.timeS] Ende, siehe [LiveShares]).
enum AttachKind { phrases, position, meet, poll, vote, sensor, image, voice, sos, safe, seek, other, invite, live }

class Attach {
  const Attach(
    this.kind, {
    this.text = '',
    this.num = 0,
    this.choice = 0,
    this.options = const [],
    this.lat = 0,
    this.lon = 0,
    this.accM = 0,
    this.timeS = 0,
    this.battery,
    this.pressureHpa,
    this.altitudeM,
    this.tempC,
    this.humidity,
    this.width = 0,
    this.height = 0,
    this.levels = 0,
    this.color = false,
    this.shades = const [],
    this.colors = const [],
    this.mode = 0,
    this.data = const [],
    this.nums = const [],
    this.key = '',
  });

  final AttachKind kind;

  /// Treffpunkt-Name, Umfrage-Frage
  final String text;

  /// Umfrage-ID, Alter (Position), Dauer in ms (Sprache), Code (SOS)
  final int num;
  final int choice;
  final List<String> options;
  final double lat, lon, accM;

  /// Unix-Sekunden (Treffpunkt, SOS)
  final int timeS;
  final int? battery, altitudeM, humidity;
  final double? pressureHpa, tempC;
  final int width, height, levels;
  final bool color;
  final List<int> shades, colors;
  final int mode;

  /// gepacktes Bild, Codec2-Rahmen bzw. Codes der Notfallbausteine
  final List<int> data;

  /// Zahl je Notfallbaustein, -1 = ohne
  final List<int> nums;

  /// Absender (SOS), Hex
  final String key;

  /// Notfallbausteine: (Code, Zahl oder null).
  factory Attach.phrases(List<(int, int?)> ps) =>
      Attach(AttachKind.phrases, data: [for (final p in ps) p.$1], nums: [for (final p in ps) p.$2 ?? -1]);

  List<(int, int?)> get phrases => [
        for (var i = 0; i < data.length; i++) (data[i], i < nums.length && nums[i] >= 0 ? nums[i] : null),
      ];

  factory Attach.position(double lat, double lon, double accM, {int ageS = 0}) =>
      Attach(AttachKind.position, lat: lat, lon: lon, accM: accM, num: ageS);

  factory Attach.meet(double lat, double lon, DateTime at, String label) =>
      Attach(AttachKind.meet, lat: lat, lon: lon, timeS: at.millisecondsSinceEpoch ~/ 1000, text: label);

  factory Attach.poll(int id, String question, List<String> options) =>
      Attach(AttachKind.poll, num: id, text: question, options: options);

  factory Attach.vote(int id, int choice) => Attach(AttachKind.vote, num: id, choice: choice);

  bool get hasPosition =>
      kind == AttachKind.position || kind == AttachKind.meet || kind == AttachKind.sos || (kind == AttachKind.live && choice == 0) || (kind == AttachKind.safe && accM > 0);

  /// Geteilter Standort: Zeit der Messung ([nums]: Sekunden vor dem Ende).
  DateTime get liveAt => DateTime.fromMillisecondsSinceEpoch((timeS - (nums.firstOrNull ?? 0)) * 1000);

  Attach withMode(int m) =>
      Attach(kind, num: num, choice: choice, lat: lat, lon: lon, accM: accM, timeS: timeS, nums: nums, mode: m);

  DateTime get time => DateTime.fromMillisecondsSinceEpoch(timeS * 1000);

  /// Foto als Punktbild (2x2 Pixel je Zeichen).
  bool get dots => kind == AttachKind.image && mode == 1;

  /// Groesse eines Fotos in Zeichen.
  int get charCols => dots ? (width + 1) ~/ 2 : width;
  int get charRows => dots ? (height + 1) ~/ 2 : height;

  /// Farbton der Zelle (x, y) bei Fotos, 0 = neutral.
  int hueAt(int x, int y) => colors.isEmpty ? 0 : colors[(y ~/ 2) * ((width + 1) ~/ 2) + x ~/ 2];

  /// Kurzfassung fuer Chatliste.
  String get summary => switch (kind) {
        AttachKind.phrases => [for (final (c, n) in phrases) phraseText(c, n)].join(', '),
        AttachKind.position => tr.sumPosition,
        AttachKind.meet => '${tr.sumMeet} $text',
        AttachKind.poll => '${tr.sumPoll} $text',
        AttachKind.vote => tr.sumVote,
        AttachKind.sensor => tr.sumSensors,
        AttachKind.image => '[${tr.sumPhoto} ${charCols}x$charRows]',
        AttachKind.voice => tr.sumVoice((num / 1000).ceil()),
        AttachKind.sos => '[!sos]',
        AttachKind.safe => '[${tr.safeTag}] $text',
        AttachKind.seek => '[${tr.seekTag}] $text',
        AttachKind.other => tr.sumContent,
        AttachKind.invite => '[${tr.groupTag}] $text',
        AttachKind.live => '[${choice == 0 ? tr.liveTitle : tr.liveOver}]',
      };

  Map<String, Object?> toJson() => {
        'k': kind.name,
        if (text.isNotEmpty) 't': text,
        if (num != 0) 'n': num,
        if (choice != 0) 'c': choice,
        if (options.isNotEmpty) 'o': options,
        if (hasPosition) ...{'la': lat, 'lo': lon, 'a': accM},
        if (timeS != 0) 'ts': timeS,
        if (battery != null) 'bat': battery,
        if (pressureHpa != null) 'p': pressureHpa,
        if (altitudeM != null) 'alt': altitudeM,
        if (tempC != null) 'tc': tempC,
        if (humidity != null) 'hu': humidity,
        if (kind == AttachKind.image) ...{
          'w': width,
          'h': height,
          'lv': levels,
          'col': color,
          'sh': base64Encode(Uint8List.fromList(shades)),
          'cs': base64Encode(Uint8List.fromList(colors)),
        },
        if (mode != 0) 'm': mode,
        if (data.isNotEmpty) 'd': base64Encode(Uint8List.fromList(data)),
        if (nums.isNotEmpty) 'ns': nums,
        if (key.isNotEmpty) 'key': key,
      };

  static Attach fromJson(Map<String, dynamic> j) {
    List<int> b(String k) => j[k] == null ? const [] : base64Decode(j[k] as String);
    double d(String k) => _dbl(j[k]) ?? 0;
    return Attach(
      AttachKind.values.firstWhere((k) => k.name == j['k'], orElse: () => AttachKind.other),
      text: j['t'] as String? ?? '',
      num: j['n'] as int? ?? 0,
      choice: j['c'] as int? ?? 0,
      options: [for (final o in (j['o'] as List<dynamic>? ?? const [])) o as String],
      lat: d('la'),
      lon: d('lo'),
      accM: d('a'),
      timeS: j['ts'] as int? ?? 0,
      battery: j['bat'] as int?,
      pressureHpa: _dbl(j['p']),
      altitudeM: j['alt'] as int?,
      tempC: _dbl(j['tc']),
      humidity: j['hu'] as int?,
      width: j['w'] as int? ?? 0,
      height: j['h'] as int? ?? 0,
      levels: j['lv'] as int? ?? 0,
      color: j['col'] as bool? ?? false,
      shades: b('sh'),
      colors: b('cs'),
      mode: j['m'] as int? ?? 0,
      data: b('d'),
      nums: [for (final n in (j['ns'] as List<dynamic>? ?? const [])) n as int],
      key: j['key'] as String? ?? '',
    );
  }
}

double? _dbl(Object? v) => (v as num?)?.toDouble();

// SOS-Katalog: ueber die Luft geht nur die Nummer, der Text kommt aus der
// Sprache des Empfaengers (tr.sosCodes): hilfe, verletzt, medizinisch,
// verirrt, feuer, wasser/essen.

/// Ort als gewoehnliche Nachricht (Treffer der Kartensuche): Name, darunter
/// `geo:49.87310,8.65210`. Aeltere Versionen zeigen den Text, wie er ist.
class PlaceNote {
  const PlaceNote(this.name, this.lat, this.lon);

  /// `engel-apotheke · apotheke`: Name und Art.
  final String name;
  final double lat, lon;

  String get title => name.split(' · ').first;
  String get kind => name.split(' · ').skip(1).join(' · ');

  static final _geo = RegExp(r'^([^\n]{1,120})\ngeo:(-?\d{1,2}\.\d{1,7}),(-?\d{1,3}\.\d{1,7})$');

  String get text => '$name\ngeo:${lat.toStringAsFixed(5)},${lon.toStringAsFixed(5)}';

  static PlaceNote? of(String text) {
    final m = text.contains('geo:') ? _geo.firstMatch(text) : null;
    if (m == null) return null;
    final lat = double.parse(m[2]!), lon = double.parse(m[3]!);
    return lat.abs() > 90 || lon.abs() > 180 ? null : PlaceNote(m[1]!, lat, lon);
  }
}

/// Entfernung in Metern (Haversine).
double distanceM(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371000.0;
  double rad(double d) => d * math.pi / 180;
  final dla = rad(lat2 - lat1), dlo = rad(lon2 - lon1);
  final a = math.pow(math.sin(dla / 2), 2) + math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dlo / 2), 2);
  return 2 * r * math.asin(math.sqrt(a));
}

/// Richtung von 1 nach 2 in Grad (0 = Nord).
double bearingDeg(double lat1, double lon1, double lat2, double lon2) {
  double rad(double d) => d * math.pi / 180;
  final y = math.sin(rad(lon2 - lon1)) * math.cos(rad(lat2));
  final x = math.cos(rad(lat1)) * math.sin(rad(lat2)) - math.sin(rad(lat1)) * math.cos(rad(lat2)) * math.cos(rad(lon2 - lon1));
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}

String formatDistance(double m) => m < 1000 ? '${m.round()} m' : '${(m / 1000).toStringAsFixed(m < 10000 ? 1 : 0)} km';

String compass(double deg) => tr.compass[((deg + 22.5) % 360) ~/ 45];

int _hue(double r, double g, double b) {
  final mx = math.max(r, math.max(g, b)), mn = math.min(r, math.min(g, b));
  if (mx < 40 || (mx - mn) / mx < .22) return 0;
  final d = mx - mn;
  final h = mx == r
      ? 60 * (((g - b) / d) % 6)
      : mx == g
          ? 60 * ((b - r) / d + 2)
          : 60 * ((r - g) / d + 4);
  if (h < 20 || h >= 330) return 1;
  if (h < 45) return 2;
  if (h < 70) return 3;
  if (h < 160) return 4;
  if (h < 200) return 5;
  if (h < 260) return 6;
  return 7;
}

/// Foto → ASCII ohne Rust (fuer Tests/FakeBackend): Stichprobe je Zelle, ohne Packen.
Attach asciiPhotoDart(Uint8List rgba, int w, int h, int charCols, int levels, bool color,
    {double contrast = 1, double brightness = 0, bool dots = false}) {
  double adj(double v) =>
      ((v - .5) * contrast.clamp(.25, 4) + .5 + brightness.clamp(-1, 1) * .5).clamp(0, 1).toDouble();
  final charRows = (charCols * h / w * .5).round().clamp(1, 96);
  // Punktbild: 2x2 Pixel je Zeichen, 4 Stufen
  final cols = dots ? charCols * 2 : charCols, rows = dots ? charRows * 2 : charRows;
  if (dots) levels = 4;
  final lum = <double>[];
  final rgb = <List<double>>[];
  for (var cy = 0; cy < rows; cy++) {
    for (var cx = 0; cx < cols; cx++) {
      final x = (cx + .5) * w ~/ cols, y = (cy + .5) * h ~/ rows;
      final i = (y * w + x) * 4;
      lum.add(.299 * rgba[i] + .587 * rgba[i + 1] + .114 * rgba[i + 2]);
      rgb.add([rgba[i].toDouble(), rgba[i + 1].toDouble(), rgba[i + 2].toDouble()]);
    }
  }
  final lo = lum.reduce(math.min), hi = math.max(lum.reduce(math.max), lo + 16);
  final shades = [for (final l in lum) (adj((l - lo) / (hi - lo)) * (levels - 1)).round()];
  final colors = <int>[];
  if (color) {
    for (var by = 0; by < (rows + 1) ~/ 2; by++) {
      for (var bx = 0; bx < (cols + 1) ~/ 2; bx++) {
        final c = rgb[math.min(by * 2, rows - 1) * cols + math.min(bx * 2, cols - 1)];
        colors.add(_hue(c[0], c[1], c[2]));
      }
    }
  }
  return Attach(AttachKind.image,
      width: cols,
      height: rows,
      levels: levels,
      color: color,
      shades: shades,
      colors: colors,
      mode: dots ? 1 : 0,
      data: List.filled(shades.length * (dots ? 2 : 3) ~/ 8, 0));
}
