#!/usr/bin/env python3
"""Baut die Laender- und Bundesland-Umrisse der App (app/assets/map/regions.ogr)
aus Natural Earth (gemeinfrei). Damit erkennt die App ohne Internet, in welchem
Land und Bundesland ein Ort liegt, und waehlt die Kacheln fuer Kartenpakete.

Aufruf:
    python3 tools/build_regions.py <ordner-mit-geojson> app/assets/map/regions.ogr

Benoetigte Dateien (GeoJSON aus github.com/nvkelso/natural-earth-vector/geojson):
    ne_50m_admin_0_countries, ne_10m_admin_1_states_provinces

Format (big-endian, Koordinaten in 1e-3 Grad):
    "OGR1"  u16 anzahl_laender, je Land:
              2 Byte ISO-Code ("--" wenn keiner), u8 Kontinent, Namen, Umriss
            u16 anzahl_regionen, je Region:
              u16 Land (Index), Namen, Umriss
    Namen:  6 x (u8 laenge, utf8) in der Reihenfolge de en es fr pt tr
    Umriss: varint anzahl_ringe, je Ring varint n, dann n Punkte als
            zigzag-varint-Deltas (lat, lon)
Kontinente: 0 Afrika, 1 Antarktis, 2 Asien, 3 Europa, 4 Nordamerika,
            5 Ozeanien, 6 Meere/Inseln, 7 Suedamerika
"""
import json
import struct
import sys

sys.path.insert(0, __file__.rsplit('/', 1)[0])
from build_basemap import simplify  # noqa: E402

SCALE = 1e3
CONT = ['Africa', 'Antarctica', 'Asia', 'Europe', 'North America', 'Oceania',
        'Seven seas (open ocean)', 'South America']
LANGS = ['de', 'en', 'es', 'fr', 'pt', 'tr']


def varint(v):
    out = bytearray()
    while True:
        b = v & 0x7f
        v >>= 7
        if v:
            out.append(b | 0x80)
        else:
            out.append(b)
            return bytes(out)


def zz(v):
    return (v << 1) ^ (v >> 63)


def rings_of(geom):
    if not geom:
        return []
    t, c = geom['type'], geom['coordinates']
    if t == 'Polygon':
        return [c[0]]
    if t == 'MultiPolygon':
        return [p[0] for p in c]
    return []


def shape(geom, tol, min_pts):
    out = bytearray()
    rings = []
    for r in rings_of(geom):
        s = simplify(r, tol)
        if len(s) >= min_pts:
            rings.append(s)
    out += varint(len(rings))
    for r in rings:
        out += varint(len(r))
        plat = plon = 0
        for lon, lat in r:
            ilat, ilon = round(lat * SCALE), round(lon * SCALE)
            out += varint(zz(ilat - plat)) + varint(zz(ilon - plon))
            plat, plon = ilat, ilon
    return bytes(out)


def names(p, key):
    out = bytearray()
    for l in LANGS:
        n = (p.get(key(l)) or p.get(key('en')) or '').strip()
        b = n.encode('utf8')[:255]
        out += bytes([len(b)]) + b
    return bytes(out)


def main(src, dst):
    countries = json.load(open(f'{src}/ne_50m_admin_0_countries.geojson'))['features']
    states = json.load(open(f'{src}/ne_10m_admin_1_states_provinces.geojson'))['features']
    out = bytearray(b'OGR1')
    out += struct.pack('>H', len(countries))
    idx = {}
    for i, f in enumerate(countries):
        p = f['properties']
        idx[p['ADM0_A3']] = i
        iso = p.get('ISO_A2_EH') or p.get('ISO_A2') or '--'
        if len(iso) != 2 or not iso.isalpha():
            iso = '--'
        cont = CONT.index(p['CONTINENT']) if p['CONTINENT'] in CONT else 6
        out += iso.encode() + bytes([cont])
        out += names(p, lambda l: f'NAME_{l.upper()}')
        out += shape(f['geometry'], 0.01, 4)
    keep = [f for f in states if f['properties'].get('adm0_a3') in idx]
    out += struct.pack('>H', len(keep))
    for f in keep:
        p = f['properties']
        out += struct.pack('>H', idx[p['adm0_a3']])
        out += names(p, lambda l: f'name_{l}' if p.get(f'name_{l}') else 'name')
        out += shape(f['geometry'], 0.02, 4)
    open(dst, 'wb').write(out)
    print(f'{dst}: {len(countries)} laender, {len(keep)} regionen, {len(out) / 1e3:.0f} kB')


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
