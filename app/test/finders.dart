import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Text, Widget;

/// Bedienelemente stehen in Grossbuchstaben (Knoepfe, Blocktitel): Texte
/// unabhaengig von der Schreibung finden.
String _norm(String s) => s.replaceAll('İ', 'i').toLowerCase();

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
