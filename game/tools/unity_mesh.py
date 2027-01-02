"""Pack the original mesh for Unity's editor. No external runtime dependencies in Unity."""
import json,struct,sys,shutil
import numpy as np
from pathlib import Path
src,dst=map(Path,sys.argv[1:])
buf=src.read_bytes()
size=struct.unpack_from('<I',buf,12)[0]
model=json.loads(buf[20:20+size])
def read(i,dtype,n):
    return np.frombuffer(buf,dtype,count=model['accessors'][i]['count']*n,offset=28+size+model['bufferViews'][i]['byteOffset']).reshape((-1,n))
vertices=np.column_stack([read(0,'<f4',3),read(2,'<f4',3),read(4,'<f4',2),read(5,'<f4',2)])
tri=read(3,'<u2',1).reshape(-1,3)
assert np.isfinite(vertices).all() and len(tri)>60000 and tri.max()<len(vertices)
assert np.ptp(vertices[tri,6],axis=1).max()==0 and np.all(vertices[:,8:].sum(axis=0)>100)
dst.mkdir(exist_ok=True,parents=True)
data=struct.pack('<ii',len(vertices),tri.size)+vertices.astype('<f4').tobytes()+tri.tobytes()
assert len(data)==8+len(vertices)*40+tri.size*2
(dst/'Rivage.bytes').write_bytes(data)
shutil.copyfile(src,dst.parent/'player.glb')
print('UNITY_DATA_OK',len(vertices),len(tri))
