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
        m.SetFloat("_Surface",label=="canopy"?1:label=="grass"||label=="long_grass"?2:label=="asphalt"?3:label=="glazing"||label=="glass"?4:label=="lacquer"?5:label=="water"?6:label=="window_glow"?7:0);
        string map=Map(label);
        var albedo=Resources.Load<Texture2D>(Surfaces+map+"_albedo");
        if(albedo) {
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
        public List<int> tri=new List<int>();
        public Material mat;
        public void Add(Vector3[] p,Vector3[] n,int[] faces,Matrix4x4 pose) {
            int offset=pos.Count;
            var normal=pose.inverse.transpose;
            for(int i=0;i<p.Length;i++){
                pos.Add(pose.MultiplyPoint3x4(p[i]));
                norm.Add(normal.MultiplyVector(n[i]).normalized);
            }
            foreach(int f in faces) tri.Add(offset+f);
        }
        public void Save(Transform parent,string label) {
            var mesh=new Mesh {name=label, indexFormat=IndexFormat.UInt32};
            mesh.SetVertices(pos);mesh.SetNormals(norm);mesh.SetTriangles(tri,0);
            mesh.RecalculateBounds();

            var child=new GameObject(label);
            child.transform.SetParent(parent,false);
            child.AddComponent<MeshFilter>().sharedMesh=mesh;
            child.AddComponent<MeshRenderer>().sharedMaterial=mat;
            if(parent.name=="Rivage" && (mat.name=="cream"||mat.name=="brick"||mat.name=="concrete"||mat.name=="wood"||mat.name=="glass"||mat.name=="teal"||mat.name=="glazing"))
                child.AddComponent<MeshCollider>().sharedMesh=mesh;
        }
    }
    class Shape {public Vector3[] p,n; public int[] f;}
    public static GameObject BuildAsset(Entry e,List<Vector3> drawers=null) {
        bool interior=e.id.StartsWith("Logement");
        var go=new GameObject(e.title);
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
                    string key=label+"_"+cell+"_"+material.GetInstanceID();
                    if(!groups.TryGetValue(key,out var batch))groups[key]=batch=new Batch {mat=material};
                    batch.Add(shape.p,shape.n,shape.f,tr);
                }
            }
        }
        if(total!=e.count) throw new InvalidDataException(e.id);
        foreach(var pair in groups)pair.Value.Save(go.transform,pair.Key);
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
