# Microsoft Rocketbox (MIT) sivillerinin giyimli gövdeleri: kombin kıyafetleri. Kullanım: python3 -I tools/sivil.py <Rocketbox deposu>
import sys,glob,shutil,os
from PIL import Image
rb=sys.argv[1]+'/Assets/Avatars/';out=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','godot','sivil')
ADLAR={'m01':'Adults/Male_Adult_01','m05':'Adults/Male_Adult_05','m06':'Adults/Male_Adult_06','m07':'Adults/Male_Adult_07','m09':'Adults/Male_Adult_09',
 'm10':'Adults/Male_Adult_10','m17':'Adults/Male_Adult_17','m08':'Adults/Male_Adult_08','mi':'Professions/Business_Male_01',
 'f17':'Adults/Female_Adult_17','f09':'Adults/Female_Adult_09','f05':'Adults/Female_Adult_05','f07':'Adults/Female_Adult_07','f08':'Adults/Female_Adult_08',
 'f01':'Adults/Female_Adult_01','f12':'Adults/Female_Adult_12','f02':'Adults/Female_Adult_02','fi':'Professions/Business_Female_01'}
for k,y in ADLAR.items():
    ad=y.split('/')[1];d=os.path.join(out,k);os.makedirs(d,exist_ok=True)
    shutil.copy(rb+y+'/Export/%s.fbx'%ad,os.path.join(d,'model.fbx'))
    for f in glob.glob(rb+y+'/Textures/*body_*.tga'):
        if 'color' in f:Image.open(f).convert('RGB').resize((1024,1024),Image.LANCZOS).save(os.path.join(d,'body.jpg'),quality=88)
        if 'normal' in f:Image.open(f).convert('RGB').resize((512,512),Image.LANCZOS).save(os.path.join(d,'body_n.jpg'),quality=88)
    if k[0]=='f':  # açık yakalı kadın giysileri: boyun/göğüs derisi baş dokusunda
        for f in glob.glob(rb+y+'/Textures/*head_color.tga'):
            Image.open(f).convert('RGB').resize((512,512),Image.LANCZOS).save(os.path.join(d,'head.jpg'),quality=88)
    print(k,sorted(os.listdir(d)))
