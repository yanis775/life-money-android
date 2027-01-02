using UnityEngine;

// The avatar export stores the limb index in UV0.x. Preserve UV1 for cloth and skin.
public sealed class RivageRig {
    readonly Transform[] bones=new Transform[13];
    readonly Transform root;
    float balance,carry;
    void Bone(int i,int parent,string name,float x,float y,float z=0){
        var b=bones[i]=new GameObject(name).transform;
        b.SetParent(parent<0?root:bones[parent],false);
        b.position=root.TransformPoint(new Vector3(x,y,z));
    }
    static BoneWeight Blend(int a,int b,float t){
        t=Mathf.SmoothStep(0,1,Mathf.Clamp01(t));
        return new BoneWeight{boneIndex0=a,boneIndex1=b,weight0=1-t,weight1=t};
    }
    public RivageRig(Transform actor){
        root=actor;
        Bone(0,-1,"Bassin",0,.91f);Bone(1,0,"Thorax",0,1.02f);Bone(2,1,"Nuque",0,1.49f);
        for(int i=0;i<2;i++){
            int b=3+i*5;float side=i==0?1:-1;
            Bone(b,0,"Hanche",side*.093f,.91f);
            Bone(b+1,b,"Genou",side*.095f,.51f);
            Bone(b+2,b+1,"Cheville",side*.095f,.11f);
            Bone(b+3,1,"Épaule",side*.20f,1.38f);
            Bone(b+4,b+3,"Coude",side*.25f,1.10f);
        }
    }
    public SkinnedMeshRenderer Bind(Mesh source,Material material){
        var mesh=Object.Instantiate(source);
        var bind=new Matrix4x4[bones.Length];
        for(int i=0;i<bind.Length;i++)bind[i]=bones[i].worldToLocalMatrix*root.localToWorldMatrix;
        var pos=mesh.vertices;var uv=mesh.uv;var weights=new BoneWeight[pos.Length];
        for(int i=0;i<pos.Length;i++){
            int id=Mathf.RoundToInt(uv[i].x*4);
            float h=pos[i].y;int b=id%2==1?3:8;
            if(id==0)weights[i]=h<1.35f?Blend(0,1,(h-.95f)/.30f):Blend(1,2,(h-1.46f)/.10f);
            else if(id<3)weights[i]=h<.28f?Blend(b+2,b+1,(h-.09f)/.11f):h<.68f?Blend(b+1,b,(h-.43f)/.15f):Blend(b,0,(h-.79f)/.15f);
            else weights[i]=h<1.22f?Blend(b+4,b+3,(h-1.02f)/.15f):Blend(b+3,1,(h-1.32f)/.13f);
        }
        mesh.bindposes=bind;mesh.boneWeights=weights;
        var go=new GameObject("Corps articulé");go.layer=2;
        go.transform.SetParent(root,false);
        var renderer=go.AddComponent<SkinnedMeshRenderer>();
        renderer.bones=bones;renderer.rootBone=bones[0];renderer.sharedMesh=mesh;
        renderer.sharedMaterial=new Material(material);renderer.sharedMaterial.SetFloat("_Rig",1);
        renderer.localBounds=new Bounds(Vector3.zero,new Vector3(2.4f,2.7f,2.5f));
        renderer.quality=SkinQuality.Bone2;
        return renderer;
    }
    public void Pose(float phase,float power,float turn,bool loaded,float dt){
        balance=Mathf.Lerp(balance,Mathf.Clamp(turn,-1,1)*power,1-Mathf.Exp(-8*dt));
        carry=Mathf.MoveTowards(carry,loaded?1:0,dt*4);
        float swing=Mathf.Sin(phase),stride=Mathf.Sqrt(power);
        float idle=(1-power)*(1-carry);
        float glance=idle*(Mathf.Sin(Time.time*.93f)*4.7f+Mathf.Sin(Time.time*1.41f)*2.1f);
        float breath=.004f*Mathf.Sin(Time.time*2.35f);
        float shift=.013f*idle*Mathf.Sin(Time.time*.86f);
        bones[0].localPosition=new Vector3(.016f*stride*swing+shift,.91f+.027f*power*(1-Mathf.Cos(phase*2)),0);
        bones[0].localRotation=Quaternion.Euler(0,6*swing*stride,2.3f*stride*swing);
        bones[1].localPosition=new Vector3(0,.11f+breath,0);
        bones[1].localRotation=Quaternion.Euler(8*power+2*carry,-12*swing*stride+6*balance,-7*balance-shift*95);
        bones[2].localRotation=Quaternion.Euler(-5*power+breath*240,5*swing*stride+9*balance+glance,4*balance+shift*62);
        for(int side=0;side<2;side++){
            float s=side==0?1:-1,step=swing*s;
            int b=3+side*5;
            float knee=(8+Mathf.Max(0,s*Mathf.Cos(phase))*(28+35*power))*stride;
            float hip=-(step*(20+15*power)+9)*stride;
            bones[b].localRotation=Quaternion.Euler(hip,0,-shift*65);
            bones[b+1].localRotation=Quaternion.Euler(knee,0,0);
            bones[b+2].localRotation=Quaternion.Euler(-(hip+knee)*.72f,0,0);
            bones[b+3].localRotation=Quaternion.Euler(Mathf.Lerp((step*29+6)*stride+s*breath*280,-17,carry),0,-s*carry*3);
            bones[b+4].localRotation=Quaternion.Euler(Mathf.Lerp(-8-power*49,-65,carry),s*carry*6,0);
        }
    }
}
