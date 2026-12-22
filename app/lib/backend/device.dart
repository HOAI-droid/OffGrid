// Alles, was das Handy selbst kann: GPS, Kamera/Galerie, Mikrofon,
// Abspielen, Akku, Luftdruck. Hinter einer Schnittstelle, damit Screens und
// Tests nicht an den Plugins haengen.
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:audioplayers/audioplayers.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:share_plus/share_plus.dart';

import 'direction.dart';

class Fix {
  const Fix(this.lat, this.lon, this.accM);
  final double lat, lon, accM;
}

class Rgba {
  const Rgba(this.pixels, this.width, this.height);
  final Uint8List pixels;
  final int width, height;
}

class SensorRead {
  const SensorRead({this.battery, this.pressureHpa, this.altitudeM});
  final int? battery, altitudeM;
  final double? pressureHpa;
  bool get isEmpty => battery == null && pressureHpa == null;
}

/// Hoehe aus dem Luftdruck (Standardatmosphaere, Meeresspiegel 1013,25 hPa).
int altitudeFromPressure(double hpa) => (44330 * (1 - math.pow(hpa / 1013.25, 1 / 5.255))).round();

abstract class Device {
  /// Aktuelle Position, `null` ohne Erlaubnis oder ohne Fix.
  Future<Fix?> locate();

  /// Laufende Positionen, auch mit dem Handy in der Tasche (Standort fuer eine
  /// Weile teilen). [title] und [text]: Benachrichtigung, die Android dafuer verlangt.
  Stream<Fix> track({required String title, required String text}) => const Stream.empty();

  /// Foto aus Kamera oder Galerie, verkleinert auf [size], als RGBA.
  Future<Rgba?> pickPhoto({required bool camera, int size = 640});

  /// Text an eine andere App geben (Teilen-Menue des Handys).
  Future<void> shareText(String text);

  /// Datei an eine andere App geben.
  Future<void> shareFile(String name, Uint8List bytes);

  /// Datei dort speichern, wo man will; false: abgebrochen.
  Future<bool> saveFile(String name, Uint8List bytes);

  /// Datei auswaehlen und lesen; null: abgebrochen.
  Future<Uint8List?> pickFile();

  /// Aufnahme starten (16 bit mono, [sampleRate]). false ohne Mikrofon-Erlaubnis.
  Future<bool> startRecording();

  /// Aufnahme beenden: Samples.
  Future<Int16List> stopRecording();
  int get sampleRate => 16000;

  /// WAV abspielen; endet, wenn fertig.
  Future<void> play(Uint8List wav);
  Future<void> stopPlaying();

  Future<SensorRead> sensors();

  /// Beschleunigung ohne Schwerkraft (m/s², Betrag) fuer "schuetteln loescht alles".
  Stream<double> shakes() => const Stream.empty();

  /// Kompassrichtung (Grad, 0 = Norden), in die man das Handy haelt; leer ohne Kompass.
  Stream<double> heading() => const Stream.empty();
}

/// Erkennt kraeftiges Schuetteln: [need] Spitzen ueber [threshold] m/s²
/// innerhalb von [window], je Spitze mind. 150 ms Abstand.
class ShakeCounter {
  ShakeCounter({this.need = 5, this.threshold = 25, this.window = const Duration(seconds: 3)});
  final int need;
  final double threshold;
  final Duration window;
  final _peaks = <DateTime>[];

  /// true, wenn genug geschuettelt wurde (zaehlt dann neu).
  bool add(DateTime t, double g) {
    if (g < threshold) return false;
    if (_peaks.isNotEmpty && t.difference(_peaks.last) < const Duration(milliseconds: 150)) return false;
    _peaks
      ..add(t)
      ..removeWhere((p) => t.difference(p) > window);
    if (_peaks.length >= need) {
      _peaks.clear();
      return true;
    }
    return false;
  }
}

/// Echte Geraete-Funktionen ueber Plugins.
class PluginDevice extends Device {
  final _rec = AudioRecorder();
  final _player = AudioPlayer();
  StreamSubscription<Uint8List>? _sub;
  final _pcm = BytesBuilder();

  @override
  Future<Fix?> locate() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      if (p == LocationPermission.denied || p == LocationPermission.deniedForever) return null;
      final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)));
      return Fix(pos.latitude, pos.longitude, pos.accuracy);
    } catch (_) {
      final last = await Geolocator.getLastKnownPosition();
      return last == null ? null : Fix(last.latitude, last.longitude, last.accuracy);
    }
  }

  @override
  Stream<Fix> track({required String title, required String text}) {
    // ein paar Meter Bewegung, bevor das Handy uns weckt: spart Akku
    const acc = LocationAccuracy.high, metres = 15;
    final LocationSettings set;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      set = AppleSettings(
          accuracy: acc,
          distanceFilter: metres,
          activityType: ActivityType.otherNavigation,
          // sonst hielte das iPhone nach einer Pause an und finge nicht wieder an
          pauseLocationUpdatesAutomatically: false,
          showBackgroundLocationIndicator: true,
          allowBackgroundLocationUpdates: true);
    } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      set = AndroidSettings(
          accuracy: acc,
          distanceFilter: metres,
          intervalDuration: const Duration(seconds: 30),
          foregroundNotificationConfig: ForegroundNotificationConfig(
              notificationTitle: title, notificationText: text, notificationChannelName: 'OffGrid', enableWakeLock: true, setOngoing: true));
    } else {
      set = const LocationSettings(accuracy: acc, distanceFilter: metres);
    }
    return Geolocator.getPositionStream(locationSettings: set).map((p) => Fix(p.latitude, p.longitude, p.accuracy));
  }

  @override
  Future<Rgba?> pickPhoto({required bool camera, int size = 640}) async {
    final f = await ImagePicker()
        .pickImage(source: camera ? ImageSource.camera : ImageSource.gallery, maxWidth: size * 1.0, maxHeight: size * 1.0);
    if (f == null) return null;
    return decodeRgba(await f.readAsBytes(), size);
  }

  @override
  Future<void> shareText(String text) => SharePlus.instance.share(ShareParams(text: text, mailToFallbackEnabled: false));

  @override
  Future<void> shareFile(String name, Uint8List bytes) => SharePlus.instance.share(ShareParams(
      files: [XFile.fromData(bytes, name: name, mimeType: 'application/octet-stream')], fileNameOverrides: [name]));

  @override
  Future<bool> saveFile(String name, Uint8List bytes) async =>
      // Browser: laedt herunter und meldet nichts zurueck
      await FilePicker.saveFile(fileName: name, bytes: bytes) != null || kIsWeb;

  @override
  Future<Uint8List?> pickFile() async {
    final f = await FilePicker.pickFile();
    if (f == null) return null;
    final b = await f.readAsBytes();
    // Android und iOS legen beim Auswaehlen eine Kopie an
    if (!kIsWeb) unawaited(FilePicker.clearTemporaryFiles().catchError((Object _) {}));
    return b;
  }

  @override
  Future<bool> startRecording() async {
    if (!await _rec.hasPermission()) return false;
    _pcm.clear();
    final s = await _rec.startStream(
        RecordConfig(encoder: AudioEncoder.pcm16bits, sampleRate: sampleRate, numChannels: 1));
    _sub = s.listen(_pcm.add);
    return true;
  }

  @override
  Future<Int16List> stopRecording() async {
    await _rec.stop();
    await _sub?.cancel();
    _sub = null;
    final b = _pcm.takeBytes();
    return b.buffer.asInt16List(b.offsetInBytes, b.lengthInBytes ~/ 2);
  }

  @override
  Future<void> play(Uint8List wav) async {
    await _player.stop();
    final done = _player.onPlayerComplete.first;
    if (kIsWeb) {
      await _player.play(BytesSource(wav, mimeType: 'audio/wav'));
    } else {
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/og_voice.wav');
      await f.writeAsBytes(wav);
      await _player.play(DeviceFileSource(f.path));
    }
    await done;
  }

  @override
  Future<void> stopPlaying() => _player.stop();

  @override
  Stream<double> shakes() => userAccelerometerEventStream(samplingPeriod: SensorInterval.gameInterval)
      .map((e) => math.sqrt(e.x * e.x + e.y * e.y + e.z * e.z));

  @override
  Stream<double> heading() {
    List<double>? g, m;
    final subs = <StreamSubscription<Object>>[];
    late final StreamController<double> c;
    c = StreamController<double>(
      onListen: () {
        subs.add(accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval).listen((e) {
          // Schwerkraft geglaettet: Schritte und Zittern stoeren den Kompass sonst
          final n = [e.x, e.y, e.z];
          g = g == null ? n : [for (var i = 0; i < 3; i++) g![i] * .8 + n[i] * .2];
        }, onError: (_) {}));
        subs.add(magnetometerEventStream(samplingPeriod: SensorInterval.uiInterval).listen((e) {
          m = [e.x, e.y, e.z];
          if (g == null) return;
          final h = compassHeading(g!, m!);
          if (h != null) c.add(h);
        }, onError: (_) {}));
      },
      onCancel: () async {
        for (final s in subs) {
          await s.cancel();
        }
        subs.clear();
      },
    );
    return c.stream;
  }

  @override
  Future<SensorRead> sensors() async {
    int? bat;
    double? hpa;
    try {
      bat = await Battery().batteryLevel;
    } catch (_) {}
    try {
      hpa = (await barometerEventStream().first.timeout(const Duration(seconds: 2))).pressure;
    } catch (_) {}
    return SensorRead(battery: bat, pressureHpa: hpa, altitudeM: hpa == null ? null : altitudeFromPressure(hpa));
  }
}

/// Bilddatei (JPEG/PNG/HEIC je nach Plattform) → RGBA.
Future<Rgba> decodeRgba(Uint8List bytes, [int size = 640]) async {
  final codec = await ui.instantiateImageCodec(bytes, targetWidth: size);
  final img = (await codec.getNextFrame()).image;
  final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
  final r = Rgba(data!.buffer.asUint8List(), img.width, img.height);
  img.dispose();
  return r;
}

/// Fuer Tests und Vorschau: feste Werte, keine Plugins.
class FakeDevice extends Device {
  FakeDevice({this.fix = const Fix(50.1109, 8.6821, 8), this.photo});
  Fix? fix;
  Rgba? photo;
  bool recording = false;

  /// Schuetteln fuer Tests einspeisen.
  final shake = StreamController<double>.broadcast();

  @override
  Stream<double> shakes() => shake.stream;

  /// Kompass fuer Tests einspeisen.
  final compass = StreamController<double>.broadcast();

  @override
  Stream<double> heading() => compass.stream;
  final played = <int>[];

  @override
  Future<Fix?> locate() async => fix;

  /// Laufende Positionen fuer Tests einspeisen; [tracked]: Text der Benachrichtigung.
  final fixes = StreamController<Fix>.broadcast();
  String? tracked;

  @override
  Stream<Fix> track({required String title, required String text}) {
    tracked = '$title|$text';
    return fixes.stream;
  }

  @override
  Future<Rgba?> pickPhoto({required bool camera, int size = 640}) async => photo ?? testPhoto();

  /// Was geteilt und gespeichert wurde, und die Datei, die [pickFile] liefert.
  final shared = <String>[];
  final files = <String, Uint8List>{};
  Uint8List? file;

  @override
  Future<void> shareText(String text) async => shared.add(text);

  @override
  Future<void> shareFile(String name, Uint8List bytes) async {
    shared.add(name);
    files[name] = bytes;
  }

  @override
  Future<bool> saveFile(String name, Uint8List bytes) async {
    files[name] = bytes;
    return true;
  }

  @override
  Future<Uint8List?> pickFile() async => file;

  @override
  Future<bool> startRecording() async => recording = true;

  @override
  Future<Int16List> stopRecording() async {
    recording = false;
    return Int16List.fromList([for (var i = 0; i < sampleRate * 2; i++) (8000 * math.sin(i * .09)).round()]);
  }

  @override
  Future<void> play(Uint8List wav) async => played.add(wav.length);

  @override
  Future<void> stopPlaying() async {}

  @override
  Future<SensorRead> sensors() async => const SensorRead(battery: 81, pressureHpa: 1006.4, altitudeM: 57);
}

/// Kuenstliches Foto: Himmel, Sonne, Huegel.
Rgba testPhoto([int w = 320, int h = 240]) {
  final p = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final fx = x / w, fy = y / h;
      final sun = math.sqrt(math.pow(fx - .72, 2) + math.pow((fy - .28) * .75, 2)) < .09;
      final hill = fy > .62 + .08 * math.sin(fx * 7) + .03 * math.sin(fx * 23);
      final c = sun
          ? [255, 225, 90]
          : hill
              ? [40, (90 + 70 * fy).round(), 50]
              : [(40 + 90 * fy).round(), (90 + 90 * fy).round(), 225];
      final i = (y * w + x) * 4;
      p
        ..[i] = c[0]
        ..[i + 1] = c[1]
        ..[i + 2] = c[2]
        ..[i + 3] = 255;
    }
  }
  return Rgba(p, w, h);
}
