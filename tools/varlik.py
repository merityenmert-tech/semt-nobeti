# Serbest lisanslı (CC0) gerçek dokular ve silah sesleri: www/doku.js, www/ses.js
import base64, io, json, os, re, struct, subprocess, sys, urllib.request, wave, zipfile
from PIL import Image
def al(url):
    return urllib.request.urlopen(urllib.request.Request(url,headers={'User-Agent':'semt-nobeti-oyun/1.0 (github.com/merityenmert-tech/semt-nobeti)'}),timeout=180).read()
DOKU=[('asfalt',['Asphalt012','Asphalt010','Asphalt025C']),('kaldirim',['PavingStones070','PavingStones036','PavingStones115A']),
      ('siva',['Plaster001','Plaster002','PaintedPlaster017']),('tugla',['Bricks059','Bricks076C','Bricks031']),
      ('kiremit',['RoofingTiles012A','RoofingTiles006','RoofingTiles003']),('beton',['Concrete034','Concrete030','Concrete016'])]
os.makedirs('www',exist_ok=True); d={}; kaynak=[]
for ad,adaylar in DOKU:
    for a in adaylar:
        try:
            z=zipfile.ZipFile(io.BytesIO(al('https://ambientcg.com/get?file=%s_1K-JPG.zip'%a)))
            n=next(n for n in z.namelist() if n.endswith('_Color.jpg'))
            im=Image.open(io.BytesIO(z.read(n))).convert('RGB').resize((512,512),Image.LANCZOS)
            b=io.BytesIO(); im.save(b,'JPEG',quality=84); d[ad]='data:image/jpeg;base64,'+base64.b64encode(b.getvalue()).decode()
            kaynak.append(ad+': ambientCG '+a); print(ad,a,len(b.getvalue()),flush=True); break
        except Exception as e: print(ad,a,e,flush=True)
if len(d)<len(DOKU): sys.exit('doku eksik')
open('www/doku.js','w').write('const DOKU='+json.dumps(d)+';')
# silah sesleri (CC0, OpenGameArt: gunshot-sounds, Tabasco)
page=al('https://opengameart.org/content/gunshot-sounds').decode('utf8','replace')
url=re.search(r'https://opengameart\.org/sites/default/files/[^"\']+\.zip',page).group(0); print(url)
z=zipfile.ZipFile(io.BytesIO(al(url))); names=[n for n in z.namelist() if n.lower().endswith(('.wav','.mp3','.ogg','.flac'))]; print(names)
def tek_atis(data,uzun):
    open('/tmp/in','wb').write(data)
    subprocess.run(['ffmpeg','-v','error','-y','-i','/tmp/in','-ac','1','-ar','32000','-sample_fmt','s16','/tmp/a.wav'],check=True)
    w=wave.open('/tmp/a.wav'); s=struct.unpack('<%dh'%w.getnframes(),w.readframes(w.getnframes()))
    tepe=max(map(abs,s)); i=next(i for i,v in enumerate(s) if abs(v)>tepe*.45); i=max(0,i-160)
    open('/tmp/r.pcm','wb').write(struct.pack('<%dh'%len(s[i:i+int(32000*uzun)]),*s[i:i+int(32000*uzun)]))
    subprocess.run(['ffmpeg','-v','error','-y','-f','s16le','-ar','32000','-ac','1','-i','/tmp/r.pcm','-af','afade=t=out:st=%.2f:d=%.2f,loudnorm=I=-14:TP=-1'%(uzun*.55,uzun*.45),'-ar','32000','-b:a','64k','/tmp/o.mp3'],check=True)
    return 'data:audio/mpeg;base64,'+base64.b64encode(open('/tmp/o.mp3','rb').read()).decode()
def bul(*k):
    for x in k:
        for n in names:
            if x in n.lower(): return n
    return names[0]
SES={'pistol':(bul('cz','pistol'),.6),'rifle':(bul('sks','mosin'),.55),'sniper':(bul('mosin','sks'),1.3),'shotgun':(bul('shotgun','shot'),1.0)}
open('www/ses.js','w').write('const SESLER='+json.dumps({k:tek_atis(z.read(n),u) for k,(n,u) in SES.items()})+';')
open('www/VARLIKLAR.md','w').write('Dokular (CC0): '+', '.join(kaynak)+'\nSilah sesleri (CC0): opengameart.org/content/gunshot-sounds (Tabasco): '+', '.join(v[0] for v in SES.values())+'\n')
