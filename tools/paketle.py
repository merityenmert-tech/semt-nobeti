# Godot harita verisini küçültür (yerinde): çizilmeyen üçgenler atılır, sütunlara ayrılır,
# köşe konumları fark olarak yazılır. Zaten paketlenmiş dosyaya dokunmaz.
import glob, gzip, os
import numpy as np

kok = os.path.join(os.path.dirname(__file__), '..', 'godot', 'veri')
eski = yeni = 0
for yol in sorted(glob.glob(kok + '/**/*.bin', recursive=True)):
    if os.path.basename(yol) in ('solid.bin', 'su.bin') or os.path.basename(yol).startswith('arac'):
        continue
    veri = open(yol, 'rb').read()
    ham = gzip.decompress(veri)
    eski += len(veri)
    if ham[:4] == b'SN2\0':
        yeni += len(veri)
        continue
    if len(ham) % 39:   # kök klasörde kalmış, pakete girmeyen eski dosyalar
        yeni += len(veri)
        continue
    a = np.frombuffer(ham, np.uint8).reshape(-1, 3, 13)
    m = a[:, 0, 12]
    a = a[~((m == 22) | ((m >= 24) & (m <= 26)))].reshape(-1, 13)
    konum = np.frombuffer(a[:, :6].tobytes(), '<u2').reshape(-1, 3)
    fark = np.diff(konum, axis=0, prepend=np.uint16(0)).astype('<u2')
    bayt = np.frombuffer(fark.T.tobytes(), np.uint8).reshape(-1, 2).T.tobytes()
    cikti = gzip.compress(b'SN2\0' + bayt + a[:, 6:].T.tobytes(), 9, mtime=0)
    open(yol, 'wb').write(cikti)
    yeni += len(cikti)
print(f'{eski/1e6:.1f} MB -> {yeni/1e6:.1f} MB')

# zemin dokusu: aynı çözünürlük, WebP
import cv2
a = b = 0
for yol in glob.glob(kok + '/*/zemin.dat'):
    d = open(yol, 'rb').read()
    a += len(d)
    if d[:4] != b'RIFF':
        d = cv2.imencode('.webp', cv2.imdecode(np.frombuffer(d, np.uint8), 1), [cv2.IMWRITE_WEBP_QUALITY, 80])[1].tobytes()
        open(yol, 'wb').write(d)
    b += len(d)
print(f'zemin {a/1e6:.1f} MB -> {b/1e6:.1f} MB')
