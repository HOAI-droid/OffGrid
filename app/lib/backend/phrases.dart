// Notfallbausteine: fester Katalog, gleich in jeder App. Ueber den Funk geht
// nur die Nummer (1 B), bei manchen eine Zahl dazu ("wir sind 4 personen").
// Der Text kommt beim Empfaenger aus seiner eigenen Sprache (tr.phrases).
//
// Die Nummern sind Teil des Protokolls (PROTOKOLL.md 5.2): nie umnummerieren,
// nur neue anhaengen. 0..127, Luecken je Gruppe fuer spaetere Bausteine.
import '../l10n/strings.dart';

enum PhraseCat { situation, need, health, danger, answer }

class PhraseDef {
  const PhraseDef(this.code, this.cat, {this.def});
  final int code;
  final PhraseCat cat;

  /// Startwert, wenn der Baustein eine Zahl traegt (sonst null).
  final int? def;
  bool get hasNum => def != null;
}

const phraseCatalog = <PhraseDef>[
  // lage
  PhraseDef(1, PhraseCat.situation), // mir geht es gut
  PhraseDef(2, PhraseCat.situation, def: 2), // wir sind # personen
  PhraseDef(3, PhraseCat.situation, def: 1), // # verletzte
  PhraseDef(4, PhraseCat.situation, def: 1), // # kinder dabei
  PhraseDef(5, PhraseCat.situation), // brauche hilfe
  PhraseDef(6, PhraseCat.situation), // ich bleibe hier
  PhraseDef(7, PhraseCat.situation), // wir gehen weiter
  PhraseDef(8, PhraseCat.situation), // bin auf dem weg zu dir
  PhraseDef(9, PhraseCat.situation), // warte am treffpunkt
  PhraseDef(10, PhraseCat.situation, def: 50), // akku noch # %
  PhraseDef(11, PhraseCat.situation), // eingeschlossen
  PhraseDef(12, PhraseCat.situation), // gruppe verloren
  // bedarf
  PhraseDef(20, PhraseCat.need), // wasser
  PhraseDef(21, PhraseCat.need), // essen
  PhraseDef(22, PhraseCat.need), // medikamente
  PhraseDef(23, PhraseCat.need), // arzt
  PhraseDef(24, PhraseCat.need), // unterkunft
  PhraseDef(25, PhraseCat.need), // decken, warme kleidung
  PhraseDef(26, PhraseCat.need), // strom zum laden
  PhraseDef(27, PhraseCat.need), // transport
  PhraseDef(28, PhraseCat.need), // babynahrung, windeln
  // gesundheit
  PhraseDef(40, PhraseCat.health), // starke blutung
  PhraseDef(41, PhraseCat.health), // knochenbruch
  PhraseDef(42, PhraseCat.health), // atemnot
  PhraseDef(43, PhraseCat.health), // bewusstlos
  PhraseDef(44, PhraseCat.health), // schwangere
  PhraseDef(45, PhraseCat.health), // dauermedikament
  PhraseDef(46, PhraseCat.health), // verbrennungen
  // gefahr
  PhraseDef(60, PhraseCat.danger), // feuer
  PhraseDef(61, PhraseCat.danger), // wasser steigt
  PhraseDef(62, PhraseCat.danger), // einsturzgefahr
  PhraseDef(63, PhraseCat.danger), // strasse gesperrt
  PhraseDef(64, PhraseCat.danger), // gasgeruch
  PhraseDef(65, PhraseCat.danger), // schuesse, kaempfe
  PhraseDef(66, PhraseCat.danger), // nicht hierher kommen
  PhraseDef(67, PhraseCat.danger), // wasser nicht trinkbar
  // antworten
  PhraseDef(80, PhraseCat.answer), // ja
  PhraseDef(81, PhraseCat.answer), // nein
  PhraseDef(82, PhraseCat.answer), // verstanden
  PhraseDef(83, PhraseCat.answer), // hilfe kommt
  PhraseDef(84, PhraseCat.answer, def: 15), // in # minuten da
  PhraseDef(85, PhraseCat.answer), // wo bist du?
  PhraseDef(86, PhraseCat.answer), // bleib, wo du bist
];

/// Hoechstens so viele Bausteine je Nachricht (wie im Kern).
const maxPhrases = 8;

/// Zeichen vor jedem Baustein, je Gruppe.
const phraseMark = {
  PhraseCat.situation: 'o',
  PhraseCat.need: '+',
  PhraseCat.health: '!',
  PhraseCat.danger: 'x',
  PhraseCat.answer: '>',
};

PhraseDef? phraseDef(int code) {
  for (final d in phraseCatalog) {
    if (d.code == code) return d;
  }
  return null;
}

/// Text in der eingestellten Sprache; unbekannte Nummer (neuere App) → "[baustein 99]".
String phraseText(int code, [int? num]) {
  final t = tr.phrases[code];
  if (t == null) return '[${tr.phraseUnknown} $code]';
  return t.replaceAll('#', '${num ?? '?'}');
}

/// Bytes im Inhalt (ohne Typ-Byte): 1 je Baustein, Zahl als Varint.
int phraseBytes(List<(int, int?)> ps) =>
    ps.fold(0, (s, p) => s + 1 + (p.$2 == null ? 0 : (p.$2! < 128 ? 1 : (p.$2! < 16384 ? 2 : 3))));
