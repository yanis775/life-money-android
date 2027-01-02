using System;
using System.IO;
using System.Collections.Generic;
using System.Text;
using UnityEngine;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine.Rendering;
using UnityEngine.SceneManagement;
using Object=UnityEngine.Object;

public static class RivageCity
{
    const string Data="Assets/RivageData/";
    const string Surfaces="Assets/Surfaces/";
    [Serializable] public class Entry { public string id,title; public float x,z; public int count; }
    [Serializable] public class Catalogue { public Entry[] sets; }
    static string folder;
    static readonly Dictionary<string,Material> materials=new Dictionary<string,Material>();
    static int sequence;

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
        var shader=Shader.Find("LifeMoney/Architecture");
        if(!shader) throw new InvalidDataException("Shader Architecture absent");
        var m=new Material(shader){name=label,enableInstancing=true};
        m.SetColor("_Tint",c);
        m.SetFloat("_Metal",metal);
        m.SetFloat("_Rough",rough);
        string map=Map(label);
        var albedo=AssetDatabase.LoadAssetAtPath<Texture2D>(Surfaces+map+"_albedo.png");
        if(albedo) {
            m.SetTexture("_MainTex",albedo);
            m.SetTexture("_NormalMap",AssetDatabase.LoadAssetAtPath<Texture2D>(Surfaces+map+"_normal.png"));
            m.SetTexture("_Packed",AssetDatabase.LoadAssetAtPath<Texture2D>(Surfaces+map+"_orm.png"));
            m.SetFloat("_Mapped",1);
            m.SetFloat("_Scale",map=="grass"? 0.49f:map=="asphalt"? 0.35f:map=="brick"? 0.52f:map=="roof"?1.3f:.76f);
        }
        m.SetFloat("_Glow",label=="lamp"? 0.65f:label=="window_glow"? 0.25f:label=="tail"? 0.4f:0);
        AssetDatabase.CreateAsset(m,folder+"/M"+materials.Count+".mat");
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
            AssetDatabase.CreateAsset(mesh,folder+"/Geometry"+(sequence++)+".asset");
            var child=new GameObject(label);
            child.transform.SetParent(parent,false);
            child.AddComponent<MeshFilter>().sharedMesh=mesh;
            child.AddComponent<MeshRenderer>().sharedMaterial=mat;
        }
    }
    class Shape {public Vector3[] p,n; public int[] f;}
    static GameObject BuildAsset(Entry e) {
        var shapes=new List<Shape>();
        var groups=new Dictionary<string,Batch>();
        int total=0;
        using(var r=new BinaryReader(File.OpenRead(Data+e.id+".bytes"))) {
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
                    string cell=e.id=="Ville"?Mathf.RoundToInt(at.x/48)+"_"+Mathf.RoundToInt(at.z/48):"";
                    string key=label+"_"+cell+"_"+material.GetInstanceID();
                    if(!groups.TryGetValue(key,out var batch))groups[key]=batch=new Batch {mat=material};
                    batch.Add(shape.p,shape.n,shape.f,tr);
                }
            }
        }
        if(total!=e.count) throw new InvalidDataException(e.id);
        var go=new GameObject(e.title);
        foreach(var pair in groups)pair.Value.Save(go.transform,pair.Key);
        if(e.id.StartsWith("Logement")) {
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
        var prefab=PrefabUtility.SaveAsPrefabAsset(go,folder+"/"+e.id+".prefab");
        Object.DestroyImmediate(go);
        return prefab;
    }
    static void SetStage(Scene scene,Vector3 eye,Vector3 aim,Material sky) {
        SceneManager.SetActiveScene(scene);
        RenderSettings.skybox=sky;
        RenderSettings.ambientMode=AmbientMode.Trilight;
        RenderSettings.ambientSkyColor=new Color(.64f,.72f,.81f);
        RenderSettings.ambientEquatorColor=new Color(.39f,.42f,.44f);
        RenderSettings.ambientGroundColor=new Color(.21f,.19f,.17f);
        var sun=new GameObject("Soleil").AddComponent<Light>();
        sun.type=LightType.Directional;sun.intensity=1.2f;sun.shadows=LightShadows.Soft;
        sun.transform.rotation=Quaternion.Euler(38,-42,0);
        RenderSettings.sun=sun;
        var cam=new GameObject("Camera").AddComponent<Camera>();
        cam.transform.position=eye;cam.transform.LookAt(aim);
        cam.nearClipPlane=.08f;cam.farClipPlane=650;cam.allowHDR=true;
        cam.tag="MainCamera";
    }
    [MenuItem("Life Money/Construire Rivage complet")]
    public static void Build() {
        var manifest=JsonUtility.FromJson<Catalogue>(File.ReadAllText(Data+"Index.json"));
        if(manifest.sets.Length!=106) throw new InvalidDataException("Catalogue incomplet");
        var old=SceneManager.GetActiveScene();
        var work=EditorSceneManager.NewScene(NewSceneSetup.EmptyScene,NewSceneMode.Additive);
        SceneManager.SetActiveScene(work);
        try {
            folder=AssetDatabase.GenerateUniqueAssetPath("Assets/RivageWorld");
            folder=AssetDatabase.GUIDToAssetPath(AssetDatabase.CreateFolder("Assets",Path.GetFileName(folder)));
            sequence=0;materials.Clear();
            foreach(string path in Directory.GetFiles(Surfaces,"*.png")){
                if(path.EndsWith("_albedo.png"))continue;
                var importer=AssetImporter.GetAtPath(path.Replace('\\','/')) as TextureImporter;
                if(importer && importer.sRGBTexture){importer.sRGBTexture=false;importer.SaveAndReimport();}
            }
            var sky=new Material(Shader.Find("Skybox/Panoramic"));
            sky.SetTexture("_MainTex",AssetDatabase.LoadAssetAtPath<Texture>(Surfaces+"Rivage.hdr"));
            sky.SetFloat("_Exposure",.85f);
            AssetDatabase.CreateAsset(sky,folder+"/Ciel.mat");
            GameObject city=null,home=null;
            var cars=new List<GameObject>();
            int i=0;
            foreach(var e in manifest.sets) {
                EditorUtility.DisplayProgressBar("LIFE MONEY",e.title,(float)i++/manifest.sets.Length);
                var prefab=BuildAsset(e);
                if(e.id=="Ville") city=prefab;
                else if(e.id.StartsWith("Auto"))cars.Add(prefab);
                else if(!home)home=prefab;
            }
            SetStage(work,new Vector3(2,3,-23),new Vector3(0,1,-12),sky);
            PrefabUtility.InstantiatePrefab(city,work);
            EditorSceneManager.SaveScene(work,folder+"/Ville.unity");
            foreach(string sceneName in new[]{"Garage","Interieur"}){
                var stage=EditorSceneManager.NewScene(NewSceneSetup.EmptyScene,NewSceneMode.Additive);
                try {
                    if(sceneName=="Garage"){
                        SetStage(stage,new Vector3(12,7,-16),Vector3.zero,sky);
                        for(int k=0;k<cars.Count;k++){
                            var car=(GameObject)PrefabUtility.InstantiatePrefab(cars[k],stage);
                            car.transform.position=new Vector3((k%6-2.5f)*3.2f,0,(k/6)*6-3);
                            car.transform.rotation=Quaternion.Euler(0,155,0);
                        }
                        var ground=GameObject.CreatePrimitive(PrimitiveType.Cube);
                        ground.transform.position=Vector3.down*.12f;
                        ground.transform.localScale=new Vector3(28,.24f,18);
                        ground.GetComponent<Renderer>().sharedMaterial=Surface("paving",Color.white,.9f,0);
                    } else {
                        SetStage(stage,new Vector3(0,1.58f,-6.8f),new Vector3(1,1.4f,0),sky);
                        PrefabUtility.InstantiatePrefab(home,stage);
                    }
                    EditorSceneManager.SaveScene(stage,folder+"/"+sceneName+".unity");
                } finally {EditorSceneManager.CloseScene(stage,true);}
            }
            AssetDatabase.SaveAssets();
            Selection.activeObject=city;
            Debug.Log("Rivage : 3 scènes et 106 prefabs créés dans "+folder);
        } finally {
            EditorUtility.ClearProgressBar();
            SceneManager.SetActiveScene(old);
            EditorSceneManager.CloseScene(work,true);
        }
    }
}
