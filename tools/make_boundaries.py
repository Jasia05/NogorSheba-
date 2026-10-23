#!/usr/bin/env python3
"""Build assets/boundaries/city_corporations.geojson from OCHA COD-AB Bangladesh.

Source: Humanitarian Data Exchange, "Bangladesh - Subnational Administrative
Boundaries" (OCHA / Bangladesh Bureau of Statistics), licence CC BY-IGO 3.0:
https://data.humdata.org/dataset/cod-ab-bgd  → bgd_admin_boundaries.geojson.zip

The admin-3 layer contains the city corporations as their own polygons. This
script keeps DNCC, DSCC and Chattogram CC, simplifies them (Douglas-Peucker,
~20 m) and writes a small GeoJSON with properties.authority = dncc|dscc|ccc,
which lib/services/authority_locator.dart reads offline.

Usage:
    python3 tools/make_boundaries.py path/to/bgd_admin3.geojson [out.geojson]
"""
import json
import math
import sys

WANT = {'BD30262500': 'dncc', 'BD30262000': 'dscc', 'BD20151600': 'ccc'}
TOL = 0.0002  # degrees ≈ 20 m


def dp(pts, tol):
    if len(pts) < 3:
        return pts
    a, b = pts[0], pts[-1]

    def dist(p):
        dx, dy = b[0] - a[0], b[1] - a[1]
        if dx == dy == 0:
            return math.hypot(p[0] - a[0], p[1] - a[1])
        t = max(0, min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / (dx * dx + dy * dy)))
        return math.hypot(p[0] - (a[0] + t * dx), p[1] - (a[1] + t * dy))

    i, dmax = max(((i, dist(p)) for i, p in enumerate(pts[1:-1], 1)), key=lambda x: x[1])
    if dmax <= tol:
        return [a, b]
    return dp(pts[:i + 1], tol)[:-1] + dp(pts[i:], tol)


def simplify_ring(ring):
    ring = ring[:-1] if ring[0] == ring[-1] else ring
    far = max(range(len(ring)), key=lambda i: math.hypot(ring[i][0] - ring[0][0], ring[i][1] - ring[0][1]))
    out = dp(ring[:far + 1], TOL)[:-1] + dp(ring[far:] + [ring[0]], TOL)
    out = [[round(x, 5), round(y, 5)] for x, y in out]
    if out[0] != out[-1]:
        out.append(out[0])
    return out if len(out) >= 4 else None


def main():
    src = sys.argv[1]
    dst = sys.argv[2] if len(sys.argv) > 2 else 'assets/boundaries/city_corporations.geojson'
    feats = []
    for f in json.load(open(src))['features']:
        p = f['properties']
        if p['adm3_pcode'] not in WANT:
            continue
        g = f['geometry']
        polys = g['coordinates'] if g['type'] == 'MultiPolygon' else [g['coordinates']]
        new_polys = []
        for poly in polys:
            rings = []
            for k, ring in enumerate(poly):
                s = simplify_ring(ring)
                if s is None:
                    if k == 0:
                        break
                    continue
                rings.append(s)
            if rings:
                new_polys.append(rings)
        feats.append({'type': 'Feature', 'properties': {
            'authority': WANT[p['adm3_pcode']], 'name': p['adm3_name'], 'pcode': p['adm3_pcode'],
            'source': f"OCHA COD-AB Bangladesh ({p.get('version')}, valid {p.get('valid_on')}), BBS — CC BY-IGO 3.0"},
            'geometry': {'type': 'MultiPolygon', 'coordinates': new_polys}})
    missing = set(WANT.values()) - {f['properties']['authority'] for f in feats}
    if missing:
        sys.exit(f'Missing city corporations in source: {missing}')
    json.dump({'type': 'FeatureCollection', 'features': feats}, open(dst, 'w'), separators=(',', ':'))
    print('wrote', dst)


if __name__ == '__main__':
    main()
