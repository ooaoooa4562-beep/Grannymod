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
        public const string Intro="Assets/Scenes/Studio.unity";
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
            foreach(string folder in new[]{"Materials","Animations","Prefabs"})
                if(!AssetDatabase.IsValidFolder("Assets/"+folder))AssetDatabase.CreateFolder("Assets",folder);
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
            Finish(eye,renderer);
            var moon=new GameObject("Moon").AddComponent<Light>();
            moon.type=LightType.Directional;moon.intensity=.62f;moon.color=new Color(.71f,.82f,1);
            moon.transform.rotation=Quaternion.Euler(40,-24,0);moon.shadows=LightShadows.Soft;
            RenderSettings.ambientMode=AmbientMode.Flat;
            RenderSettings.ambientLight=new Color(.49f,.51f,.57f);
            Physics.SyncTransforms();
            var surface=game.gameObject.AddComponent<NavMeshSurface>();
            surface.useGeometry=NavMeshCollectGeometry.PhysicsColliders;
            surface.layerMask=1 | (1<<12); surface.overrideVoxelSize=true;surface.voxelSize=.065f;
            surface.BuildNavMesh();
            if(!surface.navMeshData) throw new System.InvalidOperationException("NavMesh bake failed");
            AssetDatabase.CreateAsset(surface.navMeshData,"Assets/Scenes/AshwickNav.asset");
            AssetDatabase.SaveAssets();
            if(!EditorSceneManager.SaveScene(scene,Path)) throw new System.IO.IOException(Path);
            EditorBuildSettings.scenes=new[]{new EditorBuildSettingsScene(Intro,true),new EditorBuildSettingsScene(Path,true)};
        }
        static Material Paint(string key,Color color)
        {
            if(paints.TryGetValue(key,out var cached))return cached;
            var m=new Material(Shader.Find("Universal Render Pipeline/Lit")) {name=key,color=color,enableInstancing=true};
            m.SetFloat("_Smoothness",.16f);
            var texture=AssetDatabase.LoadAssetAtPath<Texture2D>("Assets/Textures/"+key+".png");
            if(texture)m.mainTexture=texture;
            AssetDatabase.CreateAsset(m,"Assets/Materials/"+key+".mat");
            return paints[key]=m;
        }
        static Vector3 V(float x,float y,float z)=>new Vector3(x,y,z);
        static GameObject Box(string name,Vector3 p,Vector3 size,Material m,Transform parent=null,int layer=0,PrimitiveType shape=PrimitiveType.Cube)
        {
            var o=GameObject.CreatePrimitive(shape);o.name=name;
            o.transform.SetParent(parent,false);o.transform.localPosition=p;o.transform.localScale=size;
            o.layer=layer;o.GetComponent<Renderer>().sharedMaterial=m;
            // Include solid furniture in the navigation bake while keeping hinged parts out.
            if(layer==8 && parent && parent.TryGetComponent<Fixture>(out var fixture) &&
               (fixture.kind==Kind.Hide || fixture.site==Site.Car || fixture.kind==Kind.Television))
                o.layer=12;
            if(layer==0)GameObjectUtility.SetStaticEditorFlags(o,StaticEditorFlags.BatchingStatic|StaticEditorFlags.OccludeeStatic|StaticEditorFlags.OccluderStatic|StaticEditorFlags.ContributeGI);
            if(layer==2)Object.DestroyImmediate(o.GetComponent<Collider>());
            return o;
        }
    }
}
