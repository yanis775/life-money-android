using System;
using System.IO;
using System.Collections.Generic;
using System.Text;
using UnityEngine;


using UnityEngine.Rendering;
using UnityEngine.SceneManagement;
using Object=UnityEngine.Object;

public static class RivageCity
{
    const string Data="RivageData/";
    const string Surfaces="Surfaces/";
    [Serializable] public class Entry { public string id,title; public float x,z; public int count; }
    [Serializable] public class Catalogue { public Entry[] sets; }
    static string folder;
    static readonly Dictionary<string,Material> materials=new Dictionary<string,Material>();
    public static void DetailLeaves(){
        var tile=RivageLeaves.Create();
        foreach(var m in materials.Values)if(m.name=="canopy"){
            m.SetTexture("_MainTex",tile);m.SetFloat("_Mapped",2);
            m.SetFloat("_Scale",.61f);m.SetColor("_Tint",Color.white);
        }
    }

    static Vector3 Vec(BinaryReader r) => new Vector3(r.ReadSingle(),r.ReadSingle(),r.ReadSingle());
    static Vector4 Column(Vector3 v,float w) => new Vector4(v.x,v.y,-v.z,w);
    static string Map(string key)
    {
        switch(key) {
            case "cream":return "plaster";
            case "pavement":return "paving";
            case "metal":return "alloy";
            case "long_grass":return "grass";
            default:return key;
        }
    }
    static Material Surface(string label,Color c,float rough,float metal)
    {
        string key=label+ColorUtility.ToHtmlStringRGB(c)+"_"+rough+"_"+metal;
        if(materials.TryGetValue(key,out var existing)) return existing;
        var shader=Resources.Load<Shader>("Architecture");
        if(!shader) throw new InvalidDataException("Shader Architecture absent");
        var m=new Material(shader){name=label,enableInstancing=true};
        m.SetColor("_Tint",c);
        m.SetFloat("_Metal",metal);
        m.SetFloat("_Rough",rough);
        m.SetFloat("_Surface",label=="canopy"?1:label=="grass"||label=="long_grass"?2:label=="asphalt"?3:label=="glazing"||label=="glass"?4:label=="lacquer"?5:label=="water"?6:label=="window_glow"?7:label=="pavement"?8:0);
        string map=Map(label);
        var albedo=Resources.Load<Texture2D>(Surfaces+map+"_albedo");
        if(albedo) {
            if(map=="grass"||map=="asphalt"||map=="paving"||map=="brick"){
                albedo.anisoLevel=4;
                albedo.filterMode=FilterMode.Trilinear;
            }
            m.SetTexture("_MainTex",albedo);
            m.SetTexture("_NormalMap",Resources.Load<Texture2D>(Surfaces+map+"_normal"));
            m.SetTexture("_Packed",Resources.Load<Texture2D>(Surfaces+map+"_orm"));
            m.SetFloat("_Mapped",1);
            m.SetFloat("_Scale",map=="grass"? 0.49f:map=="asphalt"? 0.35f:map=="brick"? 0.52f:map=="roof"?1.3f:.76f);
        }
        m.SetFloat("_Glow",label=="lamp"? 0.65f:label=="window_glow"? 0.25f:label=="tail"? 0.4f:0);

        materials[key]=m;
        return m;
    }

    // Batch by surface and street block. Vertices are reflected across Z to change handedness.
    class Batch {
        public List<Vector3> pos=new List<Vector3>(), norm=new List<Vector3>();
        readonly List<Vector4> pane=new List<Vector4>();
        public List<int> tri=new List<int>();
        public Material mat; public Transform hub;
        public void Add(Vector3[] p,Vector3[] n,int[] faces,Matrix4x4 pose) {
            int offset=pos.Count;
            var normal=pose.inverse.transpose;
            for(int i=0;i<p.Length;i++){
                pos.Add(pose.MultiplyPoint3x4(p[i]));
                norm.Add(normal.MultiplyVector(n[i]).normalized);
            }
            if(mat.name=="cream"||mat.name=="brick"||mat.name=="concrete"||mat.name=="roof"){
                var centre=Vector3.zero;
                for(int i=offset;i<pos.Count;i++)centre+=pos[i];
                centre/=p.Length;
                // Keep all roof tiles on a house close in colour.
                float seed=.5f+.25f*Mathf.Sin(centre.x*.16f+centre.z*.092f)+.25f*Mathf.Cos(centre.z*.21f);
                float low=pos[offset].y,high=low;
                for(int i=offset+1;i<pos.Count;i++){low=Mathf.Min(low,pos[i].y);high=Mathf.Max(high,pos[i].y);}
                var tone=new Vector4(seed,low,high,mat.name=="roof"?2:1);
                for(int i=offset;i<pos.Count;i++)pane.Add(tone);
            }
            if(mat.name=="glazing"){
                var size=new Bounds(pos[offset],Vector3.zero);
                for(int i=offset+1;i<pos.Count;i++)size.Encapsulate(pos[i]);
                var extent=size.size;
                bool side=extent.x<extent.z;
                float width=Mathf.Max(.01f,side?extent.z:extent.x);
                float height=Mathf.Max(.01f,extent.y);
                float seed=Mathf.Repeat(Vector3.Dot(size.center,new Vector3(.321f,.493f,.179f)),1);
                for(int i=offset;i<pos.Count;i++){
                    Vector3 v=pos[i]-size.min;
                    pane.Add(new Vector4((side?v.z:v.x)/width,v.y/height,seed,side?1:0));
                }
            }
            foreach(int f in faces) tri.Add(offset+f);
        }
        public void Save(Transform parent,string label) {
            var mesh=new Mesh {name=label, indexFormat=IndexFormat.UInt32};
            mesh.SetVertices(pos);if(pane.Count==pos.Count)mesh.SetUVs(1,pane);mesh.SetNormals(norm);mesh.SetTriangles(tri,0);
            mesh.RecalculateBounds();

            var child=new GameObject(label);
            child.transform.SetParent(parent,false);
            child.AddComponent<MeshFilter>().sharedMesh=mesh;
            child.AddComponent<MeshRenderer>().sharedMaterial=mat;
            if(parent.name=="Rivage" && !label.StartsWith("stone_") && (mat.name=="cream"||mat.name=="brick"||mat.name=="concrete"||mat.name=="wood"||mat.name=="glass"||mat.name=="teal"||mat.name=="glazing"))
                child.AddComponent<MeshCollider>().sharedMesh=mesh;
        }
    }
    class Shape {public Vector3[] p,n; public int[] f;}
    public static GameObject BuildAsset(Entry e,List<Vector3> drawers=null) {
        bool interior=e.id.StartsWith("Logement");
        var go=new GameObject(e.title);
        bool city=e.id=="Ville";
        if(city){RivageGrove.Reset();RivageMeadow.Reset();RivageLamps.positions.Clear();}
        var wheels=e.id.StartsWith("Auto")?go.AddComponent<RivageWheels>():null;
        float axle=0,half=0;
        if(wheels)wheels.radius=int.Parse(e.id.Substring(4))>=4?.36f:.32f;
        var shapes=new List<Shape>();
        var groups=new Dictionary<string,Batch>();
        int total=0;
        using(var r=new BinaryReader(new MemoryStream(Resources.Load<TextAsset>(Data+e.id).bytes))) {
            if(r.ReadInt32()!=2903)throw new InvalidDataException(e.id);
            while(true) {
                int id=r.ReadInt32();
                if(id==-1)break;
                int count=r.ReadInt32();
                if(count>0){
                    var geo=new Shape {p=new Vector3[count],n=new Vector3[count]};
                    for(int i=0;i<count;i++)geo.p[i]=Vec(r);
                    for(int i=0;i<count;i++)geo.n[i]=Vec(r);
                    geo.f=new int[r.ReadInt32()];
                    for(int i=0;i<geo.f.Length;i++)geo.f[i]=r.ReadInt32();
                    if(id!=shapes.Count)throw new InvalidDataException(e.id);
                    shapes.Add(geo);
                }
                var shape=shapes[id];
                string label=Encoding.UTF8.GetString(r.ReadBytes(r.ReadInt32()));
                var color=new Color(r.ReadSingle(),r.ReadSingle(),r.ReadSingle(),1);
                var material=Surface(label,color,r.ReadSingle(),r.ReadSingle());
                int instances=r.ReadInt32();
                total+=instances;
                for(int i=0;i<instances;i++) {
                    var x=Vec(r); var y=Vec(r); var z=Vec(r); var at=Vec(r);
                    var tr=new Matrix4x4(Column(x,0),Column(y,0),Column(z,0),Column(at,1));
                    var center=new Vector3(at.x,at.y,-at.z);
                    if(city&&label=="lamp"&&center.y>2.7f&&center.y<5)RivageLamps.positions.Add(center);
                    Transform hub=null;
                    int wheelId=-1;
                    if(wheels&&(label=="rubber"||label=="metal")){
                        if(axle==0&&label=="rubber"&&Mathf.Abs(center.y-wheels.radius)<.01f&&Mathf.Abs(center.z)>.94f){
                            axle=Mathf.Abs(center.z);half=Mathf.Abs(center.x);
                        }
                        if(axle>0&&Mathf.Abs(Mathf.Abs(center.z)-axle)<.22f&&Mathf.Abs(Mathf.Abs(center.x)-half)<.25f&&Mathf.Abs(center.y-wheels.radius)<.19f){
                            wheelId=(center.z>0?2:0)+(center.x>0?1:0);
                            hub=wheels.Hub(wheelId,new Vector3(Mathf.Sign(center.x)*half,wheels.radius,Mathf.Sign(center.z)*axle));
                            tr=Matrix4x4.Translate(-hub.localPosition)*tr;
                        }
                    }
                    if(city&&(label=="canopy"||label=="bark"||label=="cream"||label=="brick"||label=="teal"||label=="concrete")){
                        var footprint3D=new Bounds(tr.MultiplyPoint3x4(shape.p[0]),Vector3.zero);
                        foreach(var p in shape.p)footprint3D.Encapsulate(tr.MultiplyPoint3x4(p));
                        if(label=="canopy")RivageGrove.crowns.Add(footprint3D);
                        bool lowShrub=label=="canopy"&&center.y<.85f;
                        if(lowShrub||(footprint3D.min.y<.28f&&footprint3D.size.y>1.55f&&
                            (label=="bark"||Mathf.Min(footprint3D.size.x,footprint3D.size.z)>2)))
                            RivageGrove.bases.Add(footprint3D);
                    }
                    if(city&&center.y<10&&label!="bark"&&label!="canopy"&&label!="glazing"&&label!="frame"){
                        var footprint=new Bounds(tr.MultiplyPoint3x4(shape.p[0]),Vector3.zero);
                        foreach(var p in shape.p)footprint.Encapsulate(tr.MultiplyPoint3x4(p));
                        RivageMeadow.Observe(label,footprint);
                    }
                    if(interior && (label=="wood"||label=="cream"||label=="brick"||label=="teal")){
                        var bounds=new Bounds(tr.MultiplyPoint3x4(shape.p[0]),Vector3.zero);
                        foreach(var p in shape.p)bounds.Encapsulate(tr.MultiplyPoint3x4(p));
                        Vector3 size=bounds.size;
                        if(Mathf.Abs(size.y-.86f)<.01f&&Mathf.Abs(size.x-1.08f)<.01f)
                            drawers.Add(bounds.center-Vector3.up*.43f);
                        if(size.y>.3f || size.y>.19f&&size.x>2 && size.z>2){
                            var box=go.AddComponent<BoxCollider>();box.center=bounds.center;box.size=size;
                        }
                    }
                    string cell=e.id=="Ville"?Mathf.RoundToInt(at.x/48)+"_"+Mathf.RoundToInt(at.z/48):"";
                    string key=label+"_"+wheelId+"_"+cell+"_"+material.GetInstanceID();
                    if(!groups.TryGetValue(key,out var batch))groups[key]=batch=new Batch {mat=material,hub=hub};
                    batch.Add(shape.p,shape.n,shape.f,tr);
                    if(city&&label=="glazing"&&shape.p.Length==24){
                        // Transform the exported pane box about its actual world centre.
                        var box=new Bounds(tr.MultiplyPoint3x4(shape.p[0]),Vector3.zero);
                        foreach(var p in shape.p)box.Encapsulate(tr.MultiplyPoint3x4(p));
                        Vector3 size=box.size;
                        bool side=size.x<size.z;
                        if(size.y<.5f||Mathf.Min(size.x,size.z)<.001f||Mathf.Max(size.x,size.z)>3)continue;
                        string trimKey="stone_"+cell;
                        if(!groups.TryGetValue(trimKey,out var trim)){
                            trim=new Batch{mat=Surface("concrete",new Color(.81f,.78f,.71f),.76f,0)};
                            groups.Add(trimKey,trim);
                        }
                        for(int lip=0;lip<2;lip++){
                            float depth=lip==0?.33f:.23f;
                            float width=(side?size.z:size.x)+(lip==0?.22f:.14f);
                            float height=lip==0?.085f:.062f;
                            var scale=new Vector3((side?depth:width)/size.x,height/size.y,(side?width:depth)/size.z);
                            var target=box.center+Vector3.up*((lip==0?-1:1)*(size.y+height)*.5f);
                            var matrix=Matrix4x4.TRS(target,Quaternion.identity,scale)*Matrix4x4.Translate(-box.center)*tr;
                            trim.Add(shape.p,shape.n,shape.f,matrix);
                        }
                    }
                }
            }
        }
        if(total!=e.count) throw new InvalidDataException(e.id);
        foreach(var pair in groups)pair.Value.Save(pair.Value.hub?pair.Value.hub:go.transform,pair.Key);
        if(e.id.StartsWith("Logement")) {
            var ramp=new GameObject("Escalier");
            ramp.transform.SetParent(go.transform,false);
            ramp.transform.localRotation=Quaternion.Euler(-26.565f,0,0);
            ramp.transform.localPosition=new Vector3(int.Parse(e.id.Substring("Logement".Length))%2==0?6.4f:-6.4f,1.8f,0)-ramp.transform.up*.10f;
            ramp.AddComponent<BoxCollider>().size=new Vector3(2.78f,.2f,8.05f);
            for(int level=0;level<2;level++) {
                foreach(float z in new[]{-3.5f,3.5f}) {
                    var lamp=new GameObject("Plafonnier").AddComponent<Light>();
                    lamp.transform.SetParent(go.transform,false);
                    lamp.transform.localPosition=new Vector3(0,level*3.6f+2.9f,z);
                    lamp.type=LightType.Point;lamp.range=12;lamp.intensity=2.1f;
                    lamp.color=new Color(1,.88f,.74f);
                }
            }
        }
        return go;
    }
}
