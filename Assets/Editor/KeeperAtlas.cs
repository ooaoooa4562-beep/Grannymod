using System.Collections.Generic;
using UnityEngine;
using UnityEditor;

namespace Nexus.Editor
{
    public static partial class Estate
    {
        // Detached sculpted surfaces have separate vertex indices. Each submesh
        // therefore maps to its own swatch without duplicating skin weights.
        public static void Atlas(SkinnedMeshRenderer renderer)
        {
            var mesh=Object.Instantiate(renderer.sharedMesh);
            var parts=renderer.sharedMaterials;
            var tex=new Texture2D(256,256,TextureFormat.RGBA32,true);
            var rng=new System.Random(161);
            var uv=new Vector2[mesh.vertexCount];
            var positions=mesh.vertices;
            var indices=new List<int>();
            int cols=Mathf.CeilToInt(Mathf.Sqrt(mesh.subMeshCount));
            int tile=tex.width/cols;
            for(int i=0;i<mesh.subMeshCount;i++)
            {
                int x=i%cols*tile,y=i/cols*tile;
                var mat=parts[i];
                var color=mat?mat.color:Color.gray;
                if(QualitySettings.activeColorSpace==ColorSpace.Linear)color=color.gamma;
                for(int v=0;v<tile;v++)for(int u=0;u<tile;u++)
                {
                    float grime=Mathf.PerlinNoise(u*.14f+i,v*.12f);
                    float shade=.78f+grime*.26f+(float)rng.NextDouble()*.12f;
                    tex.SetPixel(x+u,y+v,new Color(color.r*shade,color.g*shade,color.b*shade));
                }
                var tris=mesh.GetTriangles(i);
                foreach(int vertex in tris)
                {
                    var p=positions[vertex];
                    uv[vertex]=new Vector2(x+tile*(.5f+.32f*Mathf.Sin(p.x*31+p.z*17)),
                        y+tile*(.5f+.32f*Mathf.Sin(p.y*23+p.z*7)))/tex.width;
                }
                indices.AddRange(tris);
            }
            tex.Apply(true);tex.wrapMode=TextureWrapMode.Clamp;
            mesh.uv=uv;mesh.subMeshCount=1;mesh.SetTriangles(indices,0);
            mesh.name="Keeper";tex.name="Garments";
            AssetDatabase.CreateAsset(mesh,"Assets/Models/KeeperSkin.asset");
            AssetDatabase.CreateAsset(tex,"Assets/Textures/Garments.asset");
            var material=Paint("Keeper",Color.white);material.mainTexture=tex;
            EditorUtility.SetDirty(material);
            renderer.sharedMesh=mesh;renderer.sharedMaterials=new[]{material};
        }
    }
}
