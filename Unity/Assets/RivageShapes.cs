using UnityEngine;

// Visual markers need no physics components or engine primitive prefabs.
static class RivageShapes {
    static Mesh box, disk;
    public static Mesh Get(bool flat){
        if(flat && disk)return disk;
        if(!flat && box)return box;
        var mesh=new Mesh();
        if(flat){
            const int n=48;
            var pts=new Vector3[n+1];var tris=new int[n*3];
            for(int i=0;i<n;i++){
                float angle=2*Mathf.PI*i/n;
                pts[i+1]=new Vector3(Mathf.Sin(angle),0,Mathf.Cos(angle))*.5f;
                tris[3*i]=0;tris[3*i+1]=i+1;tris[3*i+2]=1+(i+1)%n;
            }
            mesh.vertices=pts;mesh.triangles=tris;disk=mesh;
        }else{
            Vector3 x=Vector3.right*.5f,y=Vector3.up*.5f,z=Vector3.forward*.5f;
            Vector3[] corners={-x-y-z,x-y-z,x+y-z,-x+y-z,-x-y+z,x-y+z,x+y+z,-x+y+z};
            int[] indices={0,2,1,0,3,2,4,5,6,4,6,7,0,4,7,0,7,3,1,2,6,1,6,5,0,1,5,0,5,4,3,7,6,3,6,2};
            var pts=new Vector3[indices.Length];
            for(int i=0;i<indices.Length;i++){pts[i]=corners[indices[i]];indices[i]=i;}
            mesh.vertices=pts;mesh.triangles=indices;box=mesh;
        }
        mesh.RecalculateNormals();mesh.RecalculateBounds();return mesh;
    }
}
