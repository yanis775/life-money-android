"""Build clothed, Y-up, metre-scale character meshes with shared vertex-colour fabric."""
import json,struct,math
from pathlib import Path
import numpy as np
from math import sin,cos,pi
def generate(path,variant):
    vertices=[]; colours=[]; faces=[]; tags=[]; materials=[]; region=0
    rng=np.random.default_rng(515+variant)
    skin=['b37653','86543e','d29a78'][variant]
    cloth=['285564','a46339','64745b'][variant]
    pants=['303d4a','324960','393342'][variant]
    hair=['261d1b','1d1716','4a2d21'][variant]
    dark='22252b'; ivory='dfdfd4'; boot='443830'
    def loft(rows,col,n=20,fabric=False):
        if variant==0:
            # Add curved cross sections between the original tailoring landmarks.
            n*=2
            old=np.asarray(rows)
            rows=[]
            for j in range(len(old)-1):
                a,b=old[j:j+2]
                mid=(a+b)*.5+(a-old[max(0,j-1)]+b-old[min(len(old)-1,j+2)])*.0625
                mid[0]=(a[0]+b[0])*.5
                mid[1:3]=np.maximum(.00001,mid[1:3])
                rows.extend([a,mid])
            rows.append(old[-1])
        start=len(vertices)
        c=(np.array(list(bytes.fromhex(col)))/255.)**2.2
        for j,(y,w,d,x,z) in enumerate(rows):
            for i in range(n):
                a=2*pi*i/n
                k=1+(.022*sin(5*a+j*.9)+.011*cos(9*a-j) if fabric else 0)
                materials.append((float(col==skin),float(col in [cloth,pants])))
                tags.append((region*.25,0.))
                vertices.append([x+w*cos(a)*k,y,z+d*sin(a)*k])
                colours.append(np.clip(c*(.96+.04*cos(a*3)+rng.uniform(-.046,.046)),0,1))
                if j:
                    p=start+(j-1)*n+i;q=start+(j-1)*n+(i+1)%n
                    faces.extend([[p,p+n,q],[q,p+n,q+n]])
        top=start+(len(rows)-1)*n
        for i in range(1,n-1):faces.extend([[start,start+i,start+i+1],[top,top+i+1,top+i]])
    def oval(x,y,z,w,h,d,c,n=12):
        loft([(y+h*sin(a),w*cos(a),d*cos(a),x,z) for a in np.linspace(-1.54,1.54,9)],c,n)
    def bands(rows,c,n=24,f=False):loft([(y,w,d,0,z) for y,w,d,z in rows],c,n,f)
    # Torso, waistband, shirt, jacket seam, collar and neck
    bands([(.81,.125,.095,0),(.89,.18,.12,-.009),(.997,.159,.108,0)],pants)
    bands([(.948,.172,.12,0),(.99,.171,.118,0)],dark)
    bands([(.975,.182,.13,0),(1.019,.191,.132,0),(1.045,.178,.128,0),(1.11,.164,.115,0),(1.22,.187,.134,.004),(1.31,.203,.142,.004),(1.377,.212,.123,0),(1.417,.209,.101,0),(1.45,.132,.093,0),(1.463,.086,.073,0)],cloth,32,True)
    bands([(1.41,.074,.072,0),(1.5,.061,.061,.007),(1.59,.067,.067,0)],skin)
    bands([(1.423,.109,.094,.002),(1.471,.102,.089,0),(1.49,.083,.073,0)],cloth,28,True)
    for y,z in [(1.012,.133),(1.088,.12),(1.166,.132),(1.244,.143),(1.322,.147),(1.4,.116)]:
        oval(0,y,z,.007,.007,.004,'baab86',8)
    # Face, chin, cheeks, eyelids, nose, ears and hairline
    bands([(1.526,.031,.034,.054),(1.547,.062,.066,.028),(1.586,.084,.093,.007),(1.622,.095,.105,.004),(1.654,.093,.106,0),(1.68,.095,.113,.002),(1.718,.096,.112,-.004),(1.752,.081,.099,-.005),(1.776,.05,.058,-.004),(1.789,.009,.01,0)],skin,36)
    bands([(1.597,.015,.013,.105),(1.611,.018,.024,.11),(1.629,.012,.018,.108),(1.671,.008,.009,.102)],skin,16)
    oval(0,1.575,.101,.027,.005,.006,'854e43')
    oval(0,1.569,.1,.022,.005,.005,'af6856')
    oval(0,1.681,-.048,.101,.116,.087,hair,24)
    oval(0,1.741,-.005,.101,.063,.119,hair,28)
    if variant==2:oval(0,1.594,-.086,.103,.188,.064,hair,20)
    for k in range(26):
        a=k*2.39996
        oval(.078*cos(a),1.747+.025*sin(k*.87),-.005+.087*sin(a),.024,.033,.036,hair,8)
    for side in [-1,1]:
        x=.037*side
        oval(x,1.65,.098,.018,.007,.007,'d7c8b3')
        oval(x,1.651,.105,.006,.006,.003,'39291e')
        oval(x,1.665,.101,.024,.004,.004,hair)
        oval(.094*side,1.624,0,.015,.031,.02,skin)
        oval(.092*side,1.691,.004,.009,.044,.048,hair)
        region=1 if side<0 else 2
        def limb(rows,c,n=18,f=False):loft([(y,w,d,side*x,z) for y,x,z,w,d in rows],c,n,f)
        limb([(.104,.101,0,.067,.072),(.149,.1,0,.076,.077),(.19,.097,0,.067,.07),(.316,.097,-.015,.077,.089),(.423,.096,-.003,.068,.078),(.491,.094,.015,.078,.081),(.527,.094,.011,.076,.087),(.655,.092,0,.09,.102),(.79,.089,-.002,.097,.116),(.911,.083,0,.094,.108)],pants,22,True)
        limb([(.01,.102,.05,.069,.147),(.037,.102,.05,.073,.15)],ivory)
        limb([(.036,.102,.05,.072,.149),(.074,.102,.045,.07,.142),(.111,.102,.009,.069,.097),(.151,.102,0,.062,.071)],boot)
        for k in range(3):oval(side*.102,.108-k*.007,.077+k*.017,.046,.004,.006,ivory,8)
        region+=2
        limb([(.865,.269,.048,.045,.046),(.916,.27,.034,.047,.053),(1.01,.26,.008,.059,.067),(1.103,.253,-.019,.058,.068),(1.165,.246,-.011,.062,.073),(1.302,.226,0,.073,.086),(1.379,.204,0,.075,.078),(1.426,.189,0,.047,.059),(1.433,.175,0,.018,.037)],cloth,18,True)
        limb([(.858,.269,.05,.046,.048),(.894,.27,.04,.05,.052)],dark)
        oval(.27*side,.815,.056,.036,.078,.044,skin)
        oval(.245*side,.818,.093,.014,.042,.016,skin)
        for k in range(4):oval(.27*side,.756+.004*abs(k-2),.028+.018*k,.016,.036,.01,skin,8)
        region=0
    if variant==0:
        # Raised pocket flaps, welt seams, boot soles and metal studs.
        for side in (-1,1):
            loft([(1.206,.052,.007,side*.098,.116),(1.274,.053,.008,side*.098,.122)],cloth,12)
            loft([(1.256,.055,.006,side*.098,.13),(1.279,.055,.005,side*.098,.13)],dark,10)
            oval(side*.098,1.261,.137,.005,.005,.003,'cdaf68',8)
            region=1 if side<0 else 2
            loft([(.022,.074,.15,side*.102,.05),(.03,.074,.15,side*.102,.05)],dark,18)
            for k in range(4):
                oval(side*.102,.095-.005*k,.091+.015*k,.05,.003,.004,ivory,8)
            region=0
        for y in [1.035,1.09,1.15,1.21,1.27,1.33]:
            oval(0,y,-.132,.003,.015,.003,dark,8)
    assert len(vertices)<65535
    v=np.asarray(vertices,dtype='<f4'); f=np.asarray(faces,dtype='<u2')
    normals=np.zeros_like(v)
    cross=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])
    for i in range(3):np.add.at(normals,f[:,i],cross)
    normals/=np.maximum(1e-10,np.linalg.norm(normals,axis=1,keepdims=True))
    mesh=[]; views=[]; buf=b''
    for arr in [v,normals,np.asarray(colours,dtype='<f4'),f.ravel(),np.asarray(tags,dtype='<f4'),np.asarray(materials,dtype='<f4')]:
        idx=len(views)
        views.append(dict(buffer=0,byteOffset=len(buf),byteLength=arr.nbytes))
        mesh.append(dict(bufferView=idx,componentType=5123 if idx==3 else 5126,count=len(arr),type='SCALAR' if idx==3 else 'VEC2' if idx>=4 else 'VEC3'))
        buf+=arr.tobytes();buf+=bytes(-len(buf)%4)
    mesh[0].update(min=v.min(axis=0).tolist(),max=v.max(axis=0).tolist())
    doc=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[0])],nodes=[dict(mesh=0,name='Outfit')],meshes=[dict(primitives=[dict(attributes={'POSITION':0,'NORMAL':1,'COLOR_0':2,'TEXCOORD_0':4,'TEXCOORD_1':5},indices=3,material=0)])],materials=[dict(pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=.73),doubleSided=True)],buffers=[dict(byteLength=len(buf))],bufferViews=views,accessors=mesh)
    js=json.dumps(doc).encode();js+=b' '*(-len(js)%4)
    path.write_bytes(struct.pack('<4sIIII',b'glTF',2,28+len(js)+len(buf),len(js),0x4e4f534a)+js+struct.pack('<I4s',len(buf),b'BIN\0')+buf)
    print('PERSON_OK',path.name,len(v),len(f),np.ptp(v,axis=0))
