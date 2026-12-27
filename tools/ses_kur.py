# Gerçek kayıtlardan (CC0) oyun seslerini keser. Kullanım: python3 -I tools/ses_kur.py <kaynak klasörü>
# kaynak/ff: github.com/buddingmonkey/FreeFirearmsSFXLibrary (CC0)
# kaynak/ob: github.com/DevWolf11/Overbuilt assets/sfx (Freesound CC0, liste: assets/sfx/CREDITS.md)
# kaynak/kn: github.com/Boyquotes/kenney-impact-sounds-for-godot (Kenney, CC0)
import subprocess, sys, wave, os
import numpy as np

K = sys.argv[1]
CIK = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'godot', 'ses')
HZ = 44100

def oku(yol):
    ham = subprocess.run(['ffmpeg', '-v', 'error', '-i', os.path.join(K, yol), '-ac', '1', '-ar', str(HZ), '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(ham, np.float32).astype(float)

def yaz(ad, x, tepe=0.92):
    x = x / max(1e-9, np.abs(x).max()) * tepe
    with wave.open(os.path.join(CIK, ad + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(HZ)
        w.writeframes((x * 32767).astype('<i2').tobytes())

def atis(yol, sure, sira=0, kazanc=1.0):
    """kayıttaki sira. atışı başından itibaren keser, kuyruğu yumuşakça söner"""
    x = oku(yol)
    a = np.abs(x)
    bas = np.where(a > 0.25 * a.max())[0]
    baslar = [bas[0]]
    son = bas[0]
    for i in bas[1:]:
        if i - son > HZ // 4:
            baslar.append(i)
        son = i
    i = max(0, baslar[min(sira, len(baslar) - 1)] - HZ // 500)
    y = x[i:i + int(sure * HZ)].copy()
    n = len(y)
    y *= np.minimum(1.0, np.linspace(1.0, 0.0, n) * 1.8) ** 1.5
    # tok duyulsun: tepeler yumuşak kırpılır
    return np.tanh(y / np.abs(y).max() * kazanc)

yaz('rifle', atis('ff/Prepared SFX/AK-47/C_27P.wav', 0.75, 0, 1.7))
yaz('pistol', atis('ff/Prepared SFX/1911/A_42P.wav', 0.6, 0, 1.5), 0.85)
yaz('shotgun', atis('ff/Prepared SFX/Mossberg/N_30P.wav', 1.0, 0, 1.8))
yaz('sniper', atis('ff/Prepared SFX/Mosin Nagant/M_26P.wav', 1.6, 0, 1.8))
for i in range(5):
    y = oku('kn/addons/kenney impact sounds/footstep_concrete_00%d.ogg' % i)
    yaz('adim%d' % i, y, 0.6)
for ad, kaynak, tepe in (('motor_rolanti', 'car_lo', 0.7), ('motor_gaz', 'car_hi', 0.7), ('pervane', 'rotor', 0.85), ('ruzgar', 'wind', 0.7)):
    y = oku('ob/assets/sfx/%s.mp3' % kaynak)
    # mp3 baş/son boşluğu döngüde tık yapmasın: uçlar birbirine karıştırılır
    y = y[1200:-1200]
    n = int(0.12 * HZ)
    t = np.linspace(0, 1, n)
    y[:n] = y[:n] * np.sqrt(t) + y[-n:] * np.sqrt(1 - t)
    yaz(ad, y[:-n], tepe)
yaz('patlama', oku('ob/assets/sfx/expl1.mp3'), 0.95)
