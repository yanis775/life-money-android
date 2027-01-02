"""Read back every binary mesh and transform and generate an independent glTF preview."""
import json,struct,sys,shutil
from pathlib import Path
import numpy as np
from PIL import Image
base=Path(sys.argv[1])
folder=base/'RivageData'
tex=Path(__file__).resolve().parents[1]/'textures'
dest=base/'Surfaces'
dest.mkdir(exist_ok=True)
shutil.copyfile(tex/'park.hdr',dest/'Rivage.hdr')
for key in 'grass asphalt paving brick plaster roof concrete bark wood fabric alloy lacquer'.split():
    for channel in ('albedo','normal','orm'):
        name=key+'_'+channel+'.png'
        with Image.open(tex/name) as image:
            image.thumbnail((1024,1024),Image.Resampling.LANCZOS)
            image.save(dest/name)
sets=json.loads((folder/'Index.json').read_text())['sets']
assert len(sets)==len({s['id'] for s in sets})==106
assert sum(s['id'].startswith('Auto') for s in sets)==12
assert sum(s['id'].startswith('Logement') for s in sets)==93
def read_world(entry):
    f=(folder/(entry['id']+'.bytes')).open('rb')
    def length():return struct.unpack('<I',f.read(4))[0]
    def floats(n):
        a=np.frombuffer(f.read(n*4),'<f4')
        assert len(a)==n and np.isfinite(a).all()
        return a
    assert length()==2903
    cache={}
    count=0
    while True:
        id=length()
        if id==0xffffffff:break
        n=length()
        if n:
            assert id==len(cache)
            coords=floats(3*n).reshape(n,3)
            normals=floats(3*n).reshape(n,3)
            size=length()
            idx=np.frombuffer(f.read(4*size),'<u4')
            assert size%3==0 and idx.max()<n
            cache[id]=coords,normals,idx
        mat=f.read(length()).decode()
        values=floats(5)
        k=length()
        poses=floats(12*k).reshape(k,4,3)
        count+=k
        yield cache[id],mat,values,poses
    assert count==entry['count'] and count>25 and not f.read(1)
    f.close()

def glb(entry,path):
    binary=bytearray()
    doc=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[])],nodes=[],materials=[],meshes=[],accessors=[],bufferViews=[])
    def accessor(v,kind):
        data=v.tobytes()
        slot=len(doc['accessors'])
        doc['bufferViews'].append(dict(buffer=0,byteOffset=len(binary),byteLength=len(data)))
        binary.extend(data)
        a=dict(bufferView=slot,componentType=5125 if kind=='SCALAR' else 5126,count=len(v),type=kind)
        if kind!='SCALAR':
            a.update(min=v.min(axis=0).tolist(),max=v.max(axis=0).tolist())
        doc['accessors'].append(a)
        return slot
    meshes={}; mats={}; geometry={}
    for (v,n,idx),mat,values,poses in read_world(entry):
        key=(mat,values.tobytes())
        if key not in mats:
            mats[key]=len(mats)
            props=dict(baseColorFactor=[*(np.clip(values[:3],0,1)**2.2).tolist(),1],roughnessFactor=float(values[3]),metallicFactor=float(values[4]))
            doc['materials'].append(dict(name=mat,pbrMetallicRoughness=props,doubleSided=True))
        gid=(v.tobytes(),idx.tobytes(),n.tobytes())
        if gid not in geometry:
            geometry[gid]=(accessor(v,'VEC3'),accessor(n,'VEC3'),accessor(idx.reshape(-1,3)[:,::-1].flatten(),'SCALAR'))
        pos,nor,faces=geometry[gid]
        k=(pos,mats[key])
        if k not in meshes:
            meshes[k]=len(meshes)
            doc['meshes'].append(dict(primitives=[dict(attributes={'POSITION':pos,'NORMAL':nor},indices=faces,material=mats[key])]))
        for pose in poses:
            a=np.eye(4);a[:,:3]=pose
            doc['scenes'][0]['nodes'].append(len(doc['nodes']))
            doc['nodes'].append(dict(mesh=meshes[k],matrix=a.flatten().tolist()))
    doc['buffers']=[dict(byteLength=len(binary))]
    raw=json.dumps(doc,separators=(',',':')).encode()
    raw+=b' '*(-len(raw)%4)
    path.write_bytes(struct.pack('<4sIIII',b'glTF',2,28+len(raw)+len(binary),len(raw),0x4e4f534a)+raw+struct.pack('<I4s',len(binary),b'BIN\0')+binary)
preview=base.parent.parent/'Modeles'
preview.mkdir(exist_ok=True)
for entry in sets:
    glb(entry,preview/(entry['id']+'.glb'))
shutil.copyfile(folder/'Index.json',preview/'Index.json')
print('RIVAGE_OK',len(sets),'sets',sets[0]['count'],'city pieces, 12 cars, 93 interiors')
