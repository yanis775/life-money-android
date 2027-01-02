using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;

// Ground occupancy grid, indexed in metres. Only nearby 1 m plots have geometry.
public static class RivageMeadow {
    static readonly byte[] ground=new byte[300*300];
    public static void Reset(){System.Array.Clear(ground,0,ground.Length);plots=null;}
    static int Cell(float n)=>Mathf.Clamp(Mathf.FloorToInt(n)+150,0,299);
    public static void Observe(string key,Bounds b){
        if(b.min.y>.36f||b.max.y<.012f||key=="canopy"||key=="bark")return;
        if(key=="grass"&&b.size.x>100)return;
        byte mark=(byte)(key=="grass"?1:2);
        int right=Cell(b.max.x),top=Cell(b.max.z);
        for(int z=Cell(b.min.z);z<=top;z++)for(int x=Cell(b.min.x);x<=right;x++){
            int i=z*300+x;if(ground[i]<mark)ground[i]=mark;
        }
    }
    static Mesh Blades(int tier){
        var v=new List<Vector3>();var c=new List<Color32>();var f=new List<int>();
        var random=new System.Random(387+tier);
        for(int i=0;i<(tier==0?44:tier==1?16:4);i++){
            float x=(float)random.NextDouble(),z=(float)random.NextDouble();
            float a=(float)random.NextDouble()*6.28f,h=.065f+(float)random.NextDouble()*.079f;
            for(int j=0;j<3;j++){
                a+=2.094f;
                Vector3 p=new Vector3(x,0,z),axis=new Vector3(Mathf.Cos(a),0,Mathf.Sin(a));
                var w=axis*(.011f+.004f*tier);var bend=new Vector3(-axis.z,0,axis.x)*h*.44f;
                int n=v.Count;
                v.Add(p-w);v.Add(p+w);v.Add(p+bend+Vector3.up*h);
                c.Add(new Color32(135,153,116,0));c.Add(new Color32(141,160,119,0));
                c.Add(new Color32((byte)(216+i%39),245,191,255));
                f.Add(n);f.Add(n+1);f.Add(n+2);
            }
        }
        var mesh=new Mesh();mesh.SetVertices(v);mesh.SetColors(c);mesh.SetTriangles(f,0);
        mesh.bounds=new Bounds(new Vector3(.5f,.12f,.5f),new Vector3(1.4f,.55f,1.4f));return mesh;
    }
    class Plot {
        public Bounds bounds;
        public Matrix4x4[] items;
    }
    static List<Plot> plots;
    static readonly Plane[] planes=new Plane[6];
    static readonly Mesh[] meshes=new Mesh[3];
    static readonly Material[] mats=new Material[3];
    static readonly Matrix4x4[] batch=new Matrix4x4[1023];
    static readonly int[] ends={24,46,80};
    static void Prepare(){
        var source=Resources.Load<Material>("MeadowInstanced");
        var texture=Resources.Load<Texture2D>("Surfaces/grass_albedo");
        if(!source||!source.shader.isSupported||!texture)return;
        for(int k=0;k<3;k++){
            meshes[k]=Blades(k);
            mats[k]=new Material(source){enableInstancing=true};
            mats[k].SetTexture("_MainTex",texture);
        }
        var cells=new List<Plot>();
        var tiles=new List<Matrix4x4>(64);
        for(int z=-150;z<150;z+=8)for(int x=-150;x<150;x+=8){
            tiles.Clear();
            for(int j=z;j<z+8&&j<150;j++)for(int i=x;i<x+8&&i<150;i++){
                byte g=ground[(j+150)*300+i+150];if(g==2)continue;
                int turn=((i*73)^(j*151)^(i*j))&3;
                var rotation=Quaternion.Euler(0,90*turn,0);
                var center=new Vector3(i+.5f,g==1?.043f:0,j+.5f);
                tiles.Add(Matrix4x4.TRS(center-rotation*new Vector3(.5f,0,.5f),rotation,Vector3.one));
            }
            if(tiles.Count>0)cells.Add(new Plot{bounds=new Bounds(new Vector3(x+4,.1f,z+4),new Vector3(8.6f,.7f,8.6f)),items=tiles.ToArray()});
        }
        plots=cells;
    }
    static void Submit(Camera cam,int k,int n){
        if(n>0)Graphics.DrawMeshInstanced(meshes[k],0,mats[k],batch,n,null,ShadowCastingMode.Off,true,0,cam,LightProbeUsage.Off);
    }
    public static void Draw(Camera cam,int quality,bool limited){
        if(!SystemInfo.supportsInstancing||quality==0)return;
        if(plots==null){Prepare();if(plots==null){plots=new List<Plot>();return;}}
        if(plots.Count==0)return;
        GeometryUtility.CalculateFrustumPlanes(cam,planes);
        Vector3 eye=cam.transform.position;eye.y=.1f;
        for(int k=0;k<3;k++){
            float end=ends[k]*(limited?.4f:quality==3?1.25f:quality==2?1:.7f);
            mats[k].SetVector("_Range",new Vector4(end*.48f,end,0,0));
            int n=0;
            foreach(var plot in plots){
                if(plot.bounds.SqrDistance(eye)>end*end||!GeometryUtility.TestPlanesAABB(planes,plot.bounds))continue;
                if(n+plot.items.Length>batch.Length){Submit(cam,k,n);n=0;}
                System.Array.Copy(plot.items,0,batch,n,plot.items.Length);n+=plot.items.Length;
            }
            Submit(cam,k,n);
        }
    }
}
