# Oyun seslerini sıfırdan üretir (süzülmüş gürültü ve dalga toplamı): python3 tools/sesler.py
import numpy as np, wave, os
H = 22050
r = np.random.default_rng(7)

def alcak(x, f):  # tek kutuplu alçak geçiren süzgeç
    a = np.exp(-2 * np.pi * f / H); y = np.empty_like(x); s = 0.0
    for i, v in enumerate(x):
        s = a * s + (1 - a) * v; y[i] = s
    return y

def gurultu(sn): return r.uniform(-1, 1, int(sn * H))
def t(sn): return np.arange(int(sn * H)) / H

def yaz(ad, x, tepe=0.9):
    x = x / (np.abs(x).max() + 1e-9) * tepe
    with wave.open(os.path.join(os.path.dirname(__file__), "..", "godot", "ses", ad + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(H)
        w.writeframes((x * 32767).astype("<i2").tobytes())

os.makedirs(os.path.join(os.path.dirname(__file__), "..", "godot", "ses"), exist_ok=True)

# adım: topuk vuruşu ve ardından taban sürtünmesi
for k in range(3):
    s = 0.22; z = t(s)
    topuk = alcak(gurultu(s), 700 + 150 * k) * np.exp(-z * 45)
    taban = (lambda g: g - alcak(g, 900))(alcak(gurultu(s), 3500)) * np.exp(-((z - 0.07) / 0.028) ** 2)
    yaz("adim%d" % k, topuk + taban * 0.35, 0.7)

# patlama: keskin darbe, uzun alçak uğultu, dökülen parçalar
s = 2.2; z = t(s)
x = alcak(gurultu(s), 2500) * np.exp(-z * 14) * 1.5 + alcak(alcak(gurultu(s), 220), 220) * np.exp(-z * 2.0) * 6
x += np.sin(2 * np.pi * (58 * z - 9 * z * z)) * np.exp(-z * 3.5)
x += gurultu(s) * (r.random(len(z)) > 0.995) * np.exp(-((z - 0.6) / 0.35) ** 2) * 0.8
yaz("patlama", np.tanh(x * 1.4))

# metal tıkırtısı: şarjör çıkar, tak, mekanizma
def tik(z, an, f, guc):
    d = np.clip(z - an, 0, None)
    return (z >= an) * guc * np.exp(-d * 90) * (np.sin(2 * np.pi * f * d) * 0.5 + np.sin(2 * np.pi * f * 2.73 * d) * 0.25 + r.uniform(-1, 1, len(z)) * 0.6)

z = t(1.1)
yaz("sarjor", tik(z, 0.05, 1100, 0.8) + tik(z, 0.52, 800, 1.0) + tik(z, 0.86, 1500, 0.7) + tik(z, 0.93, 1900, 0.9), 0.7)
z = t(0.3)
yaz("al", tik(z, 0.01, 700, 0.6) + tik(z, 0.12, 1300, 0.8), 0.55)

# motor: döngülü; devir oyun içinde perdeyle değişir (tam periyot sayısı)
s = 1.0; z = t(s); f = 42
x = sum(np.sin(2 * np.pi * f * n * z + n * n) / n ** 0.9 for n in range(1, 12))
x *= 1 + 0.35 * np.sin(2 * np.pi * f / 2 * z)
g = alcak(gurultu(s), 500) * (1 + np.sin(2 * np.pi * f * z)) * 2.5
x = np.tanh(x * 0.6 + g)
n = 400; k = np.linspace(0, 1, n); x[-n:] = x[-n:] * (1 - k) + x[:n][::-1] * k
yaz("motor", x, 0.6)
print("tamam")
