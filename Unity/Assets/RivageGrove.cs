using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;

// Extra foliage lives outside the collision meshes. Each quad carries a twig
// with paired leaves, rooted just inside the original crown.
public static class RivageGrove {
    public static readonly List<Bounds> crowns=new List<Bounds>();
    public static readonly List<Bounds> bases=new List<Bounds>();
    static readonly List<GameObject> groups=new List<GameObject>();
    static int last=-1;
    public static void Reset(){crowns.Clear();bases.Clear();groups.Clear();last=-1;}
    public static void SetQuality(int level){
        if(level==last)return;
        foreach(var g in groups)if(g)g.SetActive(level>=2);
        last=level;
    }
    static Texture2D Twig(){
        const int n=256;
        var pixels=new Color32[n*n];
        for(int i=0;i<pixels.Length;i++)pixels[i]=new Color32(86,129,47,0);
        for(int y=0;y<240;y++){
            int x=128+(int)(6*Mathf.Sin(y*.024f));
            for(int j=-2;j<=2;j++)pixels[y*n+x+j]=new Color32(108,96,55,255);
        }
        for(int k=0;k<11;k++){
            float side=k%2==0?1:-1;
            float a=.33f+.09f*(k%4);
            float dx=side*Mathf.Cos(a),dy=Mathf.Sin(a);
            float length=102-4*k, width=17+4*(k%3);
            float start=13+k*18;
            if(k==10){dx=0;dy=1;length=61;}
            float baseX=128+6*Mathf.Sin(start*.024f);
            for(int y=0;y<n;y++)for(int x=0;x<n;x++){
                float u=((x-baseX)*dx+(y-start)*dy)/length;
                if(u<=0||u>=1)continue;
                float v=((x-baseX)*dy-(y-start)*dx)/width;
                if(Mathf.Abs(v)>4*u*(1-u)*(.96f+.04f*Mathf.Sin(89*u)))continue;
                float veins=Mathf.Abs(v)<.044f?.24f:Mathf.Cos(56*u-5*Mathf.Abs(v))*.055f;
                float l=.68f+.22f*u+.13f*v+veins+.04f*(k%4);
                pixels[y*n+x]=new Color32((byte)(111*l),(byte)(163*l),(byte)(62*l),255);
            }
        }
        var tex=new Texture2D(n,n,TextureFormat.RGBA32,true,false);
        tex.SetPixels32(pixels);tex.Apply(true,true);tex.wrapMode=TextureWrapMode.Clamp;
        tex.filterMode=FilterMode.Trilinear;return tex;
    }
    public static void Grow(Transform parent,int quality){
        var shader=Resources.Load<Shader>("RivageTwig");if(!shader||!shader.isSupported)return;
        var mat=new Material(shader);mat.mainTexture=Twig();
        var rng=new System.Random(814);
        var cells=new Dictionary<Vector2Int,List<Bounds>>();
        foreach(var b in crowns){
            var cell=new Vector2Int(Mathf.FloorToInt(b.center.x/32),Mathf.FloorToInt(b.center.z/32));
            if(!cells.TryGetValue(cell,out var list))cells.Add(cell,list=new List<Bounds>());
            list.Add(b);
        }
        var v=new List<Vector3>();var normals=new List<Vector3>();var uv=new List<Vector2>();var tri=new List<int>();
        foreach(var list in cells.Values){
            v.Clear();normals.Clear();uv.Clear();tri.Clear();
            foreach(var b in list){
                float r=b.extents.y;
                int count=r>.6f?32:8;
                float phase=(float)rng.NextDouble()*6.28f;
                for(int j=0;j<count;j++){
                    float y=1-2*(j+.5f)/count,h=Mathf.Sqrt(1-y*y),a=phase+j*2.399963f;
                    var dir=new Vector3(h*Mathf.Cos(a),y,h*Mathf.Sin(a));
                    var root=b.center+Vector3.Scale(dir,b.extents)*.73f;
                    float length=Mathf.Min(.84f,r*(.53f+.38f*(float)rng.NextDouble()));
                    var tip=root+(dir+Vector3.up*.21f)*length;
                    var across=Quaternion.AngleAxis(150*(float)rng.NextDouble(),dir)*Vector3.Cross(dir,Vector3.up).normalized*length*.46f;
                    int i=v.Count;
                    v.Add(root-across);v.Add(root+across);v.Add(tip+across);v.Add(tip-across);
                    for(int k=0;k<4;k++)normals.Add((dir+Vector3.up*.64f).normalized);
                    uv.Add(Vector2.zero);uv.Add(Vector2.right);uv.Add(Vector2.one);uv.Add(Vector2.up);
                    tri.Add(i);tri.Add(i+1);tri.Add(i+2);tri.Add(i);tri.Add(i+2);tri.Add(i+3);
                }
            }
            var mesh=new Mesh{name="Rameaux",indexFormat=IndexFormat.UInt32};
            mesh.SetVertices(v);mesh.SetNormals(normals);mesh.SetUVs(0,uv);mesh.SetTriangles(tri,0);
            var extent=mesh.bounds;extent.Expand(.24f);mesh.bounds=extent;mesh.UploadMeshData(true);
            var go=new GameObject("Feuillage");go.transform.SetParent(parent,false);
            go.AddComponent<MeshFilter>().sharedMesh=mesh;
            var renderer=go.AddComponent<MeshRenderer>();renderer.sharedMaterial=mat;
            renderer.shadowCastingMode=ShadowCastingMode.Off;
            groups.Add(go);
        }
        last=-1;SetQuality(quality);
    }

    // Quarter-metre contact mask for walls, trunks and bushes. No baked sun direction.
    public static void Bake(){
        const int n=1200;
        var pixels=new Color32[n*n];
        foreach(var b in bases){
            bool wall=b.size.x>2&&b.size.z>2;
            float radius=wall?1.65f:.86f;
            int x0=Mathf.Max(0,Mathf.FloorToInt((b.min.x-radius+150)*4));
            int x1=Mathf.Min(n-1,Mathf.CeilToInt((b.max.x+radius+150)*4));
            int z0=Mathf.Max(0,Mathf.FloorToInt((b.min.z-radius+150)*4));
            int z1=Mathf.Min(n-1,Mathf.CeilToInt((b.max.z+radius+150)*4));
            for(int z=z0;z<=z1;z++)for(int x=x0;x<=x1;x++){
                float dx=Mathf.Max(0,Mathf.Abs((x+.5f)*.25f-150-b.center.x)-b.extents.x);
                float dz=Mathf.Max(0,Mathf.Abs((z+.5f)*.25f-150-b.center.z)-b.extents.z);
                float occ=Mathf.Clamp01(1-Mathf.Sqrt(dx*dx+dz*dz)/radius);
                int i=z*n+x;byte value=(byte)(occ*occ*(wall?155:128));
                if(value>pixels[i].r)pixels[i]=new Color32(value,0,0,255);
            }
        }
        var tex=new Texture2D(n,n,TextureFormat.RGBA32,true,true);
        tex.SetPixels32(pixels);tex.Apply(true,true);tex.wrapMode=TextureWrapMode.Clamp;
        Shader.SetGlobalTexture("_RivageContact",tex);
        Shader.SetGlobalFloat("_RivageBaked",1);
    }
}
