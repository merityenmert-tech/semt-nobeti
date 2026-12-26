# 39 ilçenin merkezinden gerçek harita kesiti indirir: www/harita/<kod>.js  (© OpenStreetMap katkıcıları, ODbL)
import json, math, os, sys, time, urllib.request, urllib.error, xml.etree.ElementTree as ET
D="""adalar|Adalar|40.8743|29.1290
arnavutkoy|Arnavutköy|41.3452|28.6872
atasehir|Ataşehir|40.9835|29.1275
avcilar|Avcılar|40.9756|28.7212
bagcilar|Bağcılar|41.0390|28.8567
bahcelievler|Bahçelievler|41.0006|28.8617
bakirkoy|Bakırköy|40.9718|28.8740
basaksehir|Başakşehir|41.1075|28.8025
bayrampasa|Bayrampaşa|41.0457|28.9010
besiktas|Beşiktaş|41.0428|29.0050
beykoz|Beykoz|41.1340|29.0940
beylikduzu|Beylikdüzü|40.9630|28.6600
beyoglu|Beyoğlu|41.0232|28.9772
buyukcekmece|Büyükçekmece|41.0210|28.5800
catalca|Çatalca|41.1435|28.4610
cekmekoy|Çekmeköy|41.0340|29.1780
esenler|Esenler|41.0340|28.8910
esenyurt|Esenyurt|41.0340|28.6800
eyupsultan|Eyüpsultan|41.0478|28.9338
fatih|Fatih|41.0168|28.9740
gaziosmanpasa|Gaziosmanpaşa|41.0575|28.9120
gungoren|Güngören|41.0220|28.8770
kadikoy|Kadıköy|40.9900|29.0250
kagithane|Kağıthane|41.0810|28.9730
kartal|Kartal|40.8900|29.1870
kucukcekmece|Küçükçekmece|40.9800|28.7690
maltepe|Maltepe|40.9188|29.1300
pendik|Pendik|40.8775|29.2330
sancaktepe|Sancaktepe|41.0020|29.2310
sariyer|Sarıyer|41.1668|29.0560
silivri|Silivri|41.0735|28.2465
sultanbeyli|Sultanbeyli|40.9650|29.2670
sultangazi|Sultangazi|41.1060|28.8680
sile|Şile|41.1750|29.6120
sisli|Şişli|41.0600|28.9870
tuzla|Tuzla|40.8160|29.3000
umraniye|Ümraniye|41.0256|29.0963
uskudar|Üsküdar|41.0225|29.0076
zeytinburnu|Zeytinburnu|40.9838|28.9060"""
def convert(xml,S,W,N,E,ad):
    KX,KY=111320*math.cos(math.radians((S+N)/2)),110540
    xy=lambda lat,lon:[round((lon-(W+E)/2)*KX,1),round(-(lat-(S+N)/2)*KY,1)]
    root=ET.fromstring(xml)
    nodes={n.get('id'):(float(n.get('lat')),float(n.get('lon'))) for n in root.findall('node')}
    o={'ad':ad,'lat':(S+N)/2,'lon':(W+E)/2,'w':round((E-W)*KX),'h':round((N-S)*KY),'bina':[],'yol':[],'kiyi':[],'park':[],'nokta':[]}
    for n in root.findall('node'):
        t={x.get('k'):x.get('v') for x in n.findall('tag')}
        if t.get('name') and (t.get('historic') or t.get('amenity') in('ferry_terminal','place_of_worship','townhall') or t.get('tourism') or t.get('railway')=='station'):
            o['nokta'].append([t['name'],*xy(*nodes[n.get('id')])])
    half=(o['w']/2+60,o['h']/2+60)
    for w in root.findall('way'):
        t={x.get('k'):x.get('v') for x in w.findall('tag')}
        p=[xy(*nodes[r.get('ref')]) for r in w.findall('nd') if r.get('ref') in nodes]
        if len(p)<2: continue
        if t.get('natural')=='coastline': o['kiyi'].append(p); continue
        if not any(abs(x)<half[0] and abs(z)<half[1] for x,z in p): continue
        if 'building' in t and len(p)>3:
            lv=t.get('building:levels','')
            o['bina'].append({'p':p[:-1],'k':int(float(lv)) if lv.replace('.','',1).isdigit() else 0})
        elif 'highway' in t: o['yol'].append({'p':p,'t':t['highway'],'ad':t.get('name','')})
        elif t.get('leisure')=='park': o['park'].append(p)
    return o
os.makedirs('www/harita',exist_ok=True); bad=[]; index=[]
for line in D.split('\n'):
    kod,ad,lat,lon=line.split('|'); lat,lon=float(lat),float(lon); o=None
    # yalnız kıyıya kaydırılan ilçeler yeniden indirilir
    if os.path.exists('www/harita/%s.js'%kod) and kod not in 'maltepe bakirkoy zeytinburnu fatih beyoglu avcilar beylikduzu kucukcekmece arnavutkoy'.split(): index.append([kod,ad]); continue
    for k in (1,.75,.55,.4):
        dx,dy=.0045*k,.0032*k; S,W,N,E=lat-dy,lon-dx,lat+dy,lon+dx
        for attempt in range(3):
            try:
                req=urllib.request.Request('https://api.openstreetmap.org/api/0.6/map?bbox=%.5f,%.5f,%.5f,%.5f'%(W,S,E,N),headers={'User-Agent':'semt-nobeti-oyun/1.0 (github.com/merityenmert-tech/semt-nobeti)'})
                o=convert(urllib.request.urlopen(req,timeout=120).read(),S,W,N,E,ad); break
            except urllib.error.HTTPError as e:
                print(kod,e.code,flush=True)
                if e.code==400: break
                time.sleep(20)
            except Exception as e:
                print(kod,e,flush=True); time.sleep(10)
        if o: break
    if not o: bad.append(kod); continue
    open('www/harita/%s.js'%kod,'w').write('const HARITA='+json.dumps(o,ensure_ascii=False,separators=(',',':'))+';')
    index.append([kod,ad]); print(kod,'bina',len(o['bina']),'yol',len(o['yol']),flush=True); time.sleep(3)
open('www/harita/liste.js','w').write('const ILCELER='+json.dumps(index,ensure_ascii=False)+';')
if bad: sys.exit('indirilemedi: '+' '.join(bad))
