using System.Collections.Generic;
using Unity.AI.Navigation;
using UnityEngine;
using UnityEngine.AI;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine.SceneManagement;

namespace Nexus.Editor
{
    public static partial class Estate
    {
        public const string Path="Assets/Scenes/Ashwick.unity";
        static Session game;
        static readonly Dictionary<string,Material> paints=new Dictionary<string,Material>();
        [InitializeOnLoadMethod]
        static void Auto()
        {
            if (!Application.isBatchMode)
                EditorApplication.delayCall+=()=> {
                    if (!System.IO.File.Exists(Path) && !EditorApplication.isPlayingOrWillChangePlaymode &&
                        !SceneManager.GetActiveScene().isDirty) Generate();
                };
        }
        [MenuItem("Nexus/Generate Ashwick")]
        public static void Generate()
        {
            if(!Application.isBatchMode && !EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) return;
            var scene=EditorSceneManager.NewScene(NewSceneSetup.EmptyScene,NewSceneMode.Single);
            paints.Clear();
            var renderer=ScriptableObject.CreateInstance<UniversalRendererData>();
            AssetDatabase.CreateAsset(renderer,"Assets/Materials/Forward.asset");
            var pipeline=UniversalRenderPipelineAsset.Create(renderer);
            pipeline.maxAdditionalLightsCount=3;
            AssetDatabase.CreateAsset(pipeline,"Assets/Materials/Ashwick.asset");
            GraphicsSettings.defaultRenderPipeline=pipeline;
            QualitySettings.renderPipeline=pipeline;
            game=new GameObject("NEXUS PRODUCTION").AddComponent<Session>();
            Build();
            var player=game.player=new GameObject("Escapee").AddComponent<Explorer>();
            player.transform.position=game.start;
            player.gameObject.layer=10;
            var cc=player.GetComponent<CharacterController>();
            cc.radius=.29f;cc.height=1.76f;cc.center=Vector3.up*.88f;cc.stepOffset=.34f;cc.skinWidth=.032f;
            var eye=player.view=new GameObject("Eyes").AddComponent<Camera>();
            eye.transform.SetParent(player.transform,false);
            eye.transform.localPosition=Vector3.up*1.59f;eye.nearClipPlane=.045f;
            eye.farClipPlane=75;eye.fieldOfView=71;eye.tag="MainCamera";
            eye.gameObject.AddComponent<AudioListener>();
            var moon=new GameObject("Moon").AddComponent<Light>();
            moon.type=LightType.Directional;moon.intensity=.62f;moon.color=new Color(.71f,.82f,1);
            moon.transform.rotation=Quaternion.Euler(40,-24,0);moon.shadows=LightShadows.Soft;
            RenderSettings.ambientMode=AmbientMode.Flat;
            RenderSettings.ambientLight=new Color(.49f,.51f,.57f);
            Physics.SyncTransforms();
            var surface=game.gameObject.AddComponent<NavMeshSurface>();
            surface.useGeometry=NavMeshCollectGeometry.PhysicsColliders;
            surface.layerMask=1; surface.overrideVoxelSize=true;surface.voxelSize=.065f;
            surface.BuildNavMesh();
            if(!surface.navMeshData) throw new System.InvalidOperationException("NavMesh bake failed");
            AssetDatabase.CreateAsset(surface.navMeshData,"Assets/Scenes/AshwickNav.asset");
            AssetDatabase.SaveAssets();
            if(!EditorSceneManager.SaveScene(scene,Path)) throw new System.IO.IOException(Path);
            EditorBuildSettings.scenes=new[]{new EditorBuildSettingsScene(Path,true)};
        }
        public static Material Coat(Material m)=>m?Paint("Keeper_"+m.name,m.color):Paint("Keeper_Linen",Color.gray);
        static Material Paint(string key,Color color)
        {
            if(paints.TryGetValue(key,out var cached))return cached;
            var m=new Material(Shader.Find("Universal Render Pipeline/Lit")) {name=key,color=color,enableInstancing=true};
            m.SetFloat("_Smoothness",.16f);
            AssetDatabase.CreateAsset(m,"Assets/Materials/"+key+".mat");
            return paints[key]=m;
        }
        static Vector3 V(float x,float y,float z)=>new Vector3(x,y,z);
        static GameObject Box(string name,Vector3 p,Vector3 size,Material m,Transform parent=null,int layer=0,PrimitiveType shape=PrimitiveType.Cube)
        {
            var o=GameObject.CreatePrimitive(shape);o.name=name;
            o.transform.SetParent(parent,false);o.transform.localPosition=p;o.transform.localScale=size;
            o.layer=layer;o.GetComponent<Renderer>().sharedMaterial=m;
            if(layer==0)o.isStatic=true;
            return o;
        }
        static void Build()
        {
            var wood=Paint("Oak",new Color(.46f,.33f,.22f));
            var iron=Paint("Iron",Color.gray);
            Box("Boards",V(0,-.1f,0),V(10,.2f,20),wood);
            foreach(int s in new[]{-1,1})
            {
                Box("Wall",V(s*5,1.6f,0),V(.2f,3.2f,20),iron);
                Box("Wall",V(0,1.6f,s*10),V(10,3.2f,.2f),iron);
                Box("Partition",V(s*2.95f,1.6f,0),V(4.1f,3.2f,.2f),iron);
            }
            foreach(int z in new[]{0,9})
            {
                var f=new GameObject(z==0?"Bedroom":"Front gate").AddComponent<Fixture>();
                f.exit=z==9;f.transform.position=V(-.9f,0,z);
                Box("Door",V(.9f,1.2f,0),V(1.8f,2.4f,.1f),wood,f.transform,8);
            }
            var key=Box("Brass key",V(2,.45f,-5),V(.3f,.08f,.12f),Paint("Brass",Color.yellow),null,9);
            key.AddComponent<Pickup>();
            game.start=V(0,.08f,-7);
            game.keeper=RigBuilder.Build(V(0,.04f,5));
            game.keeper.patrol=new[]{V(3,0,4),V(-3,0,7),V(-2,0,-4)};
        }
    }
}
