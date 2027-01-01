"""Build the V2 asset pack in CI. Only data is fetched, no third-party code."""
import io,json,re,urllib.request,urllib.parse,time
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
import numpy as np
root=Path(__file__).resolve().parents[1]
tex=root/'textures'
def get(url):
    assert urllib.parse.urlparse(url).hostname in ['www.innerscene.com','api.polyhaven.com','dl.polyhaven.org','raw.githubusercontent.com']
    for n in range(3):
        try:
            with urllib.request.urlopen(urllib.request.Request(url,headers={'User-Agent':'LifeMoney-Android/2.0 (github.com/yanis775/life-money-android)'}),timeout=55) as f:
                return f.read(55000000)
        except Exception:
            if n==2:raise
            time.sleep(2)
def surface(job):
    key,asset,res=job
    base=f'https://dl.polyhaven.org/file/ph-assets/Textures/jpg/{res}/{asset}/{asset}_'
    def read(channel):
        data=get(base+channel+'_'+res+'.jpg')
        return Image.open(io.BytesIO(data)).convert('RGB')
    color=read('diff')
    normal=read('nor_gl')
    rough=read('rough').convert('L')
    try: ao=read('ao').convert('L')
    except Exception:ao=Image.new('L',color.size,255)
    orm=Image.merge('RGB',(ao,rough,Image.new('L',color.size,0)))
    for suffix,img in [('albedo',color),('normal',normal),('orm',orm)]:
        img.save(tex/f'{key}_{suffix}.png',compress_level=2)
    print('SCAN_OK',key,asset,color.size,flush=True)
def panorama():
    data=get('https://dl.polyhaven.org/file/ph-assets/HDRIs/hdr/1k/palermo_park_1k.hdr')
    assert data.startswith(b'#?')
    header,body=data.split(b'\n\n',1)
    clean=b'\n'.join(line for line in header.splitlines() if not line.startswith((b'GAMMA=',b'PRIMARIES=')))
    (tex/'park.hdr').write_bytes(clean+b'\n\n'+body)
    print('HDR_OK',len(data))
def grass(model="grass_medium_01"):
    meta=json.loads(get('https://api.polyhaven.com/files/'+model))
    spec=meta['gltf']['1k']['gltf']
    doc=json.loads(get(spec['url']))
    folder=root/('meadow' if model=='grass_medium_01' else 'broadleaf')
    folder.mkdir(exist_ok=True)
    for item in doc.get('buffers',[])+doc.get('images',[]):
        name=item['uri']
        if name.startswith('data:'):continue
        assert name.endswith(('.bin','.png','.jpg','.jpeg')) and '..' not in name
        url=urllib.parse.urljoin(spec['url'],name)
        if name in spec.get('include',{}): url=spec['include'][name]['url']
        dest=folder/Path(name).name
        dest.write_bytes(get(url))
        item['uri']=dest.name
    (folder/'grass.gltf').write_text(json.dumps(doc))
    if model!='grass_medium_01':
        print('TREE_OK',model,len(doc['meshes']),[i['uri'] for i in doc['images']])
        return
    print('MEADOW_OK',len(doc['meshes']))
def motion():
    data=get('https://raw.githubusercontent.com/una-dinosauria/cmu-mocap/master/data/007/07_01.bvh').decode()
    hierarchy,frames=data.split('MOTION')
    names=[]
    for line in hierarchy.splitlines():
        toks=line.strip().split()
        if not toks:continue
        if toks[0] in ('ROOT','JOINT'):joint=toks[1].lower()
        if toks[0]=='CHANNELS':names.extend(joint+'.'+c.lower() for c in toks[2:])
    values=np.loadtxt(io.StringIO(frames.strip().split('\n',2)[2]))
    def curve(*options):
        for name in options:
            if name+'.xrotation' in names:
                return np.unwrap(np.deg2rad(values[:,names.index(name+'.xrotation')]))
        raise ValueError(names[:32])
    thigh=curve('leftupleg','lfemur','leftthigh')
    shin=curve('leftleg','ltibia','leftshin')
    assert np.isfinite(thigh).all() and np.isfinite(shin).all()
    # Find two mid-swing crossings to extract one seamless stride.
    mid=np.median(thigh)
    crossings=np.where((thigh[1:]>mid)&(thigh[:-1]<=mid))[0]
    pairs=[(a,b) for a,b in zip(crossings,crossings[1:]) if b-a>35]
    a,b=pairs[len(pairs)//2]
    def normalize(x):
        x=x[a:b]
        return (x-x.min())/max(.001,np.ptp(x))
    leg=normalize(thigh)*2-1
    knee=normalize(abs(shin))
    coords=np.stack([leg,knee],axis=1)
    out=np.array([np.interp(np.arange(64)*len(leg)/64,np.arange(len(leg)),v,period=len(leg)) for v in coords.T]).T
    (root/'scripts'/'stride.gd').write_text('extends RefCounted\nconst DATA = '+json.dumps(out.round(5).tolist())+'\n')
    print('MOCAP_OK',a,b)
def attempt(job):
    try:
        if callable(job):job()
        else:surface(job)
    except Exception as e:print('ASSET_MISSING',str(job),repr(e),flush=True)
def people():
    import struct
    directory=root/'people'
    directory.mkdir(exist_ok=True)
    for name,slug in [('player','locomotion-collection-jordan-3d-person-animated-911f1584'),('avery','relaxed-stance-3d-person-standing-139755ea'),('riley','riley-3d-person-woman-standing-8d40398f')]:
        try:
            data=get('https://www.innerscene.com/api/library/'+slug+'/download')
            assert data[:4]==b'glTF' and len(data)==struct.unpack_from('<I',data,8)[0],len(data)
            n=struct.unpack_from('<I',data,12)[0]
            doc=json.loads(data[20:20+n])
            assert all('uri' not in b for b in doc['buffers']+doc.get('images',[]))
            print('PERSON_OK',name,len(data),[a.get('name') for a in doc.get('animations',[])])
            (directory/(name+'.glb')).write_bytes(data)
        except Exception as e:print('PERSON_MISSING',name,repr(e))
def scan_with_fallback(key,choices):
    for surface_name in choices:
        try:
            surface((key,surface_name,'2k'))
            return
        except Exception as e:print('Surface retry',surface_name,repr(e))
    raise RuntimeError(key)
def tree():
    spec=json.loads(get('https://api.polyhaven.com/files/tree_small_02'))['gltf']['1k']['gltf']
    doc=json.loads(get(spec['url']))
    for channel in ['diff','nor_gl']:
        name=next(i['uri'] for i in doc['images'] if 'leaves_'+channel in i['uri'])
        url=spec.get('include',{}).get(name,{}).get('url',urllib.parse.urljoin(spec['url'],name))
        img=Image.open(io.BytesIO(get(url))).convert('RGB')
        img.save(tex/('leaves_'+channel+'.png'))
        print('ATLAS_OK',channel,img.size)
with ThreadPoolExecutor(5) as pool:
    list(pool.map(attempt,[people,tree,lambda:scan_with_fallback('soil',['dirt_floor','dirt_aerial_02']),lambda:scan_with_fallback('roof',['clay_roof_tiles','roof_tiles']),lambda:scan_with_fallback('plaster',['white_rough_plaster','painted_plaster_wall']),motion,panorama,grass,('grass','leafy_grass','2k'),('brick','red_brick','4k'),('bark','bark_brown_01','2k'),('concrete','concrete_wall_004','2k')]))
