// Erzeugt aus den Texten in normaler Gross-/Kleinschreibung (lib/l10n/s_xx.dart)
// die Fassung in Kleinschreibung (lib/l10n/s_xx_lower.dart), die die App
// standardmaessig zeigt. Texte werden nur in s_xx.dart gepflegt; danach:
//
//   dart run tool/lower_strings.dart
//
// test/l10n_test.dart prueft, dass die erzeugten Dateien aktuell sind.
//
// Klein geschrieben wird nur der Text in Zeichenketten, nie Code: Namen in
// `$name` und `${...}` bleiben, wie sie sind. Ausnahmen, die immer so bleiben:
// "S O S", "dBm", Eigennamen wie OpenStreetMap, die Texte in [asWritten], der Kanalname OffGrid in Anfuehrungszeichen oder nach
// "Kanal" und Texte ganz in Grossbuchstaben (z. B. VERSCHUETTET).
import 'dart:io';

const langs = ['de', 'en', 'es', 'fr', 'pt', 'tr'];

void main() {
  for (final l in langs) {
    final src = File('lib/l10n/s_$l.dart').readAsStringSync();
    File('lib/l10n/s_${l}_lower.dart').writeAsStringSync(lowerFile(src, l));
  }
}

String _cls(String l) => 'S${l[0].toUpperCase()}${l.substring(1)}';

/// Ganze Sprachdatei: Klasse umbenennen, Texte klein schreiben.
String lowerFile(String src, String lang) {
  final c = _cls(lang);
  final out = lowerSource(src, lang)
      .replaceFirst('class $c implements S', 'class ${c}Lower implements S')
      .replaceFirst('const $c();', 'const ${c}Lower();');
  return '// ERZEUGT von tool/lower_strings.dart aus s_$lang.dart - nicht von Hand aendern.\n'
      '// ignore_for_file: type=lint\n$out';
}

/// Texte, die in den Bildvorlagen normal geschrieben sind und so bleiben;
/// nur ein Zusatz in Klammern (`(+ wasser, ! gefahr)`) wird klein.
const asWritten = {'quickCmds', 'identityTitle', 'phrasesTitle', 'markHint', 'protectPoints'};

/// Eigennamen und Einheiten.
const _names = r'\b1 Byte\b|\bBLE\b|\b[KM]B\b|\bRSSI\b|\bbps\b|OpenStreetMap|OpenFreeMap|Ed25519|X25519|ChaCha20-Poly1305|Codec2|Heltec V3|XIAO S3';

final _keep = RegExp('$_names|' r'S O S|dBm|(?<=[„"«] ?)OffGrid|(?<=(?:kanal|channel|canal) )OffGrid', caseSensitive: false);

String lowerText(String s, String lang) {
  // ganz in Grossbuchstaben (Banner wie VERSCHUETTET) bleibt
  final letters = s.split('').where((c) => c.toLowerCase() != c.toUpperCase());
  if (letters.length >= 6 && letters.every((c) => c == c.toUpperCase())) return s;
  final b = StringBuffer();
  var i = 0;
  for (final m in _keep.allMatches(s)) {
    b
      ..write(_lower(s.substring(i, m.start), lang))
      ..write(m.group(0));
    i = m.end;
  }
  return (b..write(_lower(s.substring(i), lang))).toString();
}

String _lower(String s, String lang) {
  if (lang == 'tr') {
    // Tuerkisch: I -> ı und İ -> i, aber Abkuerzungen wie ASCII, PIN, POIs -> i
    s = s.replaceAllMapped(RegExp(r'[^\s\d\-/.,:;()]+'), (m) {
      final w = m.group(0)!;
      final acronym = RegExp(r'[A-ZÇĞİÖŞÜ]').allMatches(w).length >= 2;
      return w.replaceAll('İ', 'i').replaceAll('I', acronym ? 'i' : 'ı');
    });
  }
  return s.toLowerCase();
}

/// Kleiner Lexer fuer Dart: schreibt nur Text in '...' und "..." klein.
String lowerSource(String src, String lang) => (_Lexer(src, lang)..code()).out.toString();

class _Lexer {
  _Lexer(this.src, this.lang);
  final String src, lang;
  final out = StringBuffer();
  var i = 0;

  /// Name des Textes, der gerade kommt (`String get name`).
  String _name = '';
  static final _getter = RegExp(r'get (\w+)');

  /// Code bis zum Ende, in `${...}` bis zur schliessenden Klammer.
  void code({bool interp = false}) {
    var depth = 0;
    while (i < src.length) {
      final c = src[i];
      if (src.startsWith('//', i)) {
        final e = src.indexOf('\n', i);
        _copy(e < 0 ? src.length : e);
      } else if (src.startsWith('/*', i)) {
        _copy(src.indexOf('*/', i) + 2);
      } else if (c == "'" || c == '"') {
        if (src.startsWith(c * 3, i)) throw StateError('mehrzeilige Zeichenkette bei $i');
        final raw = i > 0 && src[i - 1] == 'r' && (i < 2 || !RegExp(r'\w').hasMatch(src[i - 2]));
        string(c, raw);
      } else if (interp && c == '}' && depth == 0) {
        return;
      } else {
        if (!interp) _name = _getter.matchAsPrefix(src, i)?.group(1) ?? _name;
        if (interp && c == '{') depth++;
        if (interp && c == '}') depth--;
        _copy(i + 1);
      }
    }
  }

  void _copy(int end) {
    out.write(src.substring(i, end));
    i = end;
  }

  void string(String q, bool raw) {
    _copy(i + 1);
    final text = StringBuffer();
    void flush() {
      final t = text.toString();
      out.write(asWritten.contains(_name) && !t.startsWith('(') ? t : lowerText(t, lang));
      text.clear();
    }

    while (i < src.length) {
      final c = src[i];
      if (c == q) {
        flush();
        _copy(i + 1);
        return;
      }
      if (c == '\\' && !raw) {
        // Escape wie \n, \' bleibt unveraendert
        flush();
        _copy(i + 2);
      } else if (c == r'$' && !raw) {
        flush();
        if (src.startsWith(r'${', i)) {
          _copy(i + 2);
          code(interp: true);
          _copy(i + 1);
        } else {
          _copy(RegExp(r'\$[A-Za-z_][A-Za-z0-9_]*').matchAsPrefix(src, i)!.end);
        }
      } else {
        text.write(c);
        i++;
      }
    }
    throw StateError('Zeichenkette nicht geschlossen');
  }
}
