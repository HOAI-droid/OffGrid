import 'package:flutter/foundation.dart';
import 'package:og_ble/og_ble.dart';

/// Im Hintergrund weiterfunken. Auf Android ein Vordergrund-Dienst mit
/// dauerhafter Benachrichtigung; ohne ihn beendet Android die App nach einiger
/// Zeit. Auf anderen Plattformen ohne Wirkung.
abstract class Background {
  const Background();
  /// Gibt es das auf diesem Geraet?
  bool get supported;

  /// Starten bzw. Text aendern ([on] = true) oder beenden.
  Future<void> set(bool on, {String title = 'OffGrid', String text = ''});

  /// Mitteilung bei neuer Nachricht (Android und iPhone; sonst ohne Wirkung).
  Future<void> notify(String thread, String title, String text) async {}

  /// Mitteilungen entfernen (App wieder vorne).
  Future<void> clearNotifications() async {}

  /// Erlaubnis fuer Mitteilungen erfragen (iPhone).
  Future<void> allowNotifications() async {}
}

class NoBackground extends Background {
  const NoBackground();

  @override
  bool get supported => false;

  @override
  Future<void> set(bool on, {String title = 'OffGrid', String text = ''}) async {}
}

class PluginBackground extends Background {
  bool get _mobile =>
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<void> notify(String thread, String title, String text) async {
    if (!_mobile) return;
    try {
      await OgNotify.show(thread: thread, title: title, text: text);
    } catch (e) {
      debugPrint('mitteilung: $e');
    }
  }

  @override
  Future<void> clearNotifications() async {
    if (!_mobile) return;
    try {
      await OgNotify.clear();
    } catch (_) {}
  }

  @override
  Future<void> allowNotifications() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    try {
      await OgNotify.allow();
    } catch (_) {}
  }

  @override
  bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<void> set(bool on, {String title = 'OffGrid', String text = ''}) async {
    if (!supported) return;
    try {
      await OgBackground.set(on: on, title: title, text: text);
    } catch (e) {
      debugPrint('hintergrund: $e');
    }
  }
}

/// Fuer Tests: merkt sich den letzten Zustand.
class FakeBackground extends Background {
  bool on = false;

  /// Gezeigte Mitteilungen (Chat, Titel, Text).
  final notes = <(String, String, String)>[];
  int cleared = 0;

  @override
  Future<void> notify(String thread, String title, String text) async => notes.add((thread, title, text));

  @override
  Future<void> clearNotifications() async => cleared++;

  String title = '', text = '';
  int calls = 0;

  @override
  bool get supported => true;

  @override
  Future<void> set(bool on, {String title = 'OffGrid', String text = ''}) async {
    calls++;
    this.on = on;
    this.title = on ? title : '';
    this.text = on ? text : '';
  }
}
