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
            // Keep fabric fixed to the rest pose through skeletal deformation.
            var clothUV=new Vector2[n];
            var tangents=new Vector4[n];
            for(int i=0;i<n;++i)
                clothUV[i]=new Vector2(points[i].x+.61f*points[i].z,points[i].y);
            mesh.uv3=clothUV;
            // Bind-space coordinates for seams, collar and strand shading.
            var tailoring=new Vector2[n];
            for(int i=0;i<n;i++)tailoring[i]=new Vector2(points[i].x,points[i].z);
            mesh.uv4=tailoring;
            mesh.triangles=faces;
            mesh.RecalculateNormals();
            var normals=mesh.normals;
            for(int i=0;i<n;i++){
                var axis=Mathf.Abs(normals[i].y)>.94f?Vector3.forward:Vector3.up;
                var t=Vector3.Cross(axis,normals[i]).normalized;
                tangents[i]=new Vector4(t.x,t.y,t.z,1);
            }
            mesh.tangents=tangents;
            mesh.RecalculateBounds();
            var mat=new Material(Resources.Load<Shader>("RivagePlayer"));
            var fabric=Resources.Load<Texture2D>("Surfaces/fabric_albedo");
            if(fabric)mat.SetTexture("_Cloth",fabric);
            var normalMap=Resources.Load<Texture2D>("Surfaces/fabric_normal");
            if(normalMap)mat.SetTexture("_FabricRelief",normalMap);
            var actor=new GameObject("Rivage");
            actor.AddComponent<MeshFilter>().sharedMesh=mesh;
            actor.AddComponent<MeshRenderer>().sharedMaterial=mat;
            return actor;
        }
    }
}
