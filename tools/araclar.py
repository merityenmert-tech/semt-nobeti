"""Sokak araçları: dönen tekerlekli, içi görünen modeller.
blender -b -P tools/araclar.py -- godot/arac
-y ön, z yukarı (Godot'ta +z ileri olur). "boya" adlı malzeme oyunda renklendirilir."""
import bpy, bmesh, math, sys
from mathutils import Vector, Matrix

cikti = sys.argv[sys.argv.index('--') + 1]
mats = {}

def mat(ad, rgb=(128, 128, 128), puruz=0.5, metal=0.0, alfa=1.0, isik=0.0):
    if ad not in mats:
        m = bpy.data.materials.new(ad)
        m.use_nodes = True
        b = m.node_tree.nodes['Principled BSDF']
        r = tuple(((c/255 + 0.055)/1.055)**2.4 for c in rgb) + (1,)
        b.inputs['Base Color'].default_value = r
        b.inputs['Roughness'].default_value = puruz
        b.inputs['Metallic'].default_value = metal
        if alfa < 1:
            b.inputs['Alpha'].default_value = alfa
            m.blend_method = 'BLEND'
        if isik:
            b.inputs['Emission Color'].default_value = r
            b.inputs['Emission Strength'].default_value = isik
        mats[ad] = m
    return mats[ad]

def boya(): return mat('boya', (200, 200, 205), 0.22, 0.45)
def lastik(): return mat('lastik', (22, 22, 24), 0.9)
def jant(): return mat('jant', (185, 188, 192), 0.3, 0.9)
def siyah(): return mat('siyah', (28, 29, 32), 0.6)
def deri(): return mat('deri', (52, 46, 44), 0.7)
def cam(): return mat('cam', (120, 160, 185), 0.05, 0.3, 0.28)
def far_(): return mat('far', (255, 244, 214), 0.2, 0, 1, 1.2)
def stop_(): return mat('stop', (190, 20, 25), 0.3, 0, 1, 0.8)
def plaka(): return mat('plaka', (235, 236, 238), 0.5)

def nesne(ad, bm, m, duz=False):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(ad)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(m)
    for p in me.polygons:
        p.use_smooth = not duz
    o = bpy.data.objects.new(ad, me)
    bpy.context.collection.objects.link(o)
    return o

def kutu(ad, orta, boy, m, yuvar=0.03, don=None):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=boy, verts=bm.verts)
    if yuvar:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(yuvar, min(boy)*0.45), segments=3, profile=0.6, affect='EDGES')
    bmesh.ops.transform(bm, matrix=Matrix.Translation(orta) @ (don or Matrix()).to_4x4(), verts=bm.verts)
    return nesne(ad, bm, m)

def profil(ad, noktalar, x0, x1, m, yuvar=0.07):
    """yandan görünüş (y,z) çokgeni x boyunca uzatılır"""
    bm = bmesh.new()
    V = [bm.verts.new((x0, y, z)) for y, z in noktalar]
    f = bm.faces.new(V)
    e = bmesh.ops.extrude_face_region(bm, geom=[f])
    bmesh.ops.translate(bm, vec=(x1 - x0, 0, 0), verts=[v for v in e['geom'] if isinstance(v, bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if yuvar:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=yuvar, segments=3, profile=0.55, affect='EDGES', clamp_overlap=True)
    return nesne(ad, bm, m)

def dortgen(ad, p, m):
    bm = bmesh.new()
    bm.faces.new([bm.verts.new(v) for v in p])
    return nesne(ad, bm, m, True)

def silindir(ad, a, b, r, m, kenar=20, r2=None):
    a, b = Vector(a), Vector(b)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=kenar, radius1=r, radius2=r if r2 is None else r2, depth=(b - a).length)
    bmesh.ops.transform(bm, matrix=Matrix.Translation((a + b)/2) @ (b - a).to_track_quat('Z', 'Y').to_matrix().to_4x4(), verts=bm.verts)
    return nesne(ad, bm, m, kenar < 8)

def halka(ad, R, r, m, eksen='y', n=28, k=8, merkez=(0, 0, 0)):
    bm = bmesh.new()
    V = []
    for i in range(n):
        a = 2*math.pi*i/n
        sira = []
        for j in range(k):
            b = 2*math.pi*j/k
            q = R + r*math.cos(b)
            p = (q*math.cos(a), r*math.sin(b), q*math.sin(a)) if eksen == 'y' else (r*math.sin(b), q*math.cos(a), q*math.sin(a))
            sira.append(bm.verts.new(Vector(p) + Vector(merkez)))
        V.append(sira)
    for i in range(n):
        for j in range(k):
            bm.faces.new((V[i][j], V[(i+1) % n][j], V[(i+1) % n][(j+1) % k], V[i][(j+1) % k]))
    return nesne(ad, bm, m)

def teker(ad, yer, r, g):
    """kendi merkezinde döner: parçalar başlangıç noktasında çizilip taşınır"""
    l = [halka(ad + '_lastik', r - g*0.34, g*0.36, lastik(), 'x'),
         silindir(ad + '_yanak', (-g*0.3, 0, 0), (g*0.3, 0, 0), r - g*0.45, lastik()),
         silindir(ad + '_cember', (-g*0.33, 0, 0), (g*0.33, 0, 0), r*0.6, jant()),
         silindir(ad + '_gobek', (-g*0.4, 0, 0), (g*0.4, 0, 0), r*0.14, siyah())]
    for i in range(5):
        a = 2*math.pi*i/5
        for x in (-g*0.345, g*0.345):
            l.append(kutu(ad + '_delik%d%d' % (i, x > 0), (x, math.sin(a)*r*0.36, math.cos(a)*r*0.36), (0.008, r*0.17, r*0.3), siyah(), 0, Matrix.Rotation(-a, 3, 'X')))
    o = birlestir(l, ad)
    o.location = yer
    return o

def birlestir(l, ad):
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for o in l:
        o.select_set(True)
    bpy.context.view_layer.objects.active = l[0]
    if len(l) > 1:
        bpy.ops.object.join()
    l[0].name = ad
    return l[0]

def direksiyon(yer, R=0.17):
    l = [halka('direksiyon_h', R, 0.022, siyah()), silindir('direksiyon_g', (0, -0.03, 0), (0, 0.02, 0), 0.045, siyah())]
    for a in (0, math.pi, -math.pi/2):
        l.append(kutu('direksiyon_k%d' % int(a*10), (math.cos(a)*R/2, 0, math.sin(a)*R/2), (R, 0.02, 0.03), jant(), 0.006, Matrix.Rotation(-a, 3, 'Y')))
    o = birlestir(l, 'direksiyon')
    o.location = yer
    o.rotation_euler = (-0.38, 0, 0)

def koltuk(x, y, z=0.45, gen=0.52):
    kutu('govde_koltuk', (x, y, z), (gen, 0.5, 0.14), deri(), 0.05)
    kutu('govde_sirtlik', (x, y + 0.28, z + 0.32), (gen, 0.13, 0.62), deri(), 0.06, Matrix.Rotation(-0.16, 3, 'X'))
    kutu('govde_baslik', (x, y + 0.35, z + 0.72), (gen*0.5, 0.1, 0.17), deri(), 0.05, Matrix.Rotation(-0.16, 3, 'X'))

def ayna(x, y, z):
    s = 1 if x > 0 else -1
    kutu('govde_aynakol%d' % s, (x + s*0.04, y, z - 0.03), (0.09, 0.03, 0.03), siyah(), 0.008)
    kutu('govde_ayna%d' % s, (x + s*0.11, y, z), (0.08, 0.09, 0.12), boya(), 0.035)

def otomobil(L=4.4, W=1.76, bel=0.92, tavan=1.45, r=0.33, kabin=(-0.75, 1.05), arka_eg=0.45, on_eg=0.6, tip='sedan'):
    on, ar = -L/2, L/2
    k0, k1 = kabin
    x = W/2
    dingil_on, dingil_ar = on + 0.8, ar - 0.82
    def kemer(c):
        R = r + 0.07
        return [(c - R, 0.3), (c - R*0.72, 0.3 + R*0.78), (c, 0.3 + R*1.05), (c + R*0.72, 0.3 + R*0.78), (c + R, 0.3)]
    # ön ve arka bloklar tekerlek davlumbazlı; ortası içi boş kabin
    profil('govde_on', [(on, 0.34), (on + 0.02, 0.66), (on + 0.22, 0.78), (k0 - 0.02, bel), (k0 - 0.02, 0.3)] + kemer(dingil_on)[::-1] + [(on + 0.15, 0.27)], -x, x, boya())
    arka_ust = [(k1 + 0.02, 0.3), (k1 + 0.02, bel)]
    if tip == 'pikap':
        arka_ust = [(k1 + 0.02, 0.3), (k1 + 0.02, 0.58)]
        profil('govde_arka', arka_ust + [(ar - 0.02, 0.58), (ar, 0.3)] + kemer(dingil_ar)[::-1], -x + 0.02, x - 0.02, boya(), 0.03)
        for s in (-1, 1):
            kutu('govde_kasayan%d' % s, (s*(x - 0.05), (k1 + ar)/2 + 0.02, 0.8), (0.1, ar - k1 - 0.06, 0.46), boya(), 0.03)
        kutu('govde_kapak', (0, ar - 0.05, 0.8), (W - 0.04, 0.09, 0.46), boya(), 0.03)
    elif tip == 'hatch':
        profil('govde_arka', arka_ust + [(ar - 0.06, bel - 0.02), (ar, 0.66), (ar - 0.03, 0.3)] + kemer(dingil_ar)[::-1], -x, x, boya())
    else:
        profil('govde_arka', arka_ust + [(ar - 0.1, bel - 0.04), (ar, 0.72), (ar - 0.03, 0.3)] + kemer(dingil_ar)[::-1], -x, x, boya())
    kutu('govde_taban', (0, (k0 + k1)/2, 0.3), (W - 0.04, k1 - k0 + 0.1, 0.08), siyah(), 0)
    for s in (-1, 1):
        kutu('govde_kapi%d' % s, (s*(x - 0.045), (k0 + k1)/2, (bel + 0.27)/2), (0.09, k1 - k0 + 0.06, bel - 0.27), boya(), 0.035)
        for yy in ((k0 + k1)/2 - 0.05, k1 - 0.14):
            kutu('govde_kol%d%d' % (s, int(yy*100)), (s*(x + 0.005), yy, bel - 0.13), (0.02, 0.13, 0.03), siyah(), 0.008)
        ayna(s*x, k0 + 0.12, bel + 0.07)
    # tavan, direkler, camlar
    t0, t1 = k0 + on_eg, k1 - arka_eg
    xt = x - 0.16
    profil('govde_tavan', [(t0 - 0.04, tavan - 0.07), (t0 + 0.12, tavan), (t1 - 0.12, tavan), (t1 + 0.04, tavan - 0.07)], -xt, xt, boya(), 0.025)
    for s in (-1, 1):
        for a, b, g in (((s*(x - 0.07), k0, bel), (s*xt, t0, tavan - 0.06), 0.038), ((s*(x - 0.07), k1, bel), (s*xt, t1, tavan - 0.06), 0.06), ((s*(x - 0.07), (t0 + t1)/2 + 0.05, bel), (s*xt, (t0 + t1)/2 + 0.05, tavan - 0.06), 0.035)):
            silindir('govde_direk%d%d' % (s, int(a[1]*100)), a, b, g, siyah() if g < 0.05 else boya(), 8)
        dortgen('cam_yan%d' % s, [(s*(x - 0.07), k0 + 0.04, bel), (s*(x - 0.07), k1 - 0.04, bel), (s*xt, t1, tavan - 0.07), (s*xt, t0, tavan - 0.07)], cam())
    dortgen('cam_on', [(-x + 0.1, k0, bel), (x - 0.1, k0, bel), (xt, t0, tavan - 0.06), (-xt, t0, tavan - 0.06)], cam())
    dortgen('cam_arka', [(-x + 0.1, k1, bel), (x - 0.1, k1, bel), (xt, t1, tavan - 0.06), (-xt, t1, tavan - 0.06)], cam())
    # torpido, gösterge, koltuklar
    kutu('govde_torpido', (0, k0 + 0.14, bel - 0.08), (W - 0.2, 0.34, 0.2), siyah(), 0.07)
    kutu('govde_gosterge', (0.4, k0 + 0.3, bel + 0.02), (0.34, 0.06, 0.11), mat('ekran', (40, 90, 120), 0.3, 0, 1, 0.6), 0.02)
    kutu('govde_ekran', (0.0, k0 + 0.31, bel - 0.04), (0.26, 0.04, 0.17), mat('ekran'), 0.015)
    direksiyon((0.4, k0 + 0.46, bel - 0.04))
    yk = k0 + 1.0
    for s in (-0.4, 0.4):
        koltuk(s, yk)
    if k1 - yk > 0.75:
        koltuk(0, min(k1 - 0.35, yk + 0.75), 0.45, W - 0.35)
    # far, stop, tampon, plaka, ızgara
    for s in (-1, 1):
        kutu('govde_far%d' % s, (s*(x - 0.3), on + 0.04, 0.63), (0.34, 0.09, 0.12), far_(), 0.04)
        kutu('govde_stop%d' % s, (s*(x - 0.24), ar - 0.035, 0.7), (0.3, 0.08, 0.14), stop_(), 0.035)
    kutu('govde_izgara', (0, on + 0.02, 0.55), (0.6, 0.06, 0.13), siyah(), 0.03)
    for y, ad in ((on - 0.005, 'on'), (ar + 0.005, 'arka')):
        kutu('govde_tampon' + ad, (0, y + (0.08 if ad == 'on' else -0.08), 0.39), (W + 0.02, 0.2, 0.19), siyah(), 0.07)
        kutu('govde_plaka' + ad, (0, y + (-0.03 if ad == 'on' else 0.03), 0.44), (0.5, 0.02, 0.11), plaka(), 0.004)
    for s, n1 in ((-1, 'S'), (1, 'R')):
        teker('tekerO' + n1, (s*(x - 0.1), dingil_on, r), r, 0.23)
        teker('tekerA' + n1, (s*(x - 0.1), dingil_ar, r), r, 0.23)

def sedan(): otomobil()
def hatch(): otomobil(L=3.9, W=1.7, kabin=(-0.7, 1.55), arka_eg=0.35, tip='hatch')
def taksi():
    otomobil()
    kutu('govde_taksitabela', (0, 0.15, 1.54), (0.5, 0.2, 0.15), mat('tabela', (255, 214, 40), 0.3, 0, 1, 1.0), 0.04)
def pikap(): otomobil(L=5.1, W=1.9, bel=1.08, tavan=1.82, r=0.41, kabin=(-1.05, 0.7), arka_eg=0.12, on_eg=0.45, tip='pikap')
def minibus(): otomobil(L=5.4, W=2.0, bel=1.15, tavan=2.25, r=0.37, kabin=(-1.75, 2.55), arka_eg=0.08, on_eg=0.6, tip='hatch')

def motosiklet():
    r = 0.33
    teker('tekerOR', (0, -0.72, r), r, 0.13)
    teker('tekerAR', (0, 0.66, r), r, 0.17)
    kutu('govde_motor', (0, -0.02, 0.42), (0.26, 0.5, 0.3), siyah(), 0.07)
    for i in range(4):
        kutu('govde_kanat%d' % i, (0, -0.1, 0.36 + i*0.055), (0.32, 0.3, 0.015), jant(), 0.005)
    profil('govde_depo', [(-0.42, 0.66), (-0.3, 0.92), (0.0, 0.95), (0.18, 0.76), (-0.05, 0.6)], -0.16, 0.16, boya(), 0.08)
    profil('govde_kuyruk', [(0.55, 0.66), (0.98, 0.86), (0.95, 0.7), (0.62, 0.55)], -0.11, 0.11, boya(), 0.05)
    kutu('govde_sele', (0, 0.36, 0.76), (0.27, 0.64, 0.11), deri(), 0.05)
    for s in (-1, 1):
        silindir('govde_maşa%d' % s, (s*0.1, -0.72, r), (s*0.1, -0.45, 1.02), 0.028, jant(), 10)
        silindir('govde_salincak%d' % s, (s*0.12, 0.66, r), (s*0.1, 0.12, 0.46), 0.03, siyah(), 8)
    silindir('govde_egzoz', (0.19, 0.05, 0.3), (0.2, 0.92, 0.44), 0.055, jant(), 12)
    silindir('govde_far', (0, -0.62, 0.9), (0, -0.46, 0.9), 0.09, siyah())
    silindir('govde_farcam', (0, -0.63, 0.9), (0, -0.62, 0.9), 0.075, far_())
    kutu('govde_stop', (0, 0.99, 0.8), (0.12, 0.04, 0.07), stop_(), 0.015)
    kutu('govde_camurluk', (0, -0.74, 0.7), (0.17, 0.42, 0.04), boya(), 0.02, Matrix.Rotation(0.08, 3, 'X'))
    l = [silindir('direksiyon_b', (-0.36, 0, 0), (0.36, 0, 0), 0.018, siyah(), 10)]
    for s in (-1, 1):
        l.append(silindir('direksiyon_t%d' % s, (s*0.24, 0, 0), (s*0.37, 0, 0), 0.028, lastik(), 10))
    birlestir(l, 'direksiyon').location = (0, -0.43, 1.06)

def atv():
    r = 0.34
    for s, n1 in ((-1, 'S'), (1, 'R')):
        teker('tekerO' + n1, (s*0.54, -0.64, r), r, 0.28)
        teker('tekerA' + n1, (s*0.56, 0.62, r), r, 0.32)
        kutu('govde_camurluk%d' % s, (s*0.5, -0.64, 0.75), (0.34, 0.66, 0.09), boya(), 0.04)
        kutu('govde_camurluka%d' % s, (s*0.5, 0.64, 0.77), (0.36, 0.7, 0.09), boya(), 0.04)
    kutu('govde_sasi', (0, 0, 0.45), (0.46, 1.5, 0.22), siyah(), 0.06)
    kutu('govde_motor', (0, 0, 0.42), (0.6, 0.52, 0.3), siyah(), 0.08)
    profil('govde_burun', [(-0.9, 0.55), (-0.75, 0.84), (-0.3, 0.96), (-0.1, 0.74), (-0.5, 0.55)], -0.26, 0.26, boya(), 0.07)
    kutu('govde_sele', (0, 0.32, 0.8), (0.34, 0.72, 0.14), deri(), 0.06)
    for y, z in ((-0.98, 0.72), (0.98, 0.84)):
        for x in (-0.3, 0, 0.3):
            silindir('govde_raf%d%d' % (int(y*10), int(x*10)), (x, y*0.72, z), (x, y, z), 0.016, jant(), 8)
        silindir('govde_rafu%d' % int(y*10), (-0.32, y, z), (0.32, y, z), 0.018, jant(), 8)
    for s in (-1, 1):
        kutu('govde_far%d' % s, (s*0.14, -0.86, 0.7), (0.13, 0.05, 0.08), far_(), 0.02)
    silindir('govde_mil', (0, -0.3, 0.9), (0, -0.2, 1.08), 0.03, siyah(), 10)
    l = [silindir('direksiyon_b', (-0.4, 0, 0), (0.4, 0, 0), 0.02, siyah(), 10)]
    for s in (-1, 1):
        l.append(silindir('direksiyon_t%d' % s, (s*0.28, 0, 0), (s*0.41, 0, 0), 0.03, lastik(), 10))
    birlestir(l, 'direksiyon').location = (0, -0.19, 1.1)

for yap in (sedan, hatch, taksi, pikap, minibus, motosiklet, atv):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats.clear()
    yap()
    grup = {}
    for o in list(bpy.context.scene.collection.objects):
        grup.setdefault(o.name.split('_')[0], []).append(o)
    for ad, l in grup.items():
        birlestir(l, ad)
    bpy.ops.export_scene.gltf(filepath='%s/%s.glb' % (cikti, yap.__name__), export_format='GLB', export_yup=True, export_apply=True)
    print('TAMAM', yap.__name__)
