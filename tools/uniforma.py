"""Her kahramana özgün üniforma: kendi kamuflajı, Türk bayrağı ve isim şeridi.
Kaynak dokular git'teki ilk hallerinden okunur, betik yeniden çalıştırılabilir."""
import io, subprocess, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

TABAN = '40f3c8d'
# av no: (isim, koyu, orta, açık, toprak, leke boyu)
KIT = {0: ('KAAN', (44,52,34), (86,96,58), (142,138,96), (100,76,50), 28),
       6: ('ELİF', (110,90,62), (166,142,100), (204,186,142), (132,104,72), 34),
       2: ('BARAN', (34,37,40), (78,82,86), (132,134,134), (60,62,66), 22),
       7: ('ZEYNEP', (52,46,32), (108,100,66), (160,150,108), (74,92,56), 30),
       1: ('ARDA', (26,34,48), (52,68,88), (108,124,138), (70,76,82), 26),
       3: ('CEMAL', (16,16,18), (34,34,36), (62,60,56), (44,40,34), 36),
       4: ('DENİZ', (24,40,28), (50,76,46), (100,114,70), (72,56,36), 24),
       5: ('YİĞİT', (90,96,100), (158,164,166), (214,216,212), (118,110,96), 38)}
BAYRAK = [[(138,153),(222,173),(210,218),(130,193)], [(140,153),(215,172),(207,217),(132,196)],
          [(166,97),(234,127),(216,170),(148,138)], [(140,153),(222,172),(210,218),(132,195)],
          [(140,118),(222,139),(212,182),(132,160)], [(140,156),(216,174),(206,219),(132,198)],
          [(138,155),(214,173),(204,218),(130,198)], [(140,156),(216,173),(206,218),(132,198)]]

def oku(yol):
    return Image.open(io.BytesIO(subprocess.check_output(['git', 'show', f'{TABAN}:{yol}']))).convert('RGB')

def leke(n, boy, tohum):
    r = np.random.default_rng(tohum)
    def kat(b):
        return np.asarray(Image.fromarray((r.random((n//b+2, n//b+2))*255).astype(np.uint8)).resize((n+2*b, n+2*b), Image.BICUBIC), np.float32)[:n, :n]/255
    return kat(boy)*0.7 + kat(max(boy//3, 2))*0.3

def boya(im, kit, tohum, maske_ek=None):
    a = np.asarray(im, np.float32)/255
    n = a.shape[0]
    isik = a @ np.array([0.3, 0.59, 0.11], np.float32)
    _, koyu, orta, acik, toprak, boy = kit
    s = max(1, n/1024)
    c = np.empty_like(a); c[:] = orta
    for k, (renk, esik) in enumerate([(acik, 0.57), (koyu, 0.58), (toprak, 0.63)]):
        c[leke(n, int(boy*s), tohum*10+k) > esik] = renk
    c /= 255
    # dikiş, cep ve kıvrımlar: dokudaki ince ayrıntı korunur, eski benekler yumuşatılır
    yumusak = np.asarray(Image.fromarray((isik*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(7)), np.float32)/255
    golge = np.clip(0.55 + yumusak*1.1 + (isik-yumusak)*1.3, 0.25, 1.5)
    yeni = np.clip(c*golge[..., None], 0, 1)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    ten = (r > g*1.12) & (g > b*1.02) & (r > 0.22)
    cok_koyu = isik < 0.07
    m = ~(ten | cok_koyu)
    if maske_ek is not None:
        m &= maske_ek(a)
    a = np.where(m[..., None], yeni, a)
    return Image.fromarray((a*255).astype(np.uint8))

def bayrak():
    b = Image.new('RGB', (360, 200), (227, 10, 23))
    d = ImageDraw.Draw(b)
    d.ellipse((60, 40, 180, 160), fill='white')
    d.ellipse((100, 52, 196, 148), fill=(227, 10, 23))
    import math
    p = [(215 + (30 if i % 2 == 0 else 12)*math.cos(math.pi + i*math.pi/5), 100 + (30 if i % 2 == 0 else 12)*math.sin(math.pi + i*math.pi/5)) for i in range(10)]
    d.polygon(p, fill='white')
    return b

def katsayilar(hedef, kaynak):
    A, B = [], []
    for (x, y), (u, v) in zip(hedef, kaynak):
        A.append([x, y, 1, 0, 0, 0, -u*x, -u*y]); A.append([0, 0, 0, x, y, 1, -v*x, -v*y]); B += [u, v]
    return np.linalg.solve(np.array(A, float), np.array(B, float))

def yapistir(im, parca, kose):
    w, h = parca.size
    k = katsayilar(kose, [(0, 0), (w, 0), (w, h), (0, h)])
    p = parca.convert('RGBA').transform(im.size, Image.PERSPECTIVE, k, Image.BICUBIC)
    im.paste(p, (0, 0), p)

for no, kit in KIT.items():
    ad = kit[0]
    d = f'godot/karakter/av{no}'
    g = boya(oku(f'{d}/body.jpg'), kit, no+1)
    # kırpık içindeki köşeler -> doku koordinatı (1024)
    kose = [(1024*(0.08 + x/400*0.22), 1024*(0.45 + y/364*0.20)) for x, y in BAYRAK[no]]
    yapistir(g, bayrak(), kose)
    # isim şeridi: rütbe cebinin altında, bayrakla aynı eğimde
    tl, tr, br, bl = [np.array(p) for p in kose]
    en, asagi = tr - tl, bl - tl
    bas = bl + asagi*1.75 - en*0.08
    serit = Image.new('RGB', (360, 96), (30, 30, 26))
    ImageDraw.Draw(serit).text((180, 48), ad, font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 66), fill=(214, 206, 168), anchor='mm')
    yapistir(g, serit, [tuple(bas), tuple(bas+en), tuple(bas+en+asagi*0.55), tuple(bas+asagi*0.55)])
    g.save(f'{d}/body.jpg', quality=92)
    for p in ['equipment', 'helmet']:
        try:
            boya(oku(f'{d}/{p}.jpg'), kit, no+1).save(f'{d}/{p}.jpg', quality=92)
        except subprocess.CalledProcessError:
            pass
    # baş dokusundaki gri yaka da aynı kumaştan
    h = oku(f'{d}/head.jpg')
    n = h.size[0]
    def yaka(a, n=n):
        gri = (a.max(-1) - a.min(-1) < 0.12) & (a.mean(-1) > 0.25)
        gri[:int(n*0.73)] = False
        gri[:, :int(n*0.1)] = False
        return gri
    if no in (1, 4, 5):
        boya(h, kit, no+1, yaka).save(f'{d}/head.jpg', quality=92)
    print('av', no, ad)
