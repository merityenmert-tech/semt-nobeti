# OpenStreetMap XML -> oyun haritası (metre cinsinden, küçük JSON). Veri: © OpenStreetMap katkıcıları (ODbL)
import json, math, sys, xml.etree.ElementTree as ET
S,W,N,E = 40.9868,29.0205,40.9932,29.0295
KX, KY = 111320*math.cos(math.radians((S+N)/2)), 110540
def xy(lat,lon): return [round((lon-(W+E)/2)*KX,1), round(-(lat-(S+N)/2)*KY,1)]   # x doğu, z güney
root = ET.parse(sys.argv[1]).getroot()
nodes = {n.get('id'):(float(n.get('lat')),float(n.get('lon'))) for n in root.findall('node')}
out = {'w':round((E-W)*KX), 'h':round((N-S)*KY), 'bina':[], 'yol':[], 'kiyi':[], 'park':[], 'nokta':[]}
for n in root.findall('node'):
    t={x.get('k'):x.get('v') for x in n.findall('tag')}
    if t.get('name') and (t.get('historic') or t.get('amenity')=='ferry_terminal' or t.get('tourism')):
        out['nokta'].append([t['name'], *xy(*nodes[n.get('id')])])
for w in root.findall('way'):
    t={x.get('k'):x.get('v') for x in w.findall('tag')}
    p=[xy(*nodes[r.get('ref')]) for r in w.findall('nd') if r.get('ref') in nodes]
    if len(p)<2: continue
    if 'building' in t and len(p)>3:
        lv=t.get('building:levels','')
        out['bina'].append({'p':p[:-1],'k':int(float(lv)) if lv.replace('.','',1).isdigit() else 0})
    elif 'highway' in t: out['yol'].append({'p':p,'t':t['highway'],'ad':t.get('name','')})
    elif t.get('natural')=='coastline': out['kiyi'].append(p)
    elif t.get('leisure')=='park': out['park'].append(p)
json.dump(out, open(sys.argv[2],'w'), ensure_ascii=False, separators=(',',':'))
print({k:len(v) for k,v in out.items() if isinstance(v,list)})
