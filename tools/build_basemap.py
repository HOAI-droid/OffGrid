#!/usr/bin/env python3
"""Baut die eingebaute Offline-Grundkarte der App (app/assets/map/base.ogm)
aus Natural Earth (gemeinfrei, https://www.naturalearthdata.com).

Aufruf:
    python3 tools/build_basemap.py <ordner-mit-geojson> app/assets/map/base.ogm

Benoetigte Dateien (GeoJSON aus github.com/nvkelso/natural-earth-vector/geojson):
    ne_50m_coastline, ne_50m_admin_0_boundary_lines_land,
    ne_10m_admin_1_states_provinces_lines, ne_50m_lakes,
    ne_50m_rivers_lake_centerlines, ne_10m_populated_places_simple

Format (alle Zahlen big-endian, Koordinaten in 1e-4 Grad):
    "OGM1"  u8 anzahl_ebenen
    ebene:  u8 art  u32 anzahl_linien
            linie: varint n, dann n punkte als zigzag-varint-deltas (lat, lon)
    orte:   u32 anzahl, je: i32 lat, i32 lon, u8 min_zoom*10, u8 namenslaenge, name (ascii)
Arten: 1 kueste, 2 landesgrenze, 3 bundesland/provinz, 4 see (umriss), 5 fluss
"""
import json
import struct
import sys

SCALE = 1e4
# Vereinfachung je Ebene in Grad (Douglas-Peucker)
LAYERS = [
    (1, 'ne_50m_coastline', 0.008),
    (2, 'ne_50m_admin_0_boundary_lines_land', 0.008),
    (3, 'ne_10m_admin_1_states_provinces_lines', 0.012),
    (4, 'ne_50m_lakes', 0.01),
    (5, 'ne_50m_rivers_lake_centerlines', 0.012),
]


def lines_of(geom):
    if not geom:
        return []
    t, c = geom['type'], geom['coordinates']
    if t == 'LineString':
        return [c]
    if t == 'MultiLineString':
        return c
    if t == 'Polygon':
        return c
    if t == 'MultiPolygon':
        return [ring for poly in c for ring in poly]
    return []


def simplify(pts, tol):
    if len(pts) < 3:
        return pts
    keep = [False] * len(pts)
    keep[0] = keep[-1] = True
    stack = [(0, len(pts) - 1)]
    while stack:
        a, b = stack.pop()
        (x1, y1), (x2, y2) = pts[a], pts[b]
        dx, dy = x2 - x1, y2 - y1
        n = (dx * dx + dy * dy) ** 0.5
        best, idx = 0.0, -1
        for i in range(a + 1, b):
            x, y = pts[i]
            d = abs(dy * x - dx * y + x2 * y1 - y2 * x1) / n if n > 0 else ((x - x1) ** 2 + (y - y1) ** 2) ** 0.5
            if d > best:
                best, idx = d, i
        if best > tol:
            keep[idx] = True
            stack += [(a, idx), (idx, b)]
    return [p for p, k in zip(pts, keep) if k]


def varint(v, out):
    while v >= 0x80:
        out.append((v & 0x7F) | 0x80)
        v >>= 7
    out.append(v)


def zigzag(v):
    return (v << 1) ^ (v >> 63)


def main(src, dst):
    out = bytearray(b'OGM1')
    out.append(len(LAYERS))
    for kind, name, tol in LAYERS:
        feats = json.load(open(f'{src}/{name}.geojson'))['features']
        polys = []
        for f in feats:
            for line in lines_of(f['geometry']):
                s = simplify([(p[0], p[1]) for p in line], tol)
                q = []
                for lon, lat in s:
                    p = (round(lat * SCALE), round(lon * SCALE))
                    if not q or q[-1] != p:
                        q.append(p)
                if len(q) >= 2:
                    polys.append(q)
        out.append(kind)
        out += struct.pack('>I', len(polys))
        pts = 0
        for q in polys:
            varint(len(q), out)
            plat = plon = 0
            for lat, lon in q:
                varint(zigzag(lat - plat), out)
                varint(zigzag(lon - plon), out)
                plat, plon = lat, lon
            pts += len(q)
        print(f'{name}: {len(polys)} linien, {pts} punkte', file=sys.stderr)

    places = json.load(open(f'{src}/ne_10m_populated_places_simple.geojson'))['features']
    rows = []
    for f in places:
        p = f['properties']
        nm = (p.get('nameascii') or p.get('name') or '').encode('ascii', 'ignore')[:40]
        if not nm:
            continue
        mz = p.get('min_zoom') or 10
        rows.append((round(p['latitude'] * SCALE), round(p['longitude'] * SCALE), min(255, round(mz * 10)), nm))
    rows.sort(key=lambda r: r[2])
    out += struct.pack('>I', len(rows))
    for lat, lon, mz, nm in rows:
        out += struct.pack('>iiBB', lat, lon, mz, len(nm)) + nm
    print(f'orte: {len(rows)}', file=sys.stderr)
    open(dst, 'wb').write(out)
    print(f'{dst}: {len(out) / 1024:.0f} kB', file=sys.stderr)


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
