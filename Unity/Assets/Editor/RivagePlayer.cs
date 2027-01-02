using System.IO;
using UnityEngine;
using UnityEditor;
using UnityEngine.Rendering;

public static class RivagePlayer
{
    const string MeshPath = "Assets/Rivage.asset";
    const string MaterialPath = "Assets/Rivage.mat";

    [MenuItem("Life Money/Creer le personnage")]
    public static void Build()
    {
        using (var file = new BinaryReader(File.OpenRead(Path.Combine(Application.dataPath, "Rivage.bytes"))))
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
            Mesh mesh = AssetDatabase.LoadAssetAtPath<Mesh>(MeshPath);
            bool fresh = mesh == null;
            if(fresh) mesh=new Mesh();
            mesh.Clear();
            mesh.name="Rivage";
            mesh.indexFormat=n>65535 ? IndexFormat.UInt32 : IndexFormat.UInt16;
            mesh.vertices=points;
            mesh.colors=colors;
            mesh.uv=uv;
            mesh.uv2=masks;
            mesh.triangles=faces;
            mesh.RecalculateNormals();
            mesh.RecalculateBounds();
            if(fresh) AssetDatabase.CreateAsset(mesh, MeshPath);
            else EditorUtility.SetDirty(mesh);
            var shader=Shader.Find("LifeMoney/Rivage");
            if(shader==null) throw new InvalidDataException("Shader Rivage manquant");
            var mat=AssetDatabase.LoadAssetAtPath<Material>(MaterialPath);
            if(!mat)
            {
                mat=new Material(shader);
                AssetDatabase.CreateAsset(mat,MaterialPath);
            }
            var actor=new GameObject("Rivage");
            actor.AddComponent<MeshFilter>().sharedMesh=mesh;
            actor.AddComponent<MeshRenderer>().sharedMaterial=mat;
            Selection.activeObject=PrefabUtility.SaveAsPrefabAsset(actor,"Assets/Rivage.prefab");
            Object.DestroyImmediate(actor);
            AssetDatabase.SaveAssets();
        }
    }
}
