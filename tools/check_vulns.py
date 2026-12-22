#!/usr/bin/env python3
"""Fremde Bausteine auf bekannte Sicherheitsluecken pruefen (Datenbank: osv.dev).

Liest alle Cargo.lock und pubspec.lock und fragt nur Name und Version ab.
Ende mit 1, wenn eine echte Luecke dabei ist; "nicht mehr gepflegt" und
aehnliche Hinweise werden nur angezeigt.

    python3 tools/check_vulns.py
"""
import json
import pathlib
import re
import sys
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
LOCKS = ["core/Cargo.lock", "app/rust/Cargo.lock", "app/pubspec.lock"]
# Geprueft und fuer OffGrid ohne Bedeutung: Kennung -> Grund.
IGNORE = {
    # Zeitverhalten beim Rechnen mit geheimen Zahlen. Bei uns nur in k256: signiert
    # Internet-Ereignisse mit einem Wegwerf-Schluessel je Ereignis (nostr.rs).
    "RUSTSEC-2026-0387": "nur wegwerf-schluessel",
    # Rechenfehler nur auf AVX-512-Prozessoren und nur, wenn mit "nightly" gebaut.
    # nightly nutzen wir allein fuer WebAssembly (Browser).
    "RUSTSEC-2026-0620": "nur avx-512 mit nightly",
}


def packages(path):
    """(Verzeichnis, Name, Version) aller Bausteine aus dem Internet."""
    text = (ROOT / path).read_text()
    if path.endswith("Cargo.lock"):
        for block in text.split("[[package]]")[1:]:
            f = dict(re.findall(r'^(name|version|source) = "([^"]*)"', block, re.M))
            if f.get("source", "").startswith("registry+"):
                yield "crates.io", f["name"], f["version"]
    else:
        for m in re.finditer(r"^  (\w+):\n((?:    .*\n)+)", text, re.M):
            v = re.search(r'^    version: "([^"]+)"', m[2], re.M)
            if v and "source: hosted" in m[2]:
                yield "Pub", m[1], v[1]


def api(path, body=None):
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request("https://api.osv.dev/v1/" + path, data, {"Content-Type": "application/json"})
    for attempt in range(3):
        try:
            with urllib.request.urlopen(req, timeout=30) as r:
                return json.load(r)
        except OSError:
            if attempt == 2:
                raise


def main():
    pkgs = {}
    for lock in LOCKS:
        found = list(packages(lock))
        if not found:
            sys.exit(f"{lock}: nichts gelesen, hat sich das Format geaendert?")
        for p in found:
            pkgs.setdefault(p, []).append(lock)
    keys = sorted(pkgs)
    hits = []
    for i in range(0, len(keys), 500):
        q = [{"package": {"ecosystem": e, "name": n}, "version": v} for e, n, v in keys[i : i + 500]]
        res = api("querybatch", {"queries": q})["results"]
        hits += [(k, v["id"]) for k, r in zip(keys[i:], res) for v in r.get("vulns", [])]
    bad = 0
    seen = set()
    for (eco, name, version), vid in hits:
        d = api("vulns/" + vid)
        # dieselbe Luecke unter mehreren Kennungen nur einmal
        ids = {vid, *d.get("aliases", [])}
        if d.get("withdrawn") or any((name, version, x) in seen for x in ids):
            continue
        seen |= {(name, version, x) for x in ids}
        info = next((a["database_specific"]["informational"] for a in d.get("affected", [])
                     if (a.get("database_specific") or {}).get("informational")), None)
        why = next((IGNORE[x] for x in ids if x in IGNORE), None)
        kind = f"hinweis ({info})" if info else f"uebergangen ({why})" if why else "LUECKE"
        bad += kind == "LUECKE"
        print(f"{kind}: {name} {version} – {vid}: {d.get('summary', '')} https://osv.dev/{vid}")
        print("    in " + ", ".join(pkgs[eco, name, version]))
    print(f"{len(keys)} bausteine geprueft, {bad} mit luecke")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
