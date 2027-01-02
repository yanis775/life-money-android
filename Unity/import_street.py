"""One-time conversion of CC0 Poly Haven meshes into Unity runtime data."""
import io,json,struct,time,urllib.request,urllib.parse,tempfile,traceback
from pathlib import Path
import numpy as np
from PIL import Image
import trimesh
root=Path("Assets/Resources/Surfaces/Street")
root.mkdir(parents=True,exist_ok=True)
cdn='https://dl.polyhaven.org/file/ph-assets/'
def get(url):
    assert url.startswith(cdn)
    for i in range(3):
        try:
            req=urllib.request.Request(url,headers={'User-Agent':'Rivage-Android/3.6 (github.com/yanis775/life-money-android)'})
            with urllib.request.urlopen(req,timeout=35) as f:
                data=f.read(75000000)
                assert len(data)<75000000
                return data
        except urllib.error.HTTPError as ex:
            if ex.code==404 or i==2:raise
            time.sleep(2)
        except Exception:
            if i==2:raise
            time.sleep(2)
def model(key):
    url=cdn+f'Models/gltf/1k/{key}/{key}_1k.gltf'
    print('MODEL',url,flush=True)
    data=json.loads(get(url))
    print('FILES',key,[i.get('uri') for i in data.get('images',[])],len(data['meshes']),flush=True)
    with tempfile.TemporaryDirectory() as tmp:
        tmp=Path(tmp)
        for i,item in enumerate(data['buffers']+data.get('images',[])):
            if 'uri' not in item:continue
            u=urllib.parse.urljoin(url,item['uri'])
            suffix=Path(u).suffix.lower()
            assert suffix in ('.jpg','.jpeg','.png','.bin')
            item['uri']=f'asset{i}{suffix}'
            (tmp/item['uri']).write_bytes(get(u))
        (tmp/'model.gltf').write_text(json.dumps(data))
        scene=trimesh.load_scene(tmp/'model.gltf',process=False)
        pieces=scene.dump()
        print('PARTS',key,[(len(m.vertices),m.visual.material.name) for m in pieces],flush=True)
        assert len(pieces)>0
        mesh=max(pieces,key=lambda m:len(m.faces))
        mat=mesh.visual.material
        assert mat.baseColorTexture is not None
        parts=[m for m in pieces if m.visual.material.name==mat.name]
        pos=np.concatenate([m.vertices for m in parts])
        normal=np.concatenate([m.vertex_normals for m in parts])
        uv=np.concatenate([m.visual.uv for m in parts])
        faces=np.concatenate([m.faces+sum(len(p.vertices) for p in parts[:i]) for i,m in enumerate(parts)])
        print('GEOMETRY',key,len(pos),len(faces),np.ptp(pos,axis=0),flush=True)
        assert 10<len(pos)<400000 and len(faces)<550000 and faces.min()>=0 and faces.max()<len(pos)
        pos-=np.array([np.mean([pos[:,0].min(),pos[:,0].max()]),pos[:,1].min(),np.mean([pos[:,2].min(),pos[:,2].max()])])
        pos[:,2]*=-1;normal[:,2]*=-1
        verts=np.column_stack([pos,normal,uv]).astype('<f4')
        assert verts.shape==(len(pos),8) and np.isfinite(verts).all()
        def save(img,s):img.convert('RGB').save(root/(key+'_'+s+'.png'))
        save(mat.baseColorTexture,'albedo')
        save(mat.normalTexture if mat.normalTexture else Image.new('RGB',(16,16),(128,128,255)),'normal')
        save(mat.metallicRoughnessTexture if mat.metallicRoughnessTexture else Image.new('RGB',(16,16),(255,180,0)),'orm')
        (root/(key+'.bytes')).write_bytes(struct.pack('<ii',len(pos),faces.size)+verts.tobytes()+faces[:,::-1].astype('<i4').tobytes())
        print('MODEL_OK',key,flush=True)
def surface(key):
    def read(s):
        return Image.open(io.BytesIO(get(cdn+f'Textures/jpg/2k/{key}/{key}_{s}_2k.jpg'))).convert("RGB")
    col=read('diff');normal=read('nor_gl');rough=read('rough').convert("L")
    for suffix,img in [('albedo',col),('normal',normal),('orm',Image.merge('RGB',(Image.new('L',rough.size,255),rough,Image.new('L',rough.size,0))))]:
        assert img.size==(2048,2048)
        img.save(root/(key+'_'+suffix+'.png'))
    print('SURFACE_OK',key,flush=True)
for k in ['fire_hydrant','painted_wooden_bench','metal_trash_can','boulder_01','denim_fabric','asphalt_02']:
    try:(surface if k in ['denim_fabric','asphalt_02'] else model)(k)
    except Exception:traceback.print_exc()
assert list(root.glob('*.bytes'))
