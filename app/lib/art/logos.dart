import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../ascii/theme.dart';
import '../ascii/widgets.dart';
import '../l10n/strings.dart';

/// Profil-Logo-Katalog v1: 12 animierte Generatoren. Uebertragen werden nur
/// Stil (4 bit) + Variante (12 bit) = 2 Byte, einmal beim Kennenlernen.
/// Reihenfolge = Nummer im Protokoll (`Logo::STYLES_V1` in og-core).
const logoStyles = [
  'orb', 'puls', 'kristall', 'bluete', 'spirale', 'moire', //
  'planet', 'auge', 'flamme', 'stern', 'welle', 'waben',
];

const _ramp = ' .:-=+*#%@';

double _hh(num p, num q) {
  final s = sin(p * 12.9898 + q * 78.233) * 43758.5453;
  return s - s.floorToDouble();
}

/// Erzeugt 5 Helligkeits-Ebenen (dunkel..hell) fuer Frame [f].
/// Muss auf allen Geraeten identisch rechnen: nur [variant], [style], [f] zaehlen.
List<String> logoFrame(int variant, int style, int f, {int cols = 33, int rows = 20}) {
  final out = List.generate(5, (_) => StringBuffer());
  final k1 = 2 + _hh(variant, 1) * 4, k2 = 1 + _hh(variant, 2) * 3, ph = _hh(variant, 3) * 6.28, t = f * .06;
  final hx = (cols - 1) / 2, hy = (rows - 1) / 2;
  final blink = (f + variant) % 70 < 3;
  for (var r = 0; r < rows; r++) {
    for (var c = 0; c < cols; c++) {
      final x = (c - hx) / hx, y = (r - hy) / (hy * 1.01), d = sqrt(x * x + y * y), an = atan2(y, x);
      var v = 0.0;
      var rim = false;
      switch (style) {
        case 0:
          if (d <= 1) {
            final z = sqrt(1 - d * d), lit = max(0.0, -.5 * x - .45 * y + .75 * z);
            final sw = sin((x * cos(t) + z * sin(t)) * k1 * 3 + y * k2 * 2 + ph) * .5 + .5;
            v = lit * (.45 + .55 * sw);
            rim = d > .93;
          }
        case 1:
          if (d <= 1) v = (sin(d * k1 * 6 - t * 3 + ph) * .5 + .5) * (1 - d * .55);
        case 2:
          final ax = x.abs(), ay = y.abs();
          if (ax + ay * .9 < 1.05) {
            final n = sin(ax * k1 * 5 + ph) * cos(ay * k2 * 5 - t) + sin((ax + ay) * 6 + t * 2);
            v = (n + 2) / 4 * (1.15 - (ax + ay));
          }
        case 3:
          if (d <= 1) v = (sin(an * (k1 + 2).round() + d * k2 * 6 - t * 2 + ph) * .5 + .5) * (1 - d * .4);
        case 4:
          if (d <= 1) {
            v = (sin(an * (2 + k2.round()) - log(d + .04) * k1 * 1.6 + t * 2 + ph) * .5 + .5) * (1 - d * .75) +
                max(0.0, .3 - d) * 2.2;
          }
        case 5:
          if (d <= 1) {
            final p = .35 * cos(t * .7 + ph), q = .35 * sin(t * .9);
            final d1 = _hyp(x - p, y - q), d2 = _hyp(x + p, y + q);
            v = ((sin(d1 * k1 * 7 - t * 3) + sin(d2 * k1 * 7 + t * 2)) / 4 + .5) * (1 - d * .35);
            rim = d > .94;
          }
        case 6:
          final tl = .35 * sin(ph), ry = y - x * tl, rr = _hyp(x, ry / .3), ps = .6, dp = d / ps;
          if (rr > .74 && rr < 1 && !(dp <= 1 && ry < 0)) {
            v = .35 + .4 * (sin(rr * 38 - t * 2) * .5 + .5);
          } else if (dp <= 1) {
            final z = sqrt(1 - dp * dp), lit = max(0.0, -.5 * x / ps - .45 * y / ps + .75 * z);
            v = lit * (.5 + .5 * (sin(y / ps * k1 * 3 + sin(x * 3 + t) * .7 + ph) * .5 + .5));
          }
        case 7:
          final lid = (blink ? .07 : .8) * (1 - x * x);
          if (y.abs() < lid) {
            final ix = x - .2 * sin(t * .8 + ph), di = _hyp(ix, y);
            if (di < .15) {
              v = 0;
            } else if (di < .48) {
              v = .5 + .45 * (sin(atan2(y, ix) * (k1 * 3).round() + ph) * .5 + .5) * (1 - di);
              if (_hyp(ix + .13, y + .13) < .08) v = 1;
            } else {
              v = .14;
            }
            if (y.abs() > lid - .1) v = .55;
          }
        case 8:
          final u = (1 - y) / 2, w = .1 + .62 * pow(u, .8) * (1 - u * .35);
          final xx = x - .14 * sin(t * 3 + y * 4 + ph) * (1 - u);
          if (xx.abs() < w) {
            final core = 1 - xx.abs() / w;
            v = core * (.3 + .7 * u) + .22 * sin(y * k1 * 5 + t * 6 + xx * 4) * (1 - u);
          }
        case 9:
          final n = k1.round() + 3, rS = .42 + .55 * pow(cos((an + t * .4) * n / 2).abs(), 3);
          if (d < rS) {
            v = (1 - d / rS) * .8 + .2 * (sin(d * 14 - t * 4) * .5 + .5);
          } else if (d < 1 && sin(an * n * 3 + t * 5 + d * 20) > .96) {
            v = .3;
          }
        case 10:
          if (d <= 1) {
            final yy = y + .25 * sin(x * k1 * 2 + t * 2 + ph) + .1 * sin(x * 7 - t * 3);
            v = (sin(yy * k2 * 5 + t) * .5 + .5) * (.35 + .65 * (1 - d));
            rim = d > .94;
          }
        default:
          if (d <= 1) {
            const sz = .24;
            final cx = (x * 2 / 3) / sz, cz = (-x / 3 + sqrt(3) / 3 * y) / sz, cy = -cx - cz;
            var rx = cx.roundToDouble(), ry = cy.roundToDouble(), rz = cz.roundToDouble();
            final ex = (rx - cx).abs(), ey = (ry - cy).abs(), ez = (rz - cz).abs();
            if (ex > ey && ex > ez) {
              rx = -ry - rz;
            } else if (ey > ez) {
              ry = -rx - rz;
            } else {
              rz = -rx - ry;
            }
            final e = [(rx - cx).abs(), (ry - cy).abs(), (rz - cz).abs()].reduce(max);
            final hv = _hh(rx * 7 + rz * 13 + variant, 4);
            v = e > .4 ? .12 : (.2 + .75 * (sin(t * 2 + hv * 6.28) * .5 + .5) * hv) * (1 - d * .3);
          }
      }
      var layer = -1;
      var s = ' ';
      if (v > .06) {
        s = _ramp[min(9, max(1, (v * 10).floor()))];
        layer = v < .25 ? 0 : v < .45 ? 1 : v < .65 ? 2 : v < .85 ? 3 : 4;
      } else if (rim) {
        s = '.';
        layer = 1;
      }
      for (var q = 0; q < 5; q++) {
        out[q].write(q == layer ? s : ' ');
      }
    }
    if (r < rows - 1) {
      for (final b in out) {
        b.write('\n');
      }
    }
  }
  return out.map((b) => b.toString()).toList();
}

double _hyp(double a, double b) => sqrt(a * a + b * b);

/// Zweitfarbe eines Logos (aus der Variante abgeleitet).
Color logoHue(int variant) => Og.hues[variant % Og.hues.length];

/// Animiertes Profil-Logo.
class LogoView extends StatelessWidget {
  const LogoView({super.key, required this.style, required this.variant, this.cols = 33, this.rows = 20, this.fontSize = 6, this.hue, this.still = false});
  final int style, variant, cols, rows;
  final double fontSize;
  final Color? hue;
  /// Ohne Animation (z. B. in langen Listen, wenn Animation aus ist).
  final bool still;

  @override
  Widget build(BuildContext context) {
    final a = OgScope.of(context).accent;
    final h = hue ?? logoHue(variant);
    final colors = [Og.faint, h.o(.75), h, a, Og.bright];
    return RepaintBoundary(
      child: Frames(builder: (context, f) {
        final L = logoFrame(variant, style, still ? 0 : f, cols: cols, rows: rows);
        return AsciiLayers(
          fontSize: fontSize,
          lineHeight: fontSize,
          semanticLabel: 'logo ${tr.logoNames[style % tr.logoNames.length]}',
          layers: [for (var q = 0; q < 5; q++) AsciiLayer(L[q], colors[q], glow: q == 4)],
        );
      }),
    );
  }
}
