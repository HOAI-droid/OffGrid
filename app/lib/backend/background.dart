import 'package:flutter/foundation.dart';
import 'package:og_ble/og_ble.dart';

/// Im Hintergrund weiterfunken. Auf Android ein Vordergrund-Dienst mit
/// dauerhafter Benachrichtigung; ohne ihn beendet Android die App nach einiger
/// Zeit. Auf anderen Plattformen ohne Wirkung.
abstract class Background {
  /// Gibt es das auf diesem Geraet?
  bool get supported;

  /// Starten bzw. Text aendern ([on] = true) oder beenden.
  Future<void> set(bool on, {String title = 'OffGrid', String text = ''});
}

class NoBackground implements Background {
  const NoBackground();

  @override
  bool get supported => false;

  @override
  Future<void> set(bool on, {String title = 'OffGrid', String text = ''}) async {}
}

class PluginBackground implements Background {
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
class FakeBackground implements Background {
  bool on = false;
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
