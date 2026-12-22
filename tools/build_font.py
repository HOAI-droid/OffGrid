#!/usr/bin/env python3
"""Baut die schmale JetBrains Mono der App aus den Originaldateien
in tools/fonts.

Die Vorlagen der Oberflaeche zeigen JetBrains Mono schmal gestellt: Hoehe wie
bei etwa 16,5 px, Breite wie bei 13,5 px. Eine blosse Stauchung wuerde die
senkrechten Striche duenner machen; darum wird vorher ein Stueck in Richtung
Bold gemischt (Regular und Bold haben dieselben Punkte).

Ohne Hints, Ligaturen und Positionstabellen: die App braucht jedes Zeichen in
genau einer Spalte. Lizenz: OFL 1.1 (OFL.txt liegt bei), kein reservierter Name.

  pip install fonttools && python3 tools/build_font.py
"""
import os
import sys

from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont
from fontTools.ttLib.tables._g_l_y_f import GlyphCoordinates

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "fonts")
DIR = os.path.join(HERE, "..", "app", "assets", "fonts")
SX = 0.82  # Breite: 600 -> 492 Einheiten je Zeichen
# Ziel: (Dateiname, Strichstaerke, Anteil Bold gegenueber Regular)
CUTS = [("Regular", 400, 0.35), ("Bold", 700, 1.05)]


def tick(f, w):
    """Haken U+2713, der in JetBrains Mono fehlt (`[✓ BESTAETIGEN]`)."""
    pen = TTGlyphPen(None)
    k = w / 2
    pts = [(40, 330), (178, 70 - k), (452, 700), (452 - w, 728), (178, 70 + 2.2 * w), (40 + w * .8, 330 + w * .9)]
    pen.moveTo(pts[0])
    for p in reversed(pts[1:]):
        pen.lineTo(p)
    pen.closePath()
    g = "uni2713"
    f.setGlyphOrder(f.getGlyphOrder() + [g])
    f["glyf"][g] = pen.glyph()
    f["glyf"][g].recalcBounds(f["glyf"])
    f["hmtx"][g] = (round(600 * SX), f["glyf"][g].xMin)
    for t in f["cmap"].tables:
        if t.isUnicode():
            t.cmap[0x2713] = g


def cut(name, weight, t):
    a = TTFont(os.path.join(SRC, "JetBrainsMono-Regular.ttf"))
    b = TTFont(os.path.join(SRC, "JetBrainsMono-Bold.ttf"))
    ga, gb = a["glyf"], b["glyf"]
    ha, hb = a["hmtx"].metrics, b["hmtx"].metrics
    new = {}
    for g in a.getGlyphOrder():
        ca, _ = ga._getCoordinatesAndControls(g, ha)
        cb, _ = gb._getCoordinatesAndControls(g, hb)
        # Rahmenlinien und Bloecke bleiben so duenn wie im Original
        cp = next((c for c, n in cmap(a) if n == g), 0)
        k = 0 if 0x2500 <= cp <= 0x259F else t
        new[g] = GlyphCoordinates([(round((x + (u - x) * k) * SX), round(y + (v - y) * k)) for (x, y), (u, v) in zip(ca, cb)])
    # erst einfache, dann zusammengesetzte Zeichen
    for g in sorted(new, key=lambda g: ga[g].isComposite()):
        ga._setCoordinates(g, new[g], ha)
    for g in a.getGlyphOrder():
        ga[g].removeHinting()
        adv, lsb = ha[g]
        ha[g] = (round(600 * SX) if adv else 0, lsb)
    tick(a, 62 if name == "Regular" else 86)
    for t_ in ("fpgm", "prep", "cvt ", "gasp", "GSUB", "GPOS", "GDEF", "DSIG", "STAT", "meta"):
        if t_ in a:
            del a[t_]
    a["hhea"].advanceWidthMax = round(600 * SX)
    os2 = a["OS/2"]
    os2.usWeightClass, os2.usWidthClass = weight, 4
    os2.xAvgCharWidth = round(600 * SX)
    os2.fsSelection = (os2.fsSelection & ~0x61) | (0x20 if name == "Bold" else 0x40)
    a["head"].macStyle = 1 if name == "Bold" else 0
    fam = "JetBrains Mono Narrow"
    for r in list(a["name"].names):
        v = {1: fam, 2: name, 3: f"{fam} {name}", 4: f"{fam} {name}", 6: f"JetBrainsMonoNarrow-{name}"}.get(r.nameID)
        if v:
            a["name"].setName(v, r.nameID, r.platformID, r.platEncID, r.langID)
        elif r.nameID >= 16:
            a["name"].removeNames(nameID=r.nameID)
    out = os.path.join(DIR, f"JetBrainsMonoNarrow-{name}.ttf")
    a.save(out)
    print(out, os.path.getsize(out) // 1024, "KB", file=sys.stderr)


_cmap = {}


def cmap(f):
    if id(f) not in _cmap:
        _cmap[id(f)] = list(f.getBestCmap().items())
    return _cmap[id(f)]


for c in CUTS:
    cut(*c)
