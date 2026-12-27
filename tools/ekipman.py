"""Ganimet teçhizatı: 3 seviye kask, çelik yelek, çanta; her karakter ölçüsüne göre.
blender -b -P tools/ekipman.py -- /tmp/olcu.json godot/ekipman"""
import sys, os
kaynak = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'techizat.py')).read()
exec(kaynak[:kaynak.index('for no in range(8):')])

YESIL = ((52, 62, 38), (112, 96, 66))

def bas_olcusu(g):
    """kask, alındaki gözlük sayılmadan çıplak başa oturur"""
    b = Govde(g.d)
    b.kafa = [Vector(p) for p in g.d['bas'] if p[2] > 1.4]
    b.ust = max(v.z for v in b.kafa)
    yuz = [v for v in b.kafa if b.ust - 0.19 < v.z < b.ust - 0.08]
    b.on, b.arka = min(v.y for v in yuz), max(v.y for v in yuz)
    b.en = max(abs(v.x) for v in yuz)
    b.cy = (b.on + b.arka)/2
    return b

def kask(g, sev):
    g = bas_olcusu(g)
    kumas = {1: mat((30, 70, 120), 0.35, 0.1), 2: mat((92, 100, 66), 0.75, desen=YESIL), 3: mat((38, 40, 42), 0.4, 0.5)}[sev]
    k = mat(SIYAH, 0.6)
    z0 = g.ust - 0.108
    pay = 0.006 + sev*0.0025
    n = 40
    taban = [g.yaricap(g.kafa, z0 + 0.04, 2*math.pi*j/n, cy=g.cy, dz=0.03) for j in range(n)]
    bm = bmesh.new()
    V = []
    H = g.ust - z0 + pay + 0.006
    for i in range(8):
        t = i/8*math.pi/2
        sira = []
        for j in range(n):
            a = 2*math.pi*j/n
            r = (taban[j] + pay)*math.cos(t)**0.75
            # arka ve yanlar aşağı iner, yüz açık kalır
            etek = -0.035*(sev > 1)*max(0.0, 0.55 - math.cos(a))*(i == 0)
            sira.append(bm.verts.new((math.sin(a)*r, g.cy - math.cos(a)*r, z0 + 0.022 + (H - 0.022)*math.sin(t) + etek)))
        V.append(sira)
    for i in range(len(V) - 1):
        for j in range(n):
            bm.faces.new((V[i][j], V[i][(j+1) % n], V[i+1][(j+1) % n], V[i+1][j]))
    tepe = bm.verts.new((0, g.cy, z0 + H))
    for j in range(n):
        bm.faces.new((V[-1][j], V[-1][(j+1) % n], tepe))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    nesne('kafa_kask', bm, kumas)
    boru('kafa_kenar', [(v[0], v[1], v[2]) for v in [( math.sin(a)*(taban[j]+pay), g.cy - math.cos(a)*(taban[j]+pay), z0 + 0.022 - 0.035*(sev > 1)*max(0.0, 0.55 - math.cos(a))) for j in range(0, n + 1, 2) for a in [2*math.pi*(j % n)/n] for j in [j % n]]], 0.0038, k)
    r = taban[n//4] + pay
    for x in (-1, 1):
        boru('kafa_kayis%d' % x, [(x*(r - 0.012), g.cy + 0.005, z0 + 0.02), (x*(g.en + 0.001), g.cy - 0.01, g.burun - 0.015), (x*g.en*0.74, g.cy - 0.05, g.burun - 0.07), (x*0.022, g.on + 0.022, g.burun - 0.09)], 0.0022, k)
    if sev == 2:
        kutu('kafa_yuva', (0, g.cy - taban[0] - pay, z0 + 0.06), (0.05, 0.02, 0.035), k, 0.006)
    if sev == 3:
        cm = mat((90, 120, 140), 0.05, 0.9)
        sargi('kafa_siper', g, g.kafa, aralik(g.ust - 0.082, g.ust - 0.048, 5), -1.1, 1.1, cm, 0.02, g.cy, kalin=0.004)
        for x in (-1, 1):
            silindir('kafa_mafsal%d' % x, (x*(r - 0.004), g.cy, z0 + 0.03), (x*(r + 0.016), g.cy, z0 + 0.03), 0.028, k)

def yelek(g, sev):
    renk, desen = {1: ((70, 72, 76), None), 2: ((92, 100, 66), YESIL), 3: ((30, 32, 34), None)}[sev]
    k = mat(renk, 0.85, desen=desen)
    s = mat(SIYAH, 0.6)
    pay = 0.006 + sev*0.005
    z0, z1 = 1.09 - 0.02*sev, 1.39
    on, arka = g.onu(1.24) - pay - 0.018, g.sirt(1.28) + pay
    tombul('gogus_yelek', k, (0, (on + arka)/2, (z0 + z1)/2), 0.3 + sev*0.014, z1 - z0, arka - on, 0.72, 0.95)
    # dikili şeritler ve ön cepler
    for i in range(4):
        zz = z0 + 0.05 + i*0.045
        boru('gogus_dikis%d' % i, [(-0.12, on - 0.004, zz), (0, on - 0.016, zz), (0.12, on - 0.004, zz)], 0.005, s)
    if sev == 1:
        for x in (-0.07, 0.07):
            tombul('gogus_cep%d' % int(x*100), k, (x, on - 0.014, z0 + 0.07), 0.095, 0.1, 0.045, 0.9, 0.92)
    z = 1.30
    for yon, ad in ((-1, 'on'), (1, 'arka')):
        y = (g.onu(z) - pay - 0.008) if yon < 0 else (g.sirt(z) + pay + 0.008)
        kutu('gogus_plaka' + ad, (0, y, z), (0.24 + sev*0.015, 0.02 + sev*0.008, 0.26), k, 0.02)
    for x in (-1, 1):
        px = x*0.1
        kayis(g, 'gogus_omuz%d' % x, [(px, g.onu(1.38, px), 1.38), (px, g.onu(1.46, px), 1.46), (px, 0.0, g.omuz(px, 0.0)), (px, g.sirt(1.45), 1.45), (px, g.sirt(1.37), 1.37)], 0.055 + sev*0.008, k, pay)
    if sev >= 2:
        for x in (-0.085, 0.0, 0.085):
            kutu('gogus_sarjor%d' % int(x*100), (x, g.onu(1.17, x) - pay - 0.028, 1.17), (0.07, 0.045, 0.11), k, 0.012)
    if sev == 3:
        sargi('gogus_yaka', g, g.govde + g.kafa, aralik(1.49, 1.53, 4), 0.7, 2*math.pi - 0.7, k, 0.016, 0.008, kalin=0.014)
        for x in (-1, 1):
            kutu('gogus_omuzluk%d' % x, (x*(g.d['kolL'][0] - 0.02), 0.012, g.omuz(x*(g.d['kolL'][0] - 0.025))), (0.1, 0.13, 0.045), k, 0.02, Matrix.Rotation(x*0.45, 3, 'Y'))

def sirtcanta(g, sev):
    renk, desen, en, boy, derin = {1: ((128, 58, 40), None, 0.25, 0.3, 0.1), 2: ((92, 100, 66), YESIL, 0.3, 0.4, 0.15), 3: ((96, 82, 56), ((48, 44, 32), (128, 112, 78)), 0.34, 0.5, 0.19)}[sev]
    k = mat(renk, 0.9, desen=desen)
    y = canta(g, k, en, boy, derin, 1.29)
    dis = y + derin*0.55
    if sev >= 2:
        # dikili şeritler
        for i in range(3):
            zz = 1.29 + boy*(0.2 - i*0.075)
            boru('gogus_molle%d' % i, [(-en*0.2, dis + 0.016, zz), (0, dis + 0.02, zz), (en*0.2, dis + 0.016, zz)], 0.006, mat((60, 62, 44), 0.9))
    if sev == 3:
        # tepede yatak rulosu, altta mat
        rulo('gogus_rulo', 1.29 + boy*0.58 + 0.035, y, en*1.08, 0.055, mat((76, 86, 56), 0.95))
        tombul('gogus_alt', k, (0, y + 0.02, 1.29 - boy*0.58), en*0.84, 0.11, derin*0.8)

for no in range(8):
    for sev in (1, 2, 3):
        for ad, yap in (('kask', kask), ('yelek', yelek), ('canta', sirtcanta)):
            bpy.ops.wm.read_factory_settings(use_empty=True)
            mats.clear()
            yap(Govde(OLCU['av%d' % no]), sev)
            bitir('%s/%s%d_%d.glb' % (cikti, ad, sev, no))
    print('TAMAM', no)
