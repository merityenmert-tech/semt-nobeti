# Microsoft Rocketbox (MIT) askerlerini Godot için hazırlar. Kullanım: python3 tools/godot_karakter.py <Rocketbox deposu>
import sys,glob,shutil,os,numpy as np,cv2
from PIL import Image,ImageDraw
rb=sys.argv[1]+'/Assets/';out=os.path.join(os.path.dirname(__file__),'..','godot')
def bayrak(w,h):
    W,H=w*4,h*4;f=Image.new('RGB',(W,H),(227,10,23));d=ImageDraw.Draw(f);r=H*.3;cx,cy=W*.36,H/2
    d.ellipse([cx-r,cy-r,cx+r,cy+r],fill='white');r2=r*.8;d.ellipse([cx+r*.25-r2,cy-r2,cx+r*.25+r2,cy+r2],fill=(227,10,23))
    pts=[(cx+r*1.25+(r*.5 if i%2==0 else r*.2)*np.cos(np.pi+i*np.pi/5),cy+(r*.5 if i%2==0 else r*.2)*np.sin(np.pi+i*np.pi/5)) for i in range(10)];d.polygon(pts,fill='white')
    return f.resize((w,h),Image.LANCZOS)
def boya(im):
    a=np.array(im);s=a.shape[0]/384
    hsv=cv2.cvtColor(a,cv2.COLOR_RGB2HSV).astype(int);h,sat,v=hsv[...,0],hsv[...,1],hsv[...,2]
    blue=((h>100)&(h<140)&(sat>60)&(v>50)).astype(np.uint8);red=(((h<8)|(h>165))&(sat>80)&(v>60)).astype(np.uint8);k=np.ones((int(15*s)|1,)*2,np.uint8)
    m=cv2.dilate((red&cv2.dilate(blue,k))|(blue&cv2.dilate(red,k)),np.ones((5,5),np.uint8));n,_,st,_=cv2.connectedComponentsWithStats(m)
    full=a.astype(np.float32);soft=np.clip((95-sat.astype(np.float32))/40,0,1)*(v>55);soft=cv2.GaussianBlur(soft.astype(np.float32),(3,3),0)[...,None]
    c=np.clip((full.mean(2,keepdims=True)-135)*1.45+105,0,255);olive=c*np.array([.93,.96,.66],np.float32)
    p=Image.fromarray(np.clip(full*(1-soft)+olive*soft,0,255).astype(np.uint8))
    for x,y,w,hh,al in st[1:]:
        if 18*s<w<75*s and 12*s<hh<60*s and al>150*s*s:p.paste(bayrak(int(w),int(hh)),(int(x),int(y)))
    return p
ADLAR=['Military_Male_%02d'%i for i in range(1,7)]+['Military_Female_01','Military_Female_02']
for i,ad in enumerate(ADLAR):
    d=os.path.join(out,'karakter','av%d'%i);os.makedirs(d,exist_ok=True)
    shutil.copy(rb+'Avatars/Professions/%s/Export/%s.fbx'%(ad,ad),os.path.join(d,'model.fbx'))
    for f in glob.glob(rb+'Avatars/Professions/%s/Textures/*.tga'%ad):
        n=os.path.basename(f)[6:-4]  # body_color_acu, head_normal ...
        parca=n.split('_')[0]
        if parca not in('body','head','equipment','helmet'):continue
        im=Image.open(f).convert('RGB')
        if 'normal' in n:im.resize((512,512),Image.LANCZOS).save(os.path.join(d,parca+'_n.jpg'),quality=88)
        else:
            im=im.resize((1024,1024),Image.LANCZOS)
            if parca!='head':im=boya(im)
            im.save(os.path.join(d,parca+'.jpg'),quality=88)
for k,f in (('idle','static/m_idle_neutral_01'),('walk','xy/m_walk_neutral'),('run','xy/m_run_fast_01'),('crouch','static/m_crouch_idle')):
    shutil.copy(rb+'Animations/all_animations_max_motextr_'+f+'.max.fbx',os.path.join(out,'anim',k+'.fbx'))
shutil.copy(sys.argv[1]+'/LICENSE.md',os.path.join(out,'karakter','LICENSE-Rocketbox.md')) if os.path.exists(sys.argv[1]+'/LICENSE.md') else shutil.copy(os.path.join(out,'..','www','asker','LICENSE-Rocketbox.md'),os.path.join(out,'karakter'))
