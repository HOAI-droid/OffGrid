// Sticker-Katalog v1: 36 animierte ASCII-Sticker. Jede App hat sie eingebaut,
// uebertragen wird nur die Nummer (1 Byte). Reihenfolge = Nummer, nie aendern.
// Format: %%name, dann Frames getrennt durch eine Zeile "--".

class Sticker {
  const Sticker(this.id, this.name, this.frames);
  final int id;
  final String name;
  final List<String> frames;
}

final List<Sticker> stickers = _parse(_src);

List<Sticker> _parse(String src) {
  final out = <Sticker>[];
  for (final b in src.split('%%').where((s) => s.trim().isNotEmpty)) {
    final nl = b.indexOf('\n');
    final name = b.substring(0, nl).trim();
    final fr = b
        .substring(nl + 1)
        .split(RegExp(r'\n--\n'))
        .map((x) => x.replaceAll(RegExp(r'\s+$'), '').split('\n'))
        .toList();
    final h = fr.map((x) => x.length).reduce((a, b) => a > b ? a : b);
    final w = fr.expand((x) => x).map((l) => l.length).reduce((a, b) => a > b ? a : b);
    out.add(Sticker(
      out.length,
      name,
      [
        for (final x in fr) [...x.map((l) => l.padRight(w)), for (var i = x.length; i < h; i++) ' ' * w].join('\n'),
      ],
    ));
  }
  return out;
}

const _src = '''%%winken
    o /
   /|
   / \\
--
    o _
   /|
   / \\
--
    o /
   /|
   / \\
--
    o |
   /|
   / \\
%%daumen hoch
    _
   ( |__
   |  __)
   |__)
--
    _    *
   ( |__
   |  __)  *
   |__)  .
%%danke
  (^_^)
  /| |\\
  danke!
--
   ___
  (-_-)/
  danke!
%%lachen
  (^v^)
  ha ha
--
  (>V<)
  HA HA HA
%%traurig
  (;_;)
   /|\\
--
  (;_;)
  '/|\\
--
  (T_T)
  '/|\\ '
%%herz
 .-. .-.
(   v   )
 '.   .'
   '.'
--

  .-.-.
 (  v  )
  '. .'
%%umarmen
 (^_^)   (^_^)
  /|       |\\
--
   (^_^)(^_^)
    >(    )<
%%egal
 \\_(o_o)_/
--
 _/(o_o)\\_
%%muede
  (-_-)
       z
--
  (-_-)
      zZ
--
  (-_-)
     zZz
%%baff
  (o_o)

--
  (O_O)
    !!
%%cool
  -===-
  (o_o)
--
  (=_=)
  cool.
%%hm?
  (o_O)
      ?
--
  (O_o)
     ??
%%unterwegs
    o
   /|\\_ >>
   / \\
--
    o
   /|\\_  >>
    |\\
%%zelt
     |>
     /\\
    /  \\
   / /\\ \\
  /_/__\\_\\
--
     |=
     /\\
    /  \\
   / /\\ \\
  /_/__\\_\\
%%feuer
    ( )
   ) ( (
  (_)_)_)
  /_/ \\_\\
--
   )  (
  ( )  )
  (_)_)_)
  /_/ \\_\\
%%essen
  ~ ~ ~
 .-----.
 |_____|
--
   ~ ~ ~
 .-----.
 |_____|
%%wasser
    /\\
   /  \\
  | ~~ |
   \\__/

--
    /\\
   /  \\
  | -- |
   \\__/
     .
%%kaffee
    ) )
  .----.
  |    |]
  '----'
--
   ( (
  .----.
  |    |]
  '----'
%%warten
  .---.
 /  |  \\
|   o   |
 \\     /
  '---'
--
  .---.
 /     \\
|   o-- |
 \\     /
  '---'
--
  .---.
 /     \\
|   o   |
 \\  |  /
  '---'
--
  .---.
 /     \\
| --o   |
 \\     /
  '---'
%%zuhause
    /\\
   /  \\
  /____\\
  | [] |
  |_||_|
--
    /\\
   /  \\
  /____\\
  | ## |
  |_||_|
%%auto
    ____
 __/__|_\\__
 '-O----O-'
 - - - - -
--
    ____
 __/__|_\\__
 '-o----o-'
  - - - - -
%%fahrrad
    __o
  _ \\<,_
 (_)/ (_)
--
    __o
  _ \\<,_
 (+)/ (+)
%%hier lang
 ====>
 hier lang
--
   ====>
 hier lang
--
     ====>
 hier lang
%%berg
     /\\
    /  \\/\\
   /    \\ \\
--
  o  /\\
    /  \\/\\
   /    \\ \\
%%sonne
  \\  |  /
 --  O  --
  /  |  \\
--
   . | .
 -   O   -
   ' | '
%%regen
   .--.
 (     ).
  ' ' ' '
   ' ' '
--
   .--.
 (     ).
   ' ' '
  ' ' ' '
%%gewitter
   .--.
 (     ).
     /
    /_
     /
--
   .--.
 (     ).



%%schnee
 *  .  *
   .  *
 *  .  *
--
 .  *  .
   *  .
 .  *  .
%%nacht
    _.-.
   ( (
    '-'  *
--
    _.-.   .
   ( (
    '-'  +
%%baum
    ###
   #####
    ###
     |
--
     ###
   #####
    ###
     |
%%funk
     |
     |
    /_\\
--
  (  |  )
     |
    /_\\
--
 ((  |  ))
     |
    /_\\
%%akku leer
 .------.
 |#     |]
 '------'
--
 .------.
 |      |]
 '------'
%%netz




  |
--



    |
  | |
--


      |
    | |
  | | |
--

        |
      | |
    | | |
  | | | |
%%sos
 .-----.
 | SOS |
 '-----'
--
 .=====.
 # SOS #
 '====='
%%erste hilfe
    _
  _| |_
 |_   _|
   |_|
--
    #
  ## ##
 #  +  #
   ###
%%bis bald
   o/
  /|
  / \\  bye
--
   o_
  /|
  / \\  bye''';
