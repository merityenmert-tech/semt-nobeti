"""Kahramanların özgün teçhizatı: Blender'da modellenir, karakterin ölçüsüne oturtulur.
Çalıştırma: blender -b -P tools/techizat.py -- olcu.json çıktı_klasörü
Koordinatlar modelin bağlanma uzayı: x yan, -y ön, z yukarı. Parça adının başı takılacağı kemiktir."""
import bpy, bmesh, json, math, sys
from mathutils.bvhtree import BVHTree
from mathutils import Vector, Matrix, noise

olcu_yolu, cikti = sys.argv[sys.argv.index('--') + 1:]
OLCU = json.load(open(olcu_yolu))

def srgb(r, g, b):
    return tuple(((c/255 + 0.055)/1.055)**2.4 for c in (r, g, b)) + (1,)

mats = {}
def mat(renk, puruz=0.85, metal=0.0, desen=None):
    """desen verilirse kumaşa kamuflaj lekesi köşe rengiyle işlenir"""
    anahtar = (renk, puruz, metal, desen)
    if anahtar not in mats:
        m = bpy.data.materials.new('m%d' % len(mats))
        m.use_nodes = True
        b = m.node_tree.nodes['Principled BSDF']
        b.inputs['Base Color'].default_value = srgb(*renk)
        b.inputs['Roughness'].default_value = puruz
        b.inputs['Metallic'].default_value = metal
        if desen:
            n = m.node_tree.nodes.new('ShaderNodeVertexColor')
            n.layer_name = 'Col'
            m.node_tree.links.new(n.outputs['Color'], b.inputs['Base Color'])
        mats[anahtar] = (m, renk, desen)
    return mats[anahtar]

def nesne(ad, bm, malz):
    me = bpy.data.meshes.new(ad)
    bm.to_mesh(me)
    bm.free()
    m, renk, desen = malz
    me.materials.append(m)
    for p in me.polygons:
        p.use_smooth = True
    if desen:
        col = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
        for i, v in enumerate(me.vertices):
            t = noise.noise(v.co * 28.0)
            u = noise.noise(v.co * 41.0 + Vector((7, 3, 1)))
            c = desen[0] if t > 0.18 else desen[1] if u > 0.2 else renk
            col.data[i].color = srgb(*c)
    o = bpy.data.objects.new(ad, me)
    bpy.context.collection.objects.link(o)
    return o

def kutu(ad, orta, boy, malz, yuvar=0.025, don=None, bol=4):
    """yumuşak köşeli, kumaş kırışığı verilmiş kutu"""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=boy, verts=bm.verts)
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(yuvar, min(boy)*0.45), segments=3, profile=0.6, affect='EDGES')
    bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if e.calc_length() > 0.045], cuts=bol, use_grid_fill=True)
    if malz[2]:
        bm.normal_update()
        for v in bm.verts:
            v.co += v.normal * noise.noise((v.co + Vector(orta)) * 22.0) * 0.006
    M = Matrix.Translation(orta) @ (don or Matrix()).to_4x4()
    bmesh.ops.transform(bm, matrix=M, verts=bm.verts)
    return nesne(ad, bm, malz)

def silindir(ad, a, b, r, malz, r2=None, kenar=16):
    a, b = Vector(a), Vector(b)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=kenar, radius1=r, radius2=r if r2 is None else r2, depth=(b - a).length)
    bmesh.ops.bevel(bm, geom=[e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > 1.0], offset=r*0.18, segments=2, affect='EDGES')
    M = Matrix.Translation((a + b)/2) @ (b - a).to_track_quat('Z', 'Y').to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=M, verts=bm.verts)
    return nesne(ad, bm, malz)

def boru(ad, noktalar, r, malz, genis=1.0):
    """noktalardan geçen kayış ya da kablo"""
    cu = bpy.data.curves.new(ad, 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = r
    cu.bevel_resolution = 3
    cu.resolution_u = 10
    cu.use_fill_caps = True
    s = cu.splines.new('BEZIER')
    s.bezier_points.add(len(noktalar) - 1)
    for p, q in zip(s.bezier_points, noktalar):
        p.co = q
        p.handle_left_type = p.handle_right_type = 'AUTO'
    o = bpy.data.objects.new(ad + '_c', cu)
    bpy.context.collection.objects.link(o)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    bpy.data.objects.remove(o)
    bm = bmesh.new()
    bm.from_mesh(me)
    return nesne(ad, bm, malz)

class Govde:
    def __init__(self, d):
        self.d = d
        u = d['ucgen']
        P = [Vector(u[i:i+3]) for i in range(0, len(u), 3)]
        self.yuzey = BVHTree.FromPolygons(P, [(i, i+1, i+2) for i in range(0, len(P), 3)])
        self.burun = d['kafa'][1] + 0.052
        self.kafa = [Vector(p) for p in d['v']['Bip01 Head']]
        self.govde = [Vector(p) for k, l in d['v'].items() if any(s in k for s in ('Spine', 'Neck', 'Pelvis', 'Clavicle')) for p in l]
        self.hepsi = [Vector(p) for l in d['v'].values() for p in l]
        self.ust = max(v.z for v in self.kafa)
        yuz = [v for v in self.kafa if self.ust - 0.2 < v.z < self.ust - 0.09]
        self.on = min(v.y for v in yuz)
        self.arka = max(v.y for v in yuz)
        self.en = max(abs(v.x) for v in yuz)
        self.cy = (self.on + self.arka)/2
    def vur(self, basla, yon):
        return self.yuzey.ray_cast(Vector(basla), Vector(yon).normalized(), 2.0)[0]
    def cevre(self, z, aci, cy, yedek=0.09, dis=0.3):
        """dışarıdan merkeze doğru ışın: o açıda ilk yüzeyin uzaklığı"""
        d = Vector((math.sin(aci), -math.cos(aci), 0))
        p = self.vur((d.x*dis, cy + d.y*dis, z), -d)
        return math.hypot(p.x, p.y - cy) if p else yedek
    def yaricap(self, noktalar, z, aci, cx=0.0, cy=0.0, dz=0.012, pencere=0.22, yedek=0.09):
        yon = (math.sin(aci), -math.cos(aci))
        en = 0.0
        for v in noktalar:
            if abs(v.z - z) < dz:
                x, y = v.x - cx, v.y - cy
                r = math.hypot(x, y)
                if r > en and (x*yon[0] + y*yon[1]) > r*math.cos(pencere):
                    en = r
        return en or yedek
    def sirt(self, z):
        l = [p.y for x in (-0.09, -0.04, 0.04, 0.09) for dz in (-0.08, 0, 0.08) if (p := self.vur((x, 0.6, z + dz), (0, -1, 0)))]
        return sum(sorted(l)[-4:])/4 if l else 0.1
    def onu(self, z, x=0.0):
        p = self.vur((x, -0.6, z), (0, 1, 0))
        return p.y if p else -0.12
    def omuz(self, x, y=0.02):
        p = self.vur((x, y, 1.585), (0, 0, -1))
        return p.z if p else 1.5

def sargi(ad, g, noktalar, zler, a0, a1, malz, pay, cy=0.0, kalin=0.006, kat=0.0, adim=48):
    """gövdeye/başa göre ölçülen, etrafını saran kumaş (maske, atkı, bant)"""
    bm = bmesh.new()
    R = [[g.cevre(z, a0 + (a1 - a0)*j/adim, cy, dis=0.17) for j in range(adim + 1)] for z in zler]
    R = [[max(R[max(i-1, 0)][j], R[i][j], R[min(i+1, len(R)-1)][j]) for j in range(adim + 1)] for i in range(len(R))]
    for _ in range(3):  # pürüzleri yumuşat, ama yüzün içine gömülmesin
        S = [[(l[max(j-1, 0)] + l[j]*2 + l[min(j+1, adim)])/4 for j in range(adim + 1)] for l in R]
        R = [[max(S[i][j], R[i][j] - 0.002) for j in range(adim + 1)] for i in range(len(R))]
    V = []
    for i, z in enumerate(zler):
        sira = []
        for j in range(adim + 1):
            a = a0 + (a1 - a0)*j/adim
            r = R[i][j] + pay + kat*abs(math.sin(z*240 + a*3))
            sira.append(bm.verts.new((math.sin(a)*r, cy - math.cos(a)*r, z)))
        V.append(sira)
    for i in range(len(zler) - 1):
        for j in range(adim):
            bm.faces.new((V[i][j], V[i][j+1], V[i+1][j+1], V[i+1][j]))
    bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=-kalin)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return nesne(ad, bm, malz)

def kayis(g, ad, noktalar, gen, malz, pay=0.007):
    """noktaları gövde yüzeyine oturtulan yassı kayış"""
    yol = []
    for a, b in zip(noktalar, noktalar[1:]):
        for i in range(8):
            yol.append(Vector(a).lerp(Vector(b), i/8))
    yol.append(Vector(noktalar[-1]))
    otur = []
    for p in yol:
        y = g.yuzey.find_nearest(p)
        q, n = y[0], y[1]
        if (p - q).dot(n) < 0:
            n = -n
        otur.append((q + n*pay, n))
    for _ in range(3):
        otur = [otur[0]] + [((otur[i-1][0] + otur[i][0]*2 + otur[i+1][0])/4, otur[i][1]) for i in range(1, len(otur)-1)] + [otur[-1]]
    bm = bmesh.new()
    V = []
    for i, (p, n) in enumerate(otur):
        t = otur[min(i+1, len(otur)-1)][0] - otur[max(i-1, 0)][0]
        yan = t.cross(n).normalized()*gen/2
        V.append((bm.verts.new(p - yan), bm.verts.new(p + yan)))
    for a, b in zip(V, V[1:]):
        bm.faces.new((a[0], a[1], b[1], b[0]))
    bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.006)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return nesne(ad, bm, malz)

def aralik(a, b, n):
    return [a + (b - a)*i/(n - 1) for i in range(n)]

SIYAH = (24, 24, 26)

def tombul(ad, malz, orta, en, boy, derin, ust=0.82, alt=0.9, kok=0.0, n=32, adim=14):
    """dikişli çanta gövdesi: yuvarlak köşeli kesit, altı dolgun, tepesi kubbeli, kumaş kırışıklı"""
    ox, oy, oz = orta
    bm = bmesh.new()
    V = []
    for i in range(adim + 1):
        t = i/adim
        z = oz - boy/2 + boy*t
        ucu = max(0.0, 1.0 - abs(2*t - 1)**5)**0.35  # uçlar yuvarlanır
        en_o = 1.0 if t < 0.55 else 1.0 + (ust - 1.0)*((t - 0.55)/0.45)**1.5
        if t < 0.15:
            en_o = alt + (1.0 - alt)*t/0.15
        sis = 1.0 + 0.14*math.sin(math.pi*min(1.0, t*1.35))
        w = en/2*en_o*(0.45 + 0.55*ucu)
        d = derin/2*(sis if derin > 0.07 else 1.0)*(0.9 if t > 0.7 else 1.0)*(0.4 + 0.6*ucu)
        sira = []
        for j in range(n):
            a = 2*math.pi*j/n
            c, sn = math.cos(a), math.sin(a)
            x = ox + w*math.copysign(abs(c)**0.55, c)
            y = oy + d*math.copysign(abs(sn)**0.6, sn)
            # sırta yaslanan yüz düz kalır, dış yüz bombelidir
            if sn < 0:
                y = max(y, oy - derin/2 + kok)
            v = Vector((x, y, z))
            kirisik = noise.noise(v*26.0)*0.0055 if 0.05 < t < 0.95 else 0.0
            sira.append(bm.verts.new((x + c*kirisik, y + sn*kirisik, z)))
        V.append(sira)
    for a, b in zip(V, V[1:]):
        for j in range(n):
            bm.faces.new((a[j], a[(j+1) % n], b[(j+1) % n], b[j]))
    bm.faces.new(V[0][::-1])
    bm.faces.new(V[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return nesne(ad, bm, malz)

def canta(g, kumas, en, boy, derin, z=1.32, ek=''):
    s = g.sirt(z)
    y = s + derin/2 - 0.03
    kayis_m = mat((34, 34, 30), 0.85)
    toka_m = mat((12, 12, 13), 0.35, 0.3)
    fermuar = mat((150, 140, 100), 0.4, 0.8)
    dis = y + derin/2*1.1  # dış yüz
    tombul('gogus_canta' + ek, kumas, (0, y, z), en, boy, derin)
    # tepe kapağı
    tombul('gogus_kapak' + ek, kumas, (0, y + derin*0.08, z + boy*0.43), en*0.93, boy*0.24, derin*1.1, 0.85, 0.95)
    # ön cep ve fermuarı
    cz = z - boy*0.17
    tombul('gogus_cep' + ek, kumas, (0, dis + 0.01, cz), en*0.7, boy*0.44, 0.06, 0.9, 0.92, 0.012)
    boru('gogus_fermuar' + ek, [(-en*0.28, dis + 0.038, cz + boy*0.13), (0, dis + 0.046, cz + boy*0.15), (en*0.28, dis + 0.038, cz + boy*0.13)], 0.0042, fermuar)
    kutu('gogus_cekme' + ek, (en*0.29, dis + 0.042, cz + boy*0.11), (0.012, 0.008, 0.03), toka_m, 0.003)
    for x in (-1, 1):
        # yan cepler ve kapakları
        yx = x*(en/2 + 0.018)
        tombul('gogus_yan%d%s' % (x, ek), kumas, (yx, y, z - boy*0.2), 0.062, boy*0.42, derin*0.7, 0.9, 0.9, -0.02)
        tombul('gogus_yankapak%d%s' % (x, ek), kumas, (yx + x*0.003, y, z + boy*0.005), 0.07, 0.042, derin*0.74, 0.9, 0.95, -0.02)
        # sıkıştırma kayışları ve tokalar
        px = x*en*0.24
        yol = [(px, y + derin*0.1, z + boy*0.56), (px, dis + 0.012, z + boy*0.36), (px, dis + 0.028, z + boy*0.12), (px, dis + 0.05, cz), (px, dis + 0.02, z - boy*0.42), (px, y, z - boy*0.52)]
        boru('gogus_serit%d%s' % (x, ek), yol, 0.0075, kayis_m)
        kutu('gogus_toka%d%s' % (x, ek), (px, dis + 0.034, z + boy*0.15), (0.034, 0.014, 0.03), toka_m, 0.005)
        kutu('gogus_toka_%d%s' % (x, ek), (px, dis + 0.012, z + boy*0.355), (0.028, 0.012, 0.018), toka_m, 0.004)
        # omuz askısı: çantadan omzun üstünden göğse
        px = x*0.095
        kayis(g, 'gogus_aski%d%s' % (x, ek), [(px, s, z + boy*0.3), (px, g.sirt(1.45)*0.6, g.omuz(px, 0.05)), (px, 0.0, g.omuz(px, 0.0)), (px, g.onu(1.45, px), 1.45), (px*1.2, g.onu(1.34, px*1.2), 1.34), (px*1.35, g.onu(1.24, px*1.35), 1.24)], 0.042, kayis_m, 0.012)
    # göğüs tokası
    boru('gogus_gogusluk' + ek, [(-0.11, g.onu(1.34, -0.11) - 0.018, 1.34), (0, g.onu(1.34) - 0.024, 1.338), (0.11, g.onu(1.34, 0.11) - 0.018, 1.34)], 0.006, kayis_m)
    kutu('gogus_gtoka' + ek, (0, g.onu(1.34) - 0.028, 1.338), (0.034, 0.012, 0.022), toka_m, 0.004)
    # taşıma kulpu
    boru('gogus_kulp' + ek, [(-0.035, y, z + boy*0.53), (-0.022, y, z + boy*0.6), (0.022, y, z + boy*0.6), (0.035, y, z + boy*0.53)], 0.008, kayis_m)
    return y

def bere(g, renk):
    z0 = g.ust - 0.075
    k = mat(renk, 0.9)
    bm = bmesh.new()
    n = 48
    halkalar = [(0.0, 1.00, 0.004), (0.022, 1.07, 0.006), (0.052, 1.17, 0.012), (0.082, 0.98, 0.016), (0.102, 0.62, 0.016)]
    taban = [g.yaricap(g.kafa, z0 + 0.008, 2*math.pi*j/n, cy=g.cy, dz=0.02) for j in range(n)]
    V = []
    for dz, olc, pay in halkalar:
        sira = []
        for j in range(n):
            a = 2*math.pi*j/n
            r = taban[j]*olc + pay
            yana = math.sin(a)  # bere sağa yatık durur
            sira.append(bm.verts.new((math.sin(a)*r - 0.022*dz/0.1, g.cy - math.cos(a)*r, z0 + dz + yana*0.022*(dz/0.1 + 0.4) + 0.012*math.cos(a))))
        V.append(sira)
    for i in range(len(V) - 1):
        for j in range(n):
            bm.faces.new((V[i][j], V[i][(j+1) % n], V[i+1][(j+1) % n], V[i+1][j]))
    tepe = bm.verts.new((-0.028, g.cy, z0 + 0.114))
    for j in range(n):
        bm.faces.new((V[-1][j], V[-1][(j+1) % n], tepe))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    nesne('kafa_bere', bm, k)
    sargi('kafa_bant', g, g.kafa, aralik(z0 - 0.006, z0 + 0.014, 3), -math.pi, math.pi, mat(SIYAH, 0.5), 0.008, g.cy)
    a = 0.55
    r = g.yaricap(g.kafa, z0 + 0.03, a, cy=g.cy)*1.1 + 0.012
    p = Vector((math.sin(a)*r, g.cy - math.cos(a)*r, z0 + 0.04))
    yon = Vector((math.sin(a), -math.cos(a), 0))
    silindir('kafa_arma', p, p + yon*0.006, 0.017, mat((205, 165, 70), 0.35, 0.9))

def kulaklik(g, mikrofon=True):
    k, m = mat(SIYAH, 0.5), mat((48, 52, 44), 0.7)
    z = g.ust - 0.135
    r = [g.yaricap(g.kafa, z, a, cy=g.cy + 0.02) for a in (math.pi/2, -math.pi/2)]
    for x, rr in ((1, r[0]), (-1, r[1])):
        silindir('kafa_kap%d' % x, (x*(rr - 0.006), g.cy + 0.02, z), (x*(rr + 0.028), g.cy + 0.02, z), 0.036, m)
        silindir('kafa_dis%d' % x, (x*(rr + 0.028), g.cy + 0.02, z), (x*(rr + 0.037), g.cy + 0.02, z), 0.022, k)
    boru('kafa_band', [(r[0] + 0.015, g.cy + 0.02, z + 0.02), (r[0]*0.8, g.cy + 0.02, g.ust - 0.03), (0, g.cy + 0.02, g.ust + 0.012), (-r[1]*0.8, g.cy + 0.02, g.ust - 0.03), (-r[1] - 0.015, g.cy + 0.02, z + 0.02)], 0.008, k)
    if mikrofon:
        boru('kafa_mik', [(-r[1] - 0.02, g.cy, z - 0.02), (-r[1]*0.9, g.on + 0.04, z - 0.06), (-0.03, g.on - 0.012, z - 0.068)], 0.0035, k)
        kutu('kafa_mikuc', (-0.022, g.on - 0.014, z - 0.069), (0.026, 0.018, 0.016), k, 0.007)

def gece_gorus(g):
    k, m = mat((30, 32, 30), 0.45, 0.3), mat((60, 190, 120), 0.1, 0.6)
    z = g.ust - 0.062
    p = g.vur((0, -0.5, z), (0, 1, 0))
    on = (p.y if p else g.on) - 0.012
    kutu('kafa_yuva', (0, on + 0.022, z), (0.055, 0.022, 0.045), k, 0.006)
    boru('kafa_kol', [(0, on + 0.015, z), (0, on - 0.025, z + 0.035), (0, on - 0.03, z + 0.052)], 0.007, k)
    for x in (-1, 1):
        silindir('kafa_tup%d' % x, (x*0.032, on + 0.012, z + 0.058), (x*0.032, on - 0.068, z + 0.06), 0.022, k)
        silindir('kafa_mercek%d' % x, (x*0.032, on - 0.068, z + 0.06), (x*0.032, on - 0.072, z + 0.06), 0.015, m)
    kutu('kafa_pil', (0, g.arka + 0.018, g.ust - 0.075), (0.085, 0.035, 0.05), k, 0.012)

def maske(g, renk, desen=None):
    sargi('kafa_maske', g, g.kafa, aralik(g.burun - 0.085, g.burun, 12), -1.9, 1.9, mat(renk, 0.95, desen=desen), 0.008, g.cy + 0.01, kat=0.0015)

def atki(g, renk, desen):
    k = mat(renk, 0.95, desen=desen)
    sargi('gogus_atki', g, g.govde + g.kafa, aralik(1.495, 1.575, 9), -math.pi, math.pi, k, 0.013, 0.008, kalin=0.012, kat=0.009)
    z = 1.505
    boru('gogus_uc', [(0.035, g.onu(z, 0.03) - 0.02, z), (0.02, g.onu(1.43) - 0.028, 1.43), (-0.005, g.onu(1.37) - 0.022, 1.37)], 0.022, k)

def dizlik(g, renk):
    k, s = mat(renk, 0.55), mat(SIYAH, 0.7)
    for yan in 'LR':
        x, y, z = g.d['diz' + yan][0], 0, g.d['diz' + yan][1]
        yakin = [v for v in g.hepsi if abs(v.x - x) < 0.06 and abs(v.z - z) < 0.04]
        on = min(v.y for v in yakin)
        cy = (on + max(v.y for v in yakin))/2
        r = (max(v.y for v in yakin) - on)/2
        kutu('diz%s_kapak' % yan, (x, on - 0.01, z - 0.008), (0.096, 0.042, 0.135), k, 0.02)
        kutu('diz%s_sert' % yan, (x, on - 0.032, z), (0.064, 0.016, 0.078), s, 0.008)
        for dz in (0.045, -0.055):
            boru('diz%s_bag%d' % (yan, int(dz*100)), [(x + math.sin(a)*(r + 0.012), cy - math.cos(a)*(r + 0.008), z + dz) for a in aralik(0.55, 2*math.pi - 0.55, 9)], 0.009, s)

def telsiz_anteni(g, y, z):
    kutu('gogus_telsiz', (0.07, y + 0.02, z), (0.075, 0.06, 0.15), mat((52, 58, 40), 0.55), 0.012)
    boru('gogus_anten', [(0.085, y + 0.02, z + 0.07), (0.1, y + 0.035, z + 0.28), (0.135, y + 0.075, z + 0.46)], 0.0045, mat(SIYAH, 0.4))
    silindir('gogus_dugme', (0.05, y + 0.02, z + 0.075), (0.05, y + 0.02, z + 0.1), 0.009, mat(SIYAH, 0.4))

def rulo(ad, z, y, en, r, malz):
    silindir(ad, (-en/2, y, z), (en/2, y, z), r, malz, kenar=24)
    for x in (-en*0.3, en*0.3):
        boru(ad + '_bag%d' % int(x*100), [(x, y + math.sin(a)*(r + 0.004), z + math.cos(a)*(r + 0.004)) for a in aralik(0, 2*math.pi, 13)], 0.006, mat(SIYAH, 0.7))

# her kahraman ayrı bir görev adamı/kadını
def kaan(g):
    d = ((52, 62, 38), (112, 88, 60))
    k = mat((92, 100, 66), desen=d)
    y = canta(g, k, 0.3, 0.38, 0.15)
    telsiz_anteni(g, y + 0.07, 1.42)
    dizlik(g, (62, 68, 46))

def elif_(g):
    k = mat((170, 146, 104), desen=((124, 102, 70), (206, 190, 146)))
    y = canta(g, k, 0.26, 0.31, 0.12)
    for boy in ((0.078, 0.022), (0.022, 0.078)):
        kutu('gogus_hilal%d' % int(boy[0]*1000), (0, y + 0.06 + 0.052, 1.29), (boy[0], 0.012, boy[1]), mat((196, 20, 30), 0.7), 0.004)
    gece_gorus(g)
    dizlik(g, (140, 116, 82))

def baran(g):
    k = mat((74, 78, 82), desen=((34, 36, 40), (128, 130, 130)))
    y = canta(g, k, 0.36, 0.46, 0.19, 1.31)
    rulo('gogus_rulo', 1.585, y + 0.01, 0.42, 0.062, mat((60, 66, 52), 0.95))
    for x in (-1, 1):
        kol = g.d['kolL']
        kutu('gogus_omuzluk%d' % x, (x*(kol[0] - 0.015), 0.015, g.omuz(x*(kol[0] - 0.02)) - 0.005), (0.11, 0.15, 0.05), mat((40, 42, 46), 0.6), 0.022, Matrix.Rotation(x*0.42, 3, 'Y'))
    dizlik(g, (50, 52, 56))

def zeynep(g):
    k = mat((110, 102, 68), desen=((56, 48, 34), (78, 94, 58)))
    atki(g, (116, 106, 74), ((66, 56, 38), (86, 98, 62)))
    s = g.sirt(1.3)
    don = Matrix.Rotation(0.62, 3, 'Y')
    kutu('gogus_tufekcantasi', (0, s + 0.06, 1.32), (0.15, 0.085, 0.92), k, 0.04, don, 7)
    for t in (-0.27, 0.1, 0.36):
        o = Vector((0, s + 0.06, 1.32)) + don @ Vector((0, 0, t))
        kutu('gogus_kayis%d' % int(t*100), o, (0.162, 0.097, 0.026), mat(SIYAH, 0.7), 0.01, don, 2)
    kayis(g, 'gogus_aski', [(-0.14, g.onu(1.22, -0.14), 1.22), (-0.07, g.onu(1.3, -0.07), 1.3), (0.02, g.onu(1.38, 0.02), 1.38), (0.085, g.onu(1.46, 0.085), 1.46), (0.095, 0.0, g.omuz(0.095, 0.0)), (0.11, g.sirt(1.45), 1.46)], 0.04, mat(SIYAH, 0.8))
    dizlik(g, (74, 72, 50))

def arda(g):
    bere(g, (116, 24, 36))
    kulaklik(g)
    k = mat((44, 58, 78), desen=((22, 30, 44), (100, 114, 128)))
    y = canta(g, k, 0.24, 0.27, 0.095, 1.33)
    telsiz_anteni(g, y + 0.04, 1.36)

def cemal(g):
    maske(g, (26, 26, 28))
    k = mat((34, 34, 36), 0.8, desen=((16, 16, 18), (58, 56, 52)))
    y = canta(g, k, 0.29, 0.34, 0.13)
    m = mat((60, 62, 66), 0.4, 0.8)
    arka = y + 0.11
    boru('gogus_levye', [(-0.12, arka, 1.08), (0.1, arka, 1.6), (0.14, arka, 1.67), (0.19, arka, 1.65)], 0.013, m)
    silindir('gogus_fener', (-0.17, y + 0.02, 1.24), (-0.17, y + 0.02, 1.42), 0.026, mat(SIYAH, 0.35, 0.6))
    dizlik(g, (28, 28, 30))

def deniz(g):
    kulaklik(g)
    k = mat((48, 74, 46), 0.5, desen=((24, 40, 28), (84, 98, 62)))
    y = canta(g, k, 0.28, 0.4, 0.14)
    ip = mat((214, 150, 40), 0.8)
    for i in range(4):
        r = 0.098 - i*0.007
        boru('gogus_ip%d' % i, [(math.sin(a)*r, y + 0.125 + i*0.008, 1.28 + math.cos(a)*r*1.15) for a in aralik(0, 2*math.pi, 17)], 0.008, ip)
    dizlik(g, (40, 62, 40))

def yigit(g):
    k = mat((160, 166, 168), desen=((94, 100, 104), (220, 222, 218)))
    atki(g, (222, 222, 216), ((150, 150, 146), (190, 192, 188)))
    maske(g, (214, 214, 208), ((160, 162, 160), (232, 232, 228)))
    y = canta(g, k, 0.33, 0.43, 0.17, 1.31)
    rulo('gogus_uykutulumu', 1.06, y + 0.015, 0.34, 0.06, mat((86, 94, 100), 0.95))
    dizlik(g, (150, 156, 158))

def rakip(g):
    maske(g, (34, 22, 22))

KIM = {0: kaan, 6: elif_, 2: baran, 7: zeynep, 1: arda, 3: cemal, 4: deniz, 5: yigit}

def bitir(yol):
    # aynı kemiğin parçaları tek ağda birleşir: telefonda az çizim çağrısı
    grup = {}
    for o in list(bpy.context.scene.collection.objects):
        grup.setdefault(o.name.split('_')[0], []).append(o)
    for ad, l in grup.items():
        for o in bpy.context.selected_objects:
            o.select_set(False)
        for o in l:
            o.select_set(True)
        bpy.context.view_layer.objects.active = l[0]
        if len(l) > 1:
            bpy.ops.object.join()
        l[0].name = ad
    bpy.ops.export_scene.gltf(filepath=yol, export_format='GLB', export_yup=True, export_apply=True)

for no in range(8):
    for ad, yap in (('av%d' % no, KIM[no]), ('rakip%d' % no, rakip)):
        if ad.startswith('rakip') and no not in (1, 2, 4, 5):
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        mats.clear()
        yap(Govde(OLCU['av%d' % no]))
        bitir('%s/%s.glb' % (cikti, ad))
        print('TAMAM', ad)
