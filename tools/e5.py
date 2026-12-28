# E-5 (D100) Avcılar → Kadıköy: gerçek güzergâh, yol kenarındaki binalar, su, semt adları, yükseklik.
# Çıktı: yaris/www/veri.js   Veri © OpenStreetMap katkıcıları (ODbL); yükseklik SRTM (opentopodata.org).
import json, math, time, heapq, urllib.request, urllib.parse, sys
UA = {'User-Agent': 'semt-nobeti-oyun/1.0 (github.com/merityenmert-tech/semt-nobeti)'}
SUNUCU = ['https://overpass-api.de/api/interpreter', 'https://overpass.kumi.systems/api/interpreter', 'https://maps.mail.ru/osm/tools/overpass/api/interpreter']
LAT0, LON0 = 41.02, 28.89
KX, KY = 111320 * math.cos(math.radians(LAT0)), 110940
def xz(lat, lon): return ((lon - LON0) * KX, -(lat - LAT0) * KY)
def ll(x, z): return (LAT0 - z / KY, LON0 + x / KX)

def sor(q):
    for d in range(9):
        url = SUNUCU[d % len(SUNUCU)]
        try:
            r = urllib.request.urlopen(urllib.request.Request(url, urllib.parse.urlencode({'data': '[out:json][timeout:170];' + q}).encode(), UA), timeout=200)
            j = json.load(r)
            if 'runtime error' in j.get('remark', ''):
                raise RuntimeError(j['remark'])
            return j['elements']
        except Exception as e:
            print('tekrar', url, e, flush=True)
            time.sleep(10 + d * 5)
    sys.exit('Overpass yanıt vermedi')

# ---- güzergâh ----
yollar = sor('way["highway"~"^(motorway|trunk|motorway_link|trunk_link|primary|primary_link)$"](40.955,28.69,41.075,29.09);out body geom qt;')
dugum, komsu, d100 = {}, {}, set()
for w in yollar:
    t = w.get('tags', {})
    ref = t.get('ref', '')
    ceza = 1.0 if 'D100' in ref.replace(' ', '') else (1.6 if t['highway'].startswith(('trunk', 'motorway')) else 4.0)
    tek = t.get('oneway') == 'yes' or t['highway'].startswith('motorway')
    n = w['nodes']
    if ceza == 1.0 and t['highway'] in ('trunk', 'motorway'):
        d100.update(n)
    for i, (nid, g) in enumerate(zip(n, w['geometry'])):
        dugum[nid] = xz(g['lat'], g['lon'])
    for a, b in zip(n, n[1:]):
        l = math.dist(dugum[a], dugum[b])
        bilgi = (l * ceza, l, 1 if t.get('bridge') else 0, t.get('name', ''))
        komsu.setdefault(a, []).append((b, bilgi))
        # ters yön son çare olarak çok pahalı: ara nokta yanlış şeride düşse de güzergâh kurulur
        komsu.setdefault(b, []).append((a, bilgi if not tek else (bilgi[0] * 8, *bilgi[1:])))
def yakin(lat, lon, anayol=True):
    p = xz(lat, lon)
    return min((k for k in komsu), key=lambda k: math.dist(dugum[k], p) + (0 if k in d100 else 150))
def yol_bul(a, b):
    uz, once, k = {a: 0}, {}, [(0, a)]
    while k:
        d, u = heapq.heappop(k)
        if u == b: break
        if d > uz[u]: continue
        for v, (c, l, br, ad) in komsu.get(u, []):
            if d + c < uz.get(v, 1e18):
                uz[v] = d + c; once[v] = (u, br, ad); heapq.heappush(k, (d + c, v))
    if b not in once: return None
    y, u = [], b
    while u != a:
        p, br, ad = once[u]; y.append((u, br, ad)); u = p
    y.append((a, 0, ''))
    return y[::-1]
# ara noktalar: Avcılar, Sefaköy, Merter, Edirnekapı, Mecidiyeköy, Altunizade, Uzunçayır
ARA = [(40.9845,28.7210),(40.9985,28.7905),(41.0065,28.8900),(41.0340,28.9345),(41.0665,28.9930),(41.0215,29.0440),(40.9975,29.0560)]
ids = [yakin(*p) for p in ARA]
hat = []
for a, b in zip(ids, ids[1:]):
    p = yol_bul(a, b)
    print('parça', round(sum(math.dist(dugum[u[0]], dugum[v[0]]) for u, v in zip(p, p[1:])) / 1000, 1) if p else None, flush=True)
    if not p: sys.exit('güzergâh kurulamadı %s %s' % (ll(*dugum[a]), ll(*dugum[b])))
    hat += p[1 if hat else 0:]
ham = [(dugum[i][0], dugum[i][1], br, ad) for i, br, ad in hat]
# 8 metrede bir örnekle
S = [ham[0]]; artik = 8.0
for (x0, z0, _, _), (x1, z1, br, ad) in zip(ham, ham[1:]):
    l = math.hypot(x1 - x0, z1 - z0); d = artik
    while d <= l:
        S.append((x0 + (x1 - x0) * d / l, z0 + (z1 - z0) * d / l, br, ad)); d += 8.0
    artik = d - l
for p, i in zip(ARA, ids): print('ara', p, '->', tuple(round(v, 4) for v in ll(*dugum[i])), i in d100)
# kavşak döngülerini ve geri dönüşleri kes
i = 0
while i < len(S):
    for j in range(min(len(S) - 1, i + 420), i + 6, -1):
        if math.hypot(S[j][0] - S[i][0], S[j][1] - S[i][1]) < 34:
            del S[i + 1:j]
            break
    i += 1
print('güzergâh km', len(S) * 8 / 1000, flush=True)

# ---- yükseklik ----
ornek = list(range(0, len(S), 25)) + [len(S) - 1]
yuk = []
try:
    for i in range(0, len(ornek), 100):
        loc = '|'.join('%.6f,%.6f' % ll(S[k][0], S[k][1]) for k in ornek[i:i + 100])
        j = json.load(urllib.request.urlopen(urllib.request.Request('https://api.opentopodata.org/v1/srtm30m?locations=' + loc, headers=UA), timeout=60))
        yuk += [r['elevation'] or 0 for r in j['results']]
        time.sleep(1.2)
except Exception as e:
    print('yükseklik alınamadı', e); yuk = [40] * len(ornek)

# ---- binalar ----
def cizgi(a, b):
    nok = S[a:b:20] + [S[min(b, len(S)) - 1]]
    return ','.join('%.5f,%.5f' % ll(p[0], p[1]) for p in nok)
binalar, gorulen = [], set()
for a in range(0, len(S), 250):
    for w in sor('way["building"](around:420,%s);out tags geom qt;' % cizgi(a, a + 251)):
        if w['id'] in gorulen or len(w.get('geometry', [])) < 4: continue
        gorulen.add(w['id'])
        p = [xz(g['lat'], g['lon']) for g in w['geometry'][:-1]]
        t = w.get('tags', {})
        try: k = int(float(t.get('building:levels', 0)))
        except ValueError: k = 0
        binalar.append((p, k, t.get('building', ''), t.get('amenity', '')))
    print('bina', len(binalar), flush=True)
    time.sleep(3)

# ---- su, yeşil alan, metrobüs, yer adları ----
xs = [p[0] for p in S]; zs = [p[1] for p in S]
K = '%.4f,%.4f,%.4f,%.4f' % (*ll(min(xs) - 1600, max(zs) + 1600), *ll(max(xs) + 1600, min(zs) - 1600))
su_veri = sor('(way["natural"="coastline"](%s);way["natural"="water"](%s);relation["natural"="water"](%s););out geom qt;' % (K, K, K))
kiyi, golet = [], []
for e in su_veri:
    if e['type'] == 'way':
        p = [xz(g['lat'], g['lon']) for g in e.get('geometry', [])]
        if e.get('tags', {}).get('natural') == 'coastline': kiyi.append(p)
        elif len(p) > 3 and p[0] == p[-1]: golet.append([p])
    else:
        parcalar = [[xz(g['lat'], g['lon']) for g in m['geometry'] if g] for m in e.get('members', []) if m['type'] == 'way' and m.get('geometry')]
        if parcalar: golet.append(parcalar)
H = 200
seg = {}
for p in kiyi:
    for a, b in zip(p, p[1:]):
        for t in range(int(math.dist(a, b) // 50) + 1):
            f = t * 50 / max(math.dist(a, b), 1)
            seg.setdefault((int((a[0] + (b[0] - a[0]) * f) // H), int((a[1] + (b[1] - a[1]) * f) // H)), set()).add((a, b))
def deniz_mi(x, z):
    i, j = int(x // H), int(z // H); en, sonuc = 1e18, False
    for r in range(0, 12):
        for di in range(-r, r + 1):
            for dj in range(-r, r + 1):
                if max(abs(di), abs(dj)) != r: continue
                for a, b in seg.get((i + di, j + dj), ()):
                    dx, dz = b[0] - a[0], b[1] - a[1]
                    t = max(0, min(1, ((x - a[0]) * dx + (z - a[1]) * dz) / (dx * dx + dz * dz or 1)))
                    d = math.hypot(x - a[0] - dx * t, z - a[1] - dz * t)
                    # OSM kıyı çizgisinde su, gidiş yönünün sağındadır (z güneye büyür)
                    if d < en: en, sonuc = d, dx * (z - a[1]) - dz * (x - a[0]) > 0
        if en < r * H: break
    return sonuc
def icinde(x, z, parcalar):
    c = False
    for p in parcalar:
        for (ax, az), (bx, bz) in zip(p, p[1:]):
            if (az > z) != (bz > z) and x < ax + (bx - ax) * (z - az) / (bz - az): c = not c
    return c
kutu = [(min(q[0] for p in g for q in p), max(q[0] for p in g for q in p), min(q[1] for p in g for q in p), max(q[1] for p in g for q in p), g) for g in golet]
C = 60
hucre = set()
for x, z, _, _ in S[::6]:
    i0, j0 = int(x // C), int(z // C)
    for i in range(i0 - 40, i0 + 41):
        for j in range(j0 - 40, j0 + 41): hucre.add((i, j))
su = []
for i, j in hucre:
    x, z = (i + .5) * C, (j + .5) * C
    if any(a <= x <= b and c <= z <= d and icinde(x, z, g) for a, b, c, d, g in kutu) or (seg and deniz_mi(x, z)):
        su.append((i, j))
# ince şeritler (kıyı ucu hataları) ayıklanır
kume = set(su)
su = [(i, j) for i, j in su if sum((i + a, j + b) in kume for a in (-1, 0, 1) for b in (-1, 0, 1)) >= 5]
print('su hücresi', len(su), 'bina', len(binalar), flush=True)

yesil = []
for a in range(0, len(S), 1200):
    for w in sor('(way["leisure"="park"](around:300,%s);way["landuse"~"^(forest|grass|cemetery|recreation_ground)$"](around:300,%s);way["natural"="wood"](around:300,%s););out geom qt;' % ((cizgi(a, a + 1201),) * 3)):
        p = [xz(g['lat'], g['lon']) for g in w.get('geometry', [])]
        if len(p) > 3: yesil.append(p)
yerler = []
for n in sor('node["place"~"^(suburb|quarter|neighbourhood|town)$"](%s);out body qt;' % K):
    t = n.get('tags', {})
    if t.get('name'):
        yerler.append([t['name'], *[round(v) for v in xz(n['lat'], n['lon'])], 1 if t['place'] in ('suburb', 'town') else 0])

tam = lambda p: [round(v) for q in p for v in q]
veri = {
    'yol': [[round(x, 1), round(z, 1), br] for x, z, br, _ in S],
    'adlar': [[i, S[i][3]] for i in range(1, len(S)) if S[i][3] and S[i][3] != S[i - 1][3]],
    'yuk': [[k, round(h, 1)] for k, h in zip(ornek, yuk)],
    'bina': [[k, 1 if a == 'place_of_worship' or b == 'mosque' else 0, *tam(p)] for p, k, b, a in binalar],
    'su': [v for c in sorted(su) for v in c], 'C': C,
    'yesil': [tam(p) for p in yesil], 'yer': yerler,
}
open('yaris/www/veri.js', 'w').write('window.VERI=' + json.dumps(veri, separators=(',', ':'), ensure_ascii=False) + ';\n')
print('bitti', len(binalar), 'bina,', len(S) * 8 / 1000, 'km')
