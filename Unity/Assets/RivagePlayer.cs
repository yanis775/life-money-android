using System.IO;
using UnityEngine;

using UnityEngine.Rendering;

public static class RivagePlayer
{
    public static GameObject Build()
    {
        using (var file = new BinaryReader(new MemoryStream(Resources.Load<TextAsset>("Rivage").bytes)))
        {
            int n = file.ReadInt32(), count = file.ReadInt32();
            if(n < 1 || n > 100000 || count % 3 != 0 || count > 1000000) throw new InvalidDataException();
            var points = new Vector3[n];
            var colors = new Color[n];
            var uv = new Vector2[n];
            var masks = new Vector2[n];
            var faces = new int[count];
            for(int i=0;i<n;++i)
            {
                points[i] = new Vector3(-file.ReadSingle(), file.ReadSingle(), file.ReadSingle());
                colors[i] = new Color(file.ReadSingle(),file.ReadSingle(),file.ReadSingle(),1);
                uv[i] = new Vector2(file.ReadSingle(),file.ReadSingle());
                masks[i] = new Vector2(file.ReadSingle(),file.ReadSingle());
            }
            for(int i=0;i<count;i+=3)
            {
                faces[i]=file.ReadUInt16();
                faces[i+2]=file.ReadUInt16();
                faces[i+1]=file.ReadUInt16();
            }
            Mesh mesh=new Mesh();
            mesh.name="Rivage";
            mesh.indexFormat=n>65535 ? IndexFormat.UInt32 : IndexFormat.UInt16;
            mesh.vertices=points;
            mesh.colors=colors;
            mesh.uv=uv;
            mesh.uv2=masks;
            mesh.triangles=faces;
            mesh.RecalculateNormals();
            mesh.RecalculateBounds();
            var mat=new Material(Resources.Load<Shader>("RivagePlayer"));
            var fabric=Resources.Load<Texture2D>("Surfaces/fabric_albedo");
            if(fabric)mat.SetTexture("_Cloth",fabric);
            var actor=new GameObject("Rivage");
            actor.AddComponent<MeshFilter>().sharedMesh=mesh;
            actor.AddComponent<MeshRenderer>().sharedMaterial=mat;
            return actor;
        }
    }
}
