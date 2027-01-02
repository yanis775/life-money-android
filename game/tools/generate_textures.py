"""Original seamlessly tiled material maps. No downloaded photos or proprietary assets.
Reproducible at build time with Python 3.12, NumPy and Pillow.
"""
from pathlib import Path
import numpy as np
from PIL import Image

OUT=Path(__file__).resolve().parents[1]/"textures"
OUT.mkdir(exist_ok=True)
def noise(n, k, seed):
    r=np.random.default_rng(seed)
    grid=r.random((k,k), dtype=np.float32)
    u=np.arange(n,dtype=np.float32)*k/n
    i=u.astype(np.int32); f=u-i; f=f*f*(3-2*f)
    ix=i[None,:]; iy=i[:,None]; fx=f[None,:]; fy=f[:,None]
    return (grid[iy,ix]*(1-fx)+grid[iy,(ix+1)%k]*fx)*(1-fy)+(grid[(iy+1)%k,ix]*(1-fx)+grid[(iy+1)%k,(ix+1)%k]*fx)*fy
def fbm(n, seed):
    return sum(noise(n,k,seed+i)*w for i,(k,w) in enumerate([(4,.20),(12,.25),(36,.25),(96,.18),(256,.12)]))
def rgb(base, detail):
    return np.clip(np.array(base,dtype=np.float32)[None,None,:]+detail[:,:,None],0,1)
def save_material(name,albedo,h,rough,ao,metal=0.0,normal=1.6):
    n=h.shape[0]
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*normal
    dy=(np.roll(h,-1,0)-np.roll(h,1,0))*normal
    v=np.stack([-dx,-dy,np.ones_like(h)],axis=-1)
    v/=np.linalg.norm(v,axis=-1,keepdims=True)
    pack=np.stack([np.broadcast_to(ao,h.shape),np.broadcast_to(rough,h.shape),np.broadcast_to(metal,h.shape)],axis=-1)
    for suffix,data in [("albedo",albedo),("normal",v*.5+.5),("orm",pack)]:
        Image.fromarray((np.clip(data,0,1)*255+.5).astype("uint8"),"RGB").save(OUT/f"{name}_{suffix}.png",optimize=True)
    print(f"Generated {name}: {n} x {n}")
def build(name,n,seed):
    yy,xx=np.mgrid[0:n,0:n].astype(np.float32)/n
    coarse=fbm(n,seed); grain=noise(n,256,seed+20); fine=noise(n,128,seed+11)
    if name=="asphalt":
        grain=.52*grain+.48*noise(n,1024,seed+60)
        pebbles=np.maximum(0,(grain-.68)*3.1)
        crack_noise=noise(n,17,seed+30)
        cracks=np.exp(-np.abs(crack_noise-.51)*155)*(noise(n,8,seed+35)>.58)
        h=.36*grain+.22*fine+.42*pebbles-.30*cracks
        a=rgb([.26,.27,.28],(coarse-.5)*.19+(grain-.5)*.19+pebbles*.16-cracks*.12)
        rough=np.clip(.76+(grain-.5)*.25,0,1); ao=1-cracks*.32
    elif name=="brick":
        row=np.floor(yy*8)
        sy=(yy*8)%1; sx=(xx*4+(row%2)*.5)%1
        edge=np.minimum(np.minimum(sx,1-sx),np.minimum(sy,1-sy)*.8)
        edge+=(noise(n,80,seed+40)-.5)*.021+(grain-.5)*.035
        mortar=np.clip((.055-edge)/.023,0,1)
        rng=np.random.default_rng(seed+7); tint=rng.random((8,4))
        variation=tint[row.astype(int)%8,np.floor(xx*4+(row%2)*.5).astype(int)%4]
        h=(1-mortar)*(.46+.12*grain+.11*coarse)
        a=rgb([.58,.33,.23],(variation-.5)*.18+(coarse-.5)*.13+(grain-.5)*.10)
        a=a*(1-mortar[:,:,None])+rgb([.62,.59,.53],(grain-.5)*.10)*mortar[:,:,None]
        rough=.85+.10*grain; ao=1-.46*mortar
    elif name=="plaster":
        pinholes=np.maximum(0,.27-grain)*1.6
        h=.18*grain+.35*fine-.22*pinholes
        a=rgb([.76,.75,.70],(coarse-.5)*.20+(grain-.5)*.085-pinholes*.12)
        rough=.83+.10*grain;ao=1-pinholes*.3
    elif name=="concrete":
        flecks=np.maximum(0,grain-.75)*1.2; pores=np.maximum(0,.18-grain)
        h=.24*fine+.3*grain-.5*pores
        a=rgb([.53,.54,.52],(coarse-.5)*.19+flecks*.22-pores*.33+(grain-.5)*.08)
        rough=.84+grain*.08;ao=1-pores*.7
    elif name=="paving":
        row=np.floor(yy*4); sy=(yy*4)%1;sx=(xx*4+(row%2)*.5)%1
        edge=np.minimum(np.minimum(sx,1-sx),np.minimum(sy,1-sy))
        grout=np.clip((.038-edge)/.016,0,1)
        variation=noise(n,4,seed+19)
        h=(1-grout)*(.44+.15*fine+.11*grain)
        a=rgb([.60,.60,.57],(variation-.5)*.17+(grain-.5)*.12)
        a=a*(1-grout[:,:,None])+rgb([.31,.32,.30],(grain-.5)*.09)*grout[:,:,None]
        rough=.84+.1*grain;ao=1-grout*.55
    elif name=="roof":
        rows=np.floor(yy*8); sy=(yy*8)%1; sx=(xx*8+(rows%2)*.5)%1
        seam=np.clip((.025-np.minimum(sx,1-sx))/.018,0,1)
        overlap=np.clip((.07-sy)/.04,0,1)
        profile=(np.sin(sx*np.pi)**.75)*.26
        h=(.3+profile+.15*grain)*(1-.8*overlap)*(1-.5*seam)
        a=rgb([.36,.29,.26],(coarse-.5)*.20+profile*.22-(seam+overlap)*.075+(grain-.5)*.07)
        rough=.77+.12*grain;ao=1-.24*seam-.20*overlap
    elif name=="wood":
        warp=noise(n,8,seed+2)*.015
        lanes=np.sin((xx+warp)*np.pi*2*28+noise(n,20,seed+9)*2*np.pi)
        fine_lines=np.sin((xx+warp)*np.pi*2*89)
        seams=np.exp(-np.minimum((xx*5)%1,1-(xx*5)%1)*100)
        h=.24+.12*lanes+.045*fine_lines+.045*grain-.25*seams
        a=rgb([.50,.34,.21],lanes*.055+fine_lines*.025+(coarse-.5)*.16-seams*.15)
        rough=.64+.18*fine;ao=1-seams*.5
    elif name=="grass":
        blades=np.sin((xx*160+yy*53+fine*4)*np.pi*2)*.10
        h=.35*grain+.30*fine+blades
        a=rgb([.30,.40,.19],(coarse-.5)*.22+blades*.48+(grain-.5)*.13)
        rough=.90+.08*grain;ao=.86+.14*fine
    elif name=="bark":
        ridges=np.sin((xx*25+noise(n,8,seed+4)*3)*np.pi*2)
        h=.20*grain+.34*ridges+.14*fine
        a=rgb([.35,.27,.19],ridges*.09+(coarse-.5)*.17+(grain-.5)*.08)
        rough=.88+.09*grain;ao=.85+.15*np.clip(ridges,0,1)
    else: # woven clothing
        weave=np.sin(xx*n*np.pi/2)*np.sin(yy*n*np.pi/2)
        folds=np.sin(yy*34+3*coarse+1.6*np.sin(xx*12))*.18+.5
        height=np.clip(folds+.29*(fine-.5)+.07*weave,0,1)
        Image.fromarray((height*255).astype('uint8')).save(OUT/'fabric_height.png')
        h=.10*weave+.17*grain+.6*folds
        a=rgb([.72,.72,.72],weave*.055+(coarse-.5)*.10)
        rough=.88+.07*grain;ao=.92+.05*grain
    save_material(name,a,h,rough,ao,normal=2.0 if name in ("brick","roof","bark") else 1.45)
for i,name in enumerate(["asphalt","brick","plaster","concrete","paving","roof","wood","grass","bark","fabric"]):
    build(name,2048 if name in ("asphalt","brick") else 1024 if name in ("grass","paving","roof","plaster") else 512,9001+313*i)

# Fine metallic flakes and directional abrasion on brushed aluminium.
n=512
grain=noise(n,256,331)
flakes=np.maximum(grain-.7,0)
save_material("lacquer",rgb([.91,.91,.91],flakes*.28+(grain-.5)*.045),grain*.011,.17+grain*.08,1,.62)
streaks=np.roll(grain,1,1)
for k in range(1,6):
    streaks=(streaks+np.roll(streaks,2**k,1))*.5
save_material("alloy",rgb([.44,.46,.48],(streaks-.5)*.56),streaks*.18,.23+grain*.12,.97,.84)

# Low frequency drainage, wear and grit masks, sampled independently of aggregate.
n=1024
drainage=noise(n,9,355)*.52+noise(n,24,342)*.31+noise(n,72,329)*.17
wear=noise(n,7,371)*.55+noise(n,38,383)*.45
grit=noise(n,201,391)
Image.fromarray((np.stack((drainage,wear,grit),axis=-1)*255).astype("uint8"),"RGB").save(OUT/"road_weather.png")
# Procedural microrelief for individual leaves at medium range.
n=512
y,x=np.mgrid[-1:1:512j,-1:1:512j]
veins=np.exp(-np.abs(y)*92)+.62*np.maximum(0,np.cos((x-.59*np.abs(y)+.07*y*y)*34))**18
cells=noise(n,110,315)
leaf=np.stack([np.clip(.42+.33*veins+.2*(cells-.5)+.22*np.abs(y),0,1),np.clip(.54+.24*veins+.16*(cells-.5),0,1),cells],-1)
Image.fromarray((leaf*255).astype('uint8'),'RGB').save(OUT/'veins.png')
