import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Text, Widget;

/// Bedienelemente stehen in Grossbuchstaben (Knoepfe, Blocktitel): Texte
/// unabhaengig von der Schreibung finden.
String _norm(String s) {
  var t = s.replaceAll('İ', 'i').toLowerCase().trim();
  // Haken- und Auswahlzeilen: "> [x] text" ist "text"
  t = t.replaceFirst(RegExp(r'^(?:> )?\[[x■ ]\]\s+(?=\S)'), '');
  // Knoepfe stehen in Klammern ("[ ■ senden ]"): Klammern und Wahlzeichen ignorieren
  final m = RegExp(r'^\[\s*(?:■\s*)?(.*?)\s*\]$').firstMatch(t);
  if (m != null) t = m.group(1)!;
  // `[ NORMAL`: ruhende Taste ohne schliessende Klammer
  if (t.startsWith('[ ') && !t.contains(']')) t = t.substring(2);
  return t.startsWith('■ ') ? t.substring(2) : t;
}

String? _textOf(Widget w) => w is Text ? (w.data ?? w.textSpan?.toPlainText()) : null;

Finder findText(String s, {bool skipOffstage = true}) => find.byWidgetPredicate(
  skipOffstage: skipOffstage,
  (w) => _textOf(w) != null && _norm(_textOf(w)!) == _norm(s),
  description: 'text "$s" (any case)',
);

Finder findTextContaining(Pattern p) => find.byWidgetPredicate((w) {
  final t = _textOf(w);
  if (t == null) return false;
  return p is String ? _norm(t).contains(_norm(p)) : t.contains(p);
}, description: 'text containing "$p" (any case)');
