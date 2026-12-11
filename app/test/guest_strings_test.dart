// Texte der Notfall-Seite in allen Sprachen. Das LoRa-Modul (firmware/) liefert
// die Seite ohne Handy aus und waehlt die Sprache im Browser; dafuer schreibt
// dieser Test mit OG_GUEST_STRINGS=<datei> alle Sprachen als JavaScript.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:offgrid/l10n/strings.dart';
import 'package:offgrid/net/share_server.dart';

void main() {
  test('gast-seite: alle sprachen vollstaendig, fuer das lora-modul exportierbar', () {
    addTearDown(() => setLang(Lang.de));
    final all = <String, Map<String, dynamic>>{};
    for (final l in Lang.values) {
      setLang(l);
      all[l.name] = jsonDecode(guestStrings().replaceAll('<\\/', '</')) as Map<String, dynamic>;
    }
    final keys = all['de']!.keys.toSet();
    for (final e in all.entries) {
      expect(e.value.keys.toSet(), keys, reason: e.key);
    }
    final out = Platform.environment['OG_GUEST_STRINGS'];
    if (out != null && out.isNotEmpty) {
      final js = jsonEncode(all).replaceAll('</', '<\\/');
      File(out)
        ..createSync(recursive: true)
        ..writeAsStringSync(
          '// erzeugt von app/test/guest_strings_test.dart\n'
          'window.OG = (() => { const a = $js;\n'
          '  for (const l of navigator.languages || [navigator.language || \'en\']) {\n'
          '    const k = String(l).slice(0, 2).toLowerCase(); if (a[k]) return a[k]; }\n'
          '  return a.en; })();\n',
        );
    }
  });
}
