using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;

// Ground occupancy grid, indexed in metres. Only nearby 1 m plots have geometry.
public static class RivageMeadow {
    static readonly byte[] ground=new byte[300*300];
    public static void Reset(){System.Array.Clear(ground,0,ground.Length);}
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
    static Mesh Blades(){
        var v=new List<Vector3>();var c=new List<Color32>();var f=new List<int>();
        var random=new System.Random(387);
        for(int i=0;i<64;i++){
            float x=(float)random.NextDouble(),z=(float)random.NextDouble();
            float a=(float)random.NextDouble()*6.28f,h=.06f+(float)random.NextDouble()*.106f;
            for(int j=0;j<3;j++){
                a+=2.094f;
                Vector3 p=new Vector3(x,0,z),axis=new Vector3(Mathf.Cos(a),0,Mathf.Sin(a));
                var w=axis*.014f;var bend=new Vector3(-axis.z,0,axis.x)*h*.44f;
                int n=v.Count;
                v.Add(p-w);v.Add(p+w);v.Add(p+bend+Vector3.up*h);
                c.Add(new Color32(38,64,22,0));c.Add(new Color32(42,72,25,0));
                c.Add(new Color32((byte)(87+i%40),(byte)(126+i%41),54,255));
                f.Add(n);f.Add(n+1);f.Add(n+2);
            }
        }
        var mesh=new Mesh();mesh.SetVertices(v);mesh.SetColors(c);mesh.SetTriangles(f,0);
        mesh.bounds=new Bounds(new Vector3(.5f,.12f,.5f),new Vector3(1.4f,.55f,1.4f));return mesh;
    }
    static Mesh meadow;
    static Material material;
    static Matrix4x4[] poses=new Matrix4x4[1023];
    static Vector2Int old=new Vector2Int(-999,-999);
    static int count,previous;
    public static void Draw(Vector3 position,int quality){
        if(!SystemInfo.supportsInstancing||quality==0)return;
        if(!meadow){
            var shader=Resources.Load<Shader>("RivageBlades");
            if(!shader||!shader.isSupported)return;
            material=Resources.Load<Material>("MeadowInstanced");
            if(!material)material=new Material(shader){enableInstancing=true};
            meadow=Blades();
        }
        var center=new Vector2Int(Mathf.FloorToInt(position.x),Mathf.FloorToInt(position.z));
        if(center!=old||quality!=previous){
            count=0;old=center;previous=quality;
            int range=quality==2?16:10;
            for(int j=-range;j<=range;j++)for(int i=-range;i<=range;i++){
                if(i*i+j*j>range*range)continue;
                int x=center.x+i,z=center.y+j;
                if(x< -149||x>148||z< -149||z>148)continue;
                byte g=ground[(z+150)*300+x+150];if(g==2)continue;
                poses[count++]=Matrix4x4.Translate(new Vector3(x,g==1?.043f:0,z));
            }
        }
        if(count>0)Graphics.DrawMeshInstanced(meadow,0,material,poses,count,null,ShadowCastingMode.Off,false,0,null,LightProbeUsage.Off);
    }
}
