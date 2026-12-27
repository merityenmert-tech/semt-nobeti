"""Ayakkabılar (herkese ortak) ve aksesuarlar (her karakterin kafa ölçüsüne göre).
blender -b -P tools/giyim.py -- /tmp/olcu.json godot/giyim"""
import sys, os
kaynak = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'techizat.py')).read()
exec(kaynak[:kaynak.index('for no in range(8):')])

def doku_resmi(tur, renk):
    """kumaş, örgü, tüvit, hasır ve deri yüzeyi: renk üstüne ince doku"""
    import numpy as np
    N = 128
    rng = np.random.default_rng(sum(renk) + len(tur))
    y, x = np.mgrid[0:N, 0:N]
    if tur == 'orgu':
        t = 0.82 + 0.3*np.abs(np.sin((x + 3*np.abs((y % 8) - 4))*math.pi/8))*(0.6 + 0.4*np.sin(y*math.pi/4)**2)
    elif tur == 'hasir':
        kare = ((x//8 + y//8) % 2).astype(bool)
        t = np.where(kare, 0.75 + 0.35*np.sin((x % 8 + 0.5)*math.pi/8), 0.75 + 0.35*np.sin((y % 8 + 0.5)*math.pi/8))
    elif tur == 'tuvit':
        t = 1.0 + 0.55*(rng.random((N, N)) - 0.5) + 0.14*np.sin((x + y)*math.pi/4)
    elif tur == 'dimi':
        t = 0.93 + 0.11*np.sin((x + y)*math.pi/2) + 0.1*(rng.random((N, N)) - 0.5)
    else:  # deri
        k = rng.random((32, 32)).repeat(4, 0).repeat(4, 1)
        t = 0.9 + 0.14*k + 0.08*(rng.random((N, N)) - 0.5)
    rgb = np.clip(np.array(renk, np.float32)[None, None]/255*t[..., None], 0, 1)
    im = bpy.data.images.new('%s_%d_%d_%d' % ((tur,) + renk), N, N, alpha=False)
    a = np.ones((N, N, 4), np.float32)
    a[..., :3] = rgb
    im.pixels.foreach_set(a.ravel())
    im.pack()
    return im

DOKU = {'yun': 'orgu', 'yun2': 'orgu', 'pon': 'orgu', 'tuvit': 'tuvit', 'hasir': 'hasir', 'kumas': 'dimi', 'ust': 'dimi', 'deri': 'deri', 'suet': 'deri', 'kosele': 'deri'}

def duz(ad, renk, puruz=0.8, metal=0.0):
    k = (ad, renk, puruz, metal)
    if k not in mats:
        m = bpy.data.materials.new(ad)
        m.use_nodes = True
        b = m.node_tree.nodes['Principled BSDF']
        b.inputs['Base Color'].default_value = srgb(*renk)
        b.inputs['Roughness'].default_value = puruz
        b.inputs['Metallic'].default_value = metal
        if ad in DOKU:
            n = m.node_tree.nodes.new('ShaderNodeTexImage')
            n.image = doku_resmi(DOKU[ad], renk)
            m.node_tree.links.new(n.outputs['Color'], b.inputs['Base Color'])
        if ad == 'cam':
            b.inputs['Alpha'].default_value = 0.72
            m.surface_render_method = 'BLENDED'
        mats[k] = (m, renk, None)
    return mats[k]

def ara(tablo, y):
    """tablo: [(y, değer...)] arasında yumuşak geçiş"""
    if y <= tablo[0][0]:
        return tablo[0][1:]
    for a, b in zip(tablo, tablo[1:]):
        if y <= b[0]:
            t = (y - a[0])/(b[0] - a[0])
            return tuple(p + (q - p)*t for p, q in zip(a[1:], b[1:]))
    return tablo[-1][1:]

def kalip(ad, kesit, malz, n=28, adim=36, us=2.6):
    """kesit: [(z_ileri, yarı en, alt, üst, yana kayma)] dilimlerinden kapalı gövde. z ileri = -y."""
    bm = bmesh.new()
    z0, z1 = kesit[0][0], kesit[-1][0]
    V = []
    for i in range(adim + 1):
        # uçlarda sık dilim: burun ve topuk yuvarlak çıkar
        t = 0.5 - 0.5*math.cos(math.pi*i/adim)
        z = z0 + (z1 - z0)*t
        w, alt, ust, x0 = ara(kesit, z)
        sira = []
        for j in range(n):
            a = 2*math.pi*j/n
            c, s = math.cos(a), math.sin(a)
            x = x0 + w*math.copysign(abs(c)**(2/us), c)
            h = (alt + ust)/2 + (ust - alt)/2*math.copysign(abs(s)**(2/us), s)
            sira.append(bm.verts.new((x, -z, h)))
        V.append(sira)
    for a, b in zip(V, V[1:]):
        for j in range(n):
            bm.faces.new((a[j], a[(j+1) % n], b[(j+1) % n], b[j]))
    bm.faces.new(V[0][::-1])
    bm.faces.new(V[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return nesne(ad, bm, malz)

def yol(ad, p, r, malz):
    return boru(ad, [(x, -z, h) for x, z, h in p], r, malz)

def cift(ad, z, w, h, y0, malz, r=0.004):
    """ayağın üstünden geçen kayış/bağcık"""
    yol(ad, [(-w, z, y0), (-w*0.75, z, h*0.92), (0, z, h), (w*0.75, z, h*0.92), (w, z, y0)], r, malz)

# ---- ayak ölçüsü: topuk -0.07, burun +0.19, bilek yüksekliği 0.10 ----
def ciplak_ayak():
    t = duz('ten', (190, 140, 112), 0.65)
    kalip('ayak_taban', [(-0.066, 0.012, 0.028, 0.05, 0), (-0.045, 0.034, 0.024, 0.075, 0), (0.0, 0.036, 0.024, 0.098, 0),
        (0.05, 0.040, 0.024, 0.072, 0), (0.1, 0.050, 0.024, 0.055, 0), (0.135, 0.050, 0.024, 0.048, 0), (0.145, 0.03, 0.028, 0.04, 0)], t, us=2.2)
    silindir('ayak_bilek', (0, 0.004, 0.07), (0, 0.006, 0.15), 0.038, t, 0.043)
    for i, (x, boy, r) in enumerate([(-0.030, 0.045, 0.0155), (-0.006, 0.037, 0.0115), (0.013, 0.031, 0.0105), (0.029, 0.025, 0.010), (0.043, 0.018, 0.009)]):
        kalip('ayak_parmak%d' % i, [(0.13, r*0.9, 0.024, 0.024 + 1.9*r, x), (0.13 + boy*0.7, r, 0.025, 0.025 + 1.8*r, x), (0.13 + boy, r*0.45, 0.03, 0.025 + 1.2*r, x)], t, n=12, adim=10, us=2.0)

def spor(renk, serit):
    u = duz('ust', renk, 0.75)
    taban = duz('taban', (240, 240, 235), 0.55)
    s = duz('serit', serit, 0.5)
    b = duz('bag', (245, 245, 245), 0.8)
    kalip('spor_taban', [(-0.082, 0.02, 0.008, 0.04, 0), (-0.06, 0.05, 0.0, 0.052, 0), (0.0, 0.052, 0.0, 0.042, 0), (0.08, 0.062, 0.0, 0.036, 0),
        (0.16, 0.056, 0.004, 0.038, 0), (0.2, 0.022, 0.016, 0.042, 0)], taban)
    kalip('spor_dis', [(-0.08, 0.02, 0.0, 0.008, 0), (0.0, 0.05, -0.002, 0.008, 0), (0.17, 0.052, -0.002, 0.008, 0), (0.198, 0.02, 0.008, 0.02, 0)], duz('dis', (40, 40, 44), 0.9))
    kalip('spor_govde', [(-0.076, 0.02, 0.04, 0.1, 0), (-0.055, 0.047, 0.035, 0.135, 0), (0.0, 0.049, 0.035, 0.122, 0), (0.05, 0.052, 0.03, 0.102, 0),
        (0.1, 0.058, 0.03, 0.078, 0), (0.15, 0.053, 0.03, 0.068, 0), (0.19, 0.025, 0.032, 0.05, 0)], u)
    silindir('spor_agiz', (0, 0.006, 0.108), (0, 0.008, 0.142), 0.046, duz('yaka', (35, 35, 40), 0.9), 0.043)
    for x in (-1, 1):
        yol('spor_serit%d' % x, [(x*0.05, -0.055, 0.07), (x*0.055, 0.02, 0.055), (x*0.06, 0.09, 0.062), (x*0.052, 0.15, 0.05)], 0.0065, s)
    for i in range(4):
        z = 0.048 + i*0.022
        cift('spor_bag%d' % i, z, 0.026, ara([(0.04, 0.109), (0.12, 0.078)], z)[0], 0.07, b, 0.0032)

def kundura(renk, ad='k'):
    d = duz('deri', renk, 0.22, 0.15)
    k = duz('kosele', (38, 26, 18), 0.6)
    kalip('kun_taban', [(-0.078, 0.02, 0.014, 0.028, 0), (-0.06, 0.046, 0.012, 0.028, 0), (0.05, 0.05, 0.004, 0.018, 0), (0.12, 0.057, 0.0, 0.016, 0), (0.205, 0.016, 0.004, 0.018, 0)], k)
    kalip('kun_topuk', [(-0.078, 0.02, 0.0, 0.022, 0), (-0.062, 0.043, 0.0, 0.022, 0), (-0.015, 0.042, 0.0, 0.022, 0), (-0.008, 0.03, 0.002, 0.018, 0)], k)
    kalip('kun_govde', [(-0.076, 0.02, 0.028, 0.09, 0), (-0.055, 0.045, 0.026, 0.122, 0), (0.0, 0.047, 0.022, 0.112, 0), (0.05, 0.05, 0.016, 0.09, 0),
        (0.1, 0.056, 0.014, 0.064, 0), (0.16, 0.042, 0.012, 0.05, 0), (0.202, 0.014, 0.016, 0.034, 0)], d)
    silindir('kun_agiz', (0, 0.008, 0.098), (0, 0.01, 0.13), 0.045, d, 0.042)
    for i in range(3):
        z = 0.045 + i*0.018
        cift('kun_bag%d' % i, z, 0.022, ara([(0.04, 0.097), (0.1, 0.07)], z)[0], 0.07, k, 0.0025)
    cift('kun_dikis', 0.115, 0.053, 0.064, 0.03, k, 0.0018)

def yumurta():
    """yumurta topuk: sivri uzun burun, yüksek yuvarlak topuk, basık arka"""
    d = duz('rugan', (14, 12, 13), 0.08, 0.35)
    k = duz('kosele', (60, 36, 20), 0.5)
    corap = duz('corap', (238, 238, 232), 0.9)
    # yumurta biçimli topuk: ortası dolgun, altı dar
    for i, (h0, h1, r0, r1) in enumerate([(0.0, 0.018, 0.016, 0.029), (0.018, 0.042, 0.029, 0.033), (0.042, 0.062, 0.033, 0.026)]):
        silindir('yum_topuk%d' % i, (0, 0.047, h0), (0, 0.047, h1), r0, k if i == 0 else d, r1, 24)
    kalip('yum_taban', [(-0.074, 0.03, 0.056, 0.068, 0), (-0.02, 0.045, 0.05, 0.064, 0), (0.03, 0.04, 0.028, 0.042, 0), (0.08, 0.052, 0.006, 0.018, 0),
        (0.14, 0.046, 0.002, 0.012, 0), (0.2, 0.018, 0.012, 0.022, 0), (0.248, 0.004, 0.034, 0.042, 0)], k)
    kalip('yum_govde', [(-0.074, 0.02, 0.064, 0.098, 0), (-0.058, 0.043, 0.064, 0.108, 0), (-0.005, 0.045, 0.056, 0.104, 0), (0.045, 0.047, 0.03, 0.088, 0),
        (0.09, 0.052, 0.012, 0.062, 0), (0.145, 0.04, 0.008, 0.042, 0), (0.2, 0.018, 0.018, 0.038, 0), (0.248, 0.004, 0.038, 0.048, 0)], d)
    silindir('yum_corap', (0, 0.006, 0.085), (0, 0.006, 0.152), 0.042, corap, 0.044)
    # arkasına basılmış konç
    yol('yum_arka', [(-0.042, -0.02, 0.108), (-0.025, -0.075, 0.094), (0, -0.082, 0.092), (0.025, -0.075, 0.094), (0.042, -0.02, 0.108)], 0.008, d)
    cift('yum_pens', 0.085, 0.05, 0.066, 0.03, duz('dikis', (90, 90, 95), 0.3, 0.6), 0.0016)

def banyo_terligi():
    p = duz('plastik', (28, 96, 190), 0.35)
    a = duz('plastik_acik', (70, 150, 235), 0.35)
    ciplak_ayak()
    kalip('ter_taban', [(-0.085, 0.025, 0.0, 0.028, 0), (-0.06, 0.052, 0.0, 0.028, 0), (0.02, 0.05, 0.0, 0.026, 0), (0.12, 0.066, 0.0, 0.026, 0), (0.195, 0.03, 0.002, 0.028, 0)], p)
    kalip('ter_bant', [(0.055, 0.056, 0.024, 0.078, 0), (0.075, 0.06, 0.024, 0.084, 0), (0.118, 0.06, 0.024, 0.066, 0), (0.132, 0.056, 0.024, 0.056, 0)], a, us=2.0)
    for i in range(5):
        yol('ter_tirtik%d' % i, [(-0.044, -0.06 + i*0.017, 0.029), (0.044, -0.06 + i*0.017, 0.029)], 0.0025, a)

def parmak_arasi():
    p = duz('kaucuk', (30, 30, 34), 0.9)
    k = duz('kayis', (220, 60, 40), 0.6)
    ciplak_ayak()
    kalip('par_taban', [(-0.08, 0.02, 0.004, 0.024, 0), (-0.055, 0.044, 0.002, 0.024, 0), (0.02, 0.042, 0.0, 0.022, 0), (0.12, 0.058, 0.0, 0.022, 0), (0.185, 0.03, 0.002, 0.024, 0)], p)
    for x in (-0.05, 0.052):
        yol('par_k%d' % int(x*100), [(x, 0.05, 0.025), (x*0.6, 0.095, 0.07), (-0.017, 0.14, 0.058), (-0.018, 0.145, 0.025)], 0.005, k)

def sandalet():
    d = duz('deri', (112, 70, 38), 0.6)
    k = duz('kaucuk', (35, 28, 22), 0.9)
    ciplak_ayak()
    kalip('san_taban', [(-0.084, 0.022, 0.0, 0.028, 0), (-0.06, 0.05, 0.0, 0.028, 0), (0.02, 0.047, 0.0, 0.025, 0), (0.12, 0.064, 0.0, 0.025, 0), (0.198, 0.028, 0.002, 0.027, 0)], k)
    for z, w, h in ((0.035, 0.05, 0.087), (0.11, 0.058, 0.064)):
        kalip('san_b%d' % int(z*1000), [(z - 0.012, w, 0.024, h, 0), (z + 0.012, w, 0.024, h - 0.004, 0)], d, adim=4, us=2.0)
    yol('san_arka', [(-0.042, 0.03, 0.06), (-0.04, -0.05, 0.075), (0, -0.074, 0.078), (0.04, -0.05, 0.075), (0.042, 0.03, 0.06)], 0.007, d)

def kar_botu():
    s = duz('suet', (150, 100, 52), 0.95)
    t = duz('taban', (50, 40, 32), 0.9)
    kurk = duz('kurk', (232, 222, 200), 1.0)
    kalip('kar_taban', [(-0.088, 0.025, 0.004, 0.04, 0), (-0.065, 0.057, 0.0, 0.042, 0), (0.1, 0.068, 0.0, 0.04, 0), (0.17, 0.058, 0.002, 0.042, 0), (0.21, 0.024, 0.014, 0.044, 0)], t)
    kalip('kar_govde', [(-0.08, 0.025, 0.034, 0.12, 0), (-0.058, 0.055, 0.032, 0.16, 0), (0.0, 0.058, 0.032, 0.15, 0), (0.06, 0.058, 0.032, 0.11, 0),
        (0.12, 0.064, 0.032, 0.092, 0), (0.17, 0.054, 0.032, 0.082, 0), (0.2, 0.026, 0.034, 0.058, 0)], s)
    silindir('kar_konc', (0, 0.008, 0.11), (0, 0.012, 0.225), 0.056, s, 0.062)
    for i in range(22):
        a = i*math.tau/22
        x, z = math.sin(a)*0.06, -0.012 + math.cos(a)*0.064
        silindir('kar_kurk%d' % i, (x, -z, 0.208), (x*1.08, -z*1.05, 0.245), 0.014, kurk, 0.006, 8)
    for i in range(3):
        cift('kar_bag%d' % i, 0.05 + i*0.022, 0.03, ara([(0.05, 0.122), (0.1, 0.1)], 0.05 + i*0.022)[0], 0.08, t, 0.004)

AYAKKABI = {
    'spor_beyaz': lambda: spor((236, 236, 238), (30, 90, 200)),
    'spor_siyah': lambda: spor((24, 24, 28), (220, 40, 40)),
    'spor_kirmizi': lambda: spor((190, 24, 30), (245, 245, 245)),
    'kundura_siyah': lambda: kundura((18, 16, 16)),
    'kundura_kahve': lambda: kundura((96, 48, 22)),
    'yumurta': yumurta,
    'terlik_banyo': banyo_terligi,
    'terlik_parmak': parmak_arasi,
    'sandalet': sandalet,
    'bot_kar': kar_botu,
}

# ---- başa ve boyna takılanlar ----
OTUR = 0.018

def kubbe(ad, g, z0, halkalar, malz, n=40, egik=0.0):
    taban = [g.yaricap(g.kafa, z0 + 0.012, 2*math.pi*j/n, cy=g.cy, dz=0.025) for j in range(n)]
    # şapka alna otursun: kenar aşağıda, tepe yerinde kalır
    z0 -= OTUR
    halkalar = [(dz + (OTUR if dz > 0 else 0), o, p) for dz, o, p in halkalar]
    bm = bmesh.new()
    V = []
    for dz, olc, pay in halkalar:
        V.append([bm.verts.new((math.sin(2*math.pi*j/n)*(taban[j]*olc + pay), g.cy - math.cos(2*math.pi*j/n)*(taban[j]*olc + pay),
                               z0 + dz + egik*math.cos(2*math.pi*j/n))) for j in range(n)])
    for a, b in zip(V, V[1:]):
        for j in range(n):
            bm.faces.new((a[j], a[(j+1) % n], b[(j+1) % n], b[j]))
    tepe = bm.verts.new((0, g.cy, z0 + halkalar[-1][0] + 0.004))
    for j in range(n):
        bm.faces.new((V[-1][j], V[-1][(j+1) % n], tepe))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    nesne(ad, bm, malz)
    return taban

def siper(ad, g, taban, z, uz, malz, acik=1.0, egim=-0.012):
    """alnın önüne uzanan siperlik"""
    n = len(taban)
    bm = bmesh.new()
    V = []
    for i in range(5):
        t = i/4
        sira = []
        for k in range(-8, 9):
            a = k/8*acik
            j = round(a/(2*math.pi)*n) % n
            r = taban[j] + 0.008 + t*uz*math.cos(a*math.pi/2/acik*0.9)
            sira.append(bm.verts.new((math.sin(a)*r, g.cy - math.cos(a)*r, z + egim*t - 0.012*(a/acik)**2*t)))
        V.append(sira)
    for a, b in zip(V, V[1:]):
        for j in range(len(a) - 1):
            bm.faces.new((a[j], a[j+1], b[j+1], b[j]))
    bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.006)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    nesne(ad, bm, malz)

def kep(g, renk):
    k = duz('kumas', renk, 0.85)
    z0 = g.ust - 0.082
    t = kubbe('kafa_kep', g, z0, [(0.0, 1.0, 0.005), (0.022, 0.99, 0.006), (0.044, 0.92, 0.006), (0.062, 0.79, 0.005), (0.076, 0.59, 0.004), (0.084, 0.33, 0.002)], k, egik=0.008)
    siper('kafa_siper', g, t, z0 + 0.012 - OTUR, 0.075, k)
    silindir('kafa_dugme', (0, g.cy, z0 + 0.079), (0, g.cy, z0 + 0.09), 0.009, k)

def kasket(g):
    k = duz('tuvit', (84, 76, 66), 0.98)
    z0 = g.ust - 0.075
    t = kubbe('kafa_kasket', g, z0, [(0.0, 1.0, 0.006), (0.026, 1.05, 0.009), (0.052, 1.0, 0.009), (0.07, 0.86, 0.008), (0.081, 0.6, 0.006), (0.086, 0.3, 0.004)], k, egik=-0.012)
    siper('kafa_siper', g, t, z0 + 0.012 - OTUR, 0.045, k, 0.85, -0.01)

def kis_beresi(g):
    k = duz('yun', (150, 26, 34), 1.0)
    z0 = g.ust - 0.088
    kubbe('kafa_bere', g, z0, [(0.0, 1.0, 0.007), (0.028, 0.99, 0.009), (0.052, 0.93, 0.008), (0.073, 0.81, 0.007), (0.09, 0.61, 0.006), (0.101, 0.35, 0.004)], k)
    n = 40
    taban = [g.yaricap(g.kafa, z0 + 0.012, 2*math.pi*j/n, cy=g.cy, dz=0.025) for j in range(n)]
    for i, dz in enumerate((0.004, 0.022)):
        boru('kafa_kivrim%d' % i, [(math.sin(2*math.pi*(j % n)/n)*(taban[j % n] + 0.008), g.cy - math.cos(2*math.pi*(j % n)/n)*(taban[j % n] + 0.008), z0 - OTUR + 0.006 + dz) for j in range(0, n + 1, 2)], 0.007, k)
    silindir('kafa_ponpon', (0, g.cy, z0 + 0.092), (0, g.cy, z0 + 0.132), 0.024, duz('pon', (238, 236, 230), 1.0), 0.018)

def hasir(g):
    k = duz('hasir', (214, 180, 112), 0.95)
    z0 = g.ust - 0.068
    t = kubbe('kafa_hasir', g, z0, [(0.0, 1.0, 0.007), (0.03, 0.97, 0.007), (0.052, 0.89, 0.006), (0.068, 0.72, 0.005), (0.076, 0.42, 0.003)], k)
    n = len(t)
    bm = bmesh.new()
    V = []
    for pay, dz in ((0.006, 0.01), (0.035, 0.0), (0.066, -0.002), (0.08, 0.008)):
        V.append([bm.verts.new((math.sin(2*math.pi*j/n)*(t[j] + pay), g.cy - math.cos(2*math.pi*j/n)*(t[j] + pay), z0 - OTUR + dz)) for j in range(n)])
    for a, b in zip(V, V[1:]):
        for j in range(n):
            bm.faces.new((a[j], a[(j+1) % n], b[(j+1) % n], b[j]))
    bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.005)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    nesne('kafa_kenar', bm, k)
    boru('kafa_kurdele', [(math.sin(2*math.pi*(j % n)/n)*(t[j % n] + 0.014), g.cy - math.cos(2*math.pi*(j % n)/n)*(t[j % n] + 0.014), z0 - OTUR + 0.022) for j in range(0, n + 1, 2)], 0.009, duz('kurdele', (40, 30, 26), 0.6))

def gozluk(g):
    cam = duz('cam', (12, 16, 22), 0.05, 0.9)
    c = duz('cerceve', (190, 160, 90), 0.25, 0.9)
    z = g.ust - 0.126
    y = g.on - 0.012
    p = g.vur((0.032, y - 0.3, z), (0, 1, 0))
    if p:
        y = min(p.y - 0.022, g.on - 0.004)
    for x in (-1, 1):
        cevre = []
        for i in range(20):
            a = 2*math.pi*i/20
            cx, cz = math.cos(a)*x, math.sin(a)
            # üstü düz, altı dışa doğru sarkık damla
            px = x*0.033 + math.cos(a)*x*0.025
            pz = z + math.sin(a)*(0.012 if cz > 0 else 0.022 + 0.004*max(cx, 0))
            cevre.append((px, y + 0.006*max(cx, 0)**2, pz))
        bm = bmesh.new()
        V = [bm.verts.new((q[0], q[1], q[2])) for q in cevre]
        bm.faces.new(V)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        nesne('kafa_cam%d' % x, bm, cam)
        boru('kafa_halka%d' % x, cevre + cevre[:1], 0.0014, c)
        boru('kafa_sap%d' % x, [(x*0.058, y + 0.006, z + 0.008), (x*(g.en + 0.006), g.cy - 0.03, z + 0.008), (x*(g.en + 0.006), g.cy + 0.012, z - 0.012)], 0.0018, c)
    boru('kafa_kopru', [(-0.01, y, z + 0.008), (0, y - 0.004, z + 0.012), (0.01, y, z + 0.008)], 0.0022, c)

def atki(g):
    k = duz('yun', (150, 34, 40), 1.0)
    b = duz('yun2', (214, 206, 188), 1.0)
    n = 24
    for i, (z, pay, r) in enumerate(((1.478, 0.012, 0.019), (1.500, 0.008, 0.02), (1.522, 0.003, 0.016))):
        P = []
        for j in range(n + 1):
            a = 2*math.pi*(j % n)/n
            u = min(g.yaricap(g.hepsi, z, a, cy=-0.012, dz=0.02, yedek=0.065), 0.072) + pay
            P.append((math.sin(a)*u, -0.012 - math.cos(a)*u, z - 0.016*math.cos(a) + 0.004*math.sin(3*a + i*2)))
        boru('gogus_sargi%d' % i, P, r, k)
    for x, boy, egik in ((0.028, 0.24, 0.02), (0.064, 0.17, 0.09)):
        zs = [1.47 - boy*i/4 for i in range(5)]
        orta = [Vector((x + egik*i/4*0.3, min(g.onu(z, x), g.onu(z, x + 0.03)) - 0.014 - 0.002*(x < 0.05), z)) for i, z in enumerate(zs)]
        bm = bmesh.new()
        V = [[bm.verts.new((q.x + dx, q.y, q.z)) for dx in (-0.028, -0.014, 0, 0.014, 0.028)] for q in orta]
        for p, q in zip(V, V[1:]):
            for j in range(4):
                bm.faces.new((p[j], q[j], q[j+1], p[j+1]))
        bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.007)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        nesne('gogus_uc%d' % int(x*1000), bm, k)
        alt = orta[-1]
        for j in range(9):
            sx = alt.x - 0.026 + j*0.0065
            silindir('gogus_sacak%d_%d' % (int(x*1000), j), (sx, alt.y, alt.z + 0.004), (sx, alt.y, alt.z - 0.03), 0.0022, k, 0.0012, 6)

AKSESUAR = {'kep': lambda g: kep(g, (30, 50, 96)), 'kasket': kasket, 'bere': kis_beresi, 'hasir': hasir, 'gozluk': gozluk, 'atki': atki}

def basli(d):
    """şapka ve gözlük miğfere göre değil çıplak başa göre oturur"""
    g = Govde(d)
    g.kafa = [Vector(p) for p in d['bas'] if p[2] > 1.4]
    g.ust = max(v.z for v in g.kafa)
    yuz = [v for v in g.kafa if g.ust - 0.19 < v.z < g.ust - 0.08]
    g.on, g.arka = min(v.y for v in yuz), max(v.y for v in yuz)
    g.en = max(abs(v.x) for v in yuz)
    g.cy = (g.on + g.arka)/2
    return g

def temiz():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats.clear()

def uv_ver():
    """kutu izdüşümü: doku her parçada aynı sıklıkta görünür"""
    for o in bpy.context.scene.collection.objects:
        me = o.data
        uv = me.uv_layers[0] if me.uv_layers else me.uv_layers.new(name='UVMap')
        for p in me.polygons:
            e = max(range(3), key=lambda i: abs(p.normal[i]))
            a, b = [i for i in range(3) if i != e]
            for li in p.loop_indices:
                v = me.vertices[me.loops[li].vertex_index].co
                uv.data[li].uv = (v[a]*14, v[b]*14)

def tek_ag(yol_, ad):
    uv_ver()
    l = list(bpy.context.scene.collection.objects)
    for o in l:
        o.select_set(True)
    bpy.context.view_layer.objects.active = l[0]
    bpy.ops.object.join()
    l[0].name = ad
    bpy.ops.export_scene.gltf(filepath=yol_, export_format='GLB', export_yup=True, export_apply=True)

os.makedirs(cikti, exist_ok=True)
for ad, yap in AYAKKABI.items():
    temiz()
    yap()
    tek_ag('%s/%s.glb' % (cikti, ad), 'ayakkabi')
for no in range(8):
    for ad, yap in AKSESUAR.items():
        temiz()
        yap(basli(OLCU['av%d' % no]))
        uv_ver()
        bitir('%s/%s_%d.glb' % (cikti, ad, no))
    b = basli(OLCU['av%d' % no])
    print('TAMAM', no, round(b.ust, 3), round(b.en, 3), round(Govde(OLCU['av%d' % no]).ust, 3))
