using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;
using UnityEngine.SceneManagement;

namespace Nexus.Editor
{
    public static partial class Estate
    {
        static void Finish(Camera eye,UniversalRendererData renderer)
        {
            renderer.postProcessData=AssetDatabase.LoadAssetAtPath<PostProcessData>(
                "Packages/com.unity.render-pipelines.universal/Runtime/Data/PostProcessData.asset");
            var ao=ScriptableObject.CreateInstance<ScreenSpaceAmbientOcclusion>();
            ao.name="Interior shadows";ao.SetActive(false);
            AssetDatabase.AddObjectToAsset(ao,renderer);
            renderer.rendererFeatures.Add(ao);
            game.occlusion=ao;
            EditorUtility.SetDirty(renderer);
            eye.gameObject.AddComponent<UniversalAdditionalCameraData>().renderPostProcessing=true;
            var volume=game.gameObject.AddComponent<Volume>();
            volume.isGlobal=true;
            var profile=ScriptableObject.CreateInstance<VolumeProfile>();
            AssetDatabase.CreateAsset(profile,"Assets/Materials/Dusk.asset");
            var vignette=profile.Add<Vignette>();
            vignette.intensity.Override(.35f);
            vignette.smoothness.Override(.56f);
            AssetDatabase.AddObjectToAsset(vignette,profile);
            EditorUtility.SetDirty(profile);volume.sharedProfile=profile;
            var torch=game.player.torch=Group("Torch",eye.transform,V(0,-.1f,.08f)).gameObject.AddComponent<Light>();
            torch.type=LightType.Spot;torch.range=13;torch.spotAngle=53;torch.intensity=9;torch.enabled=false;
            var dust=Group("Motes",eye.transform,V(0,0,1.8f)).gameObject.AddComponent<ParticleSystem>();
            dust.Stop(true,ParticleSystemStopBehavior.StopEmittingAndClear);
            var main=dust.main;main.startLifetime=6;main.startSize=.006f;main.startSpeed=.04f;main.maxParticles=58;
            main.simulationSpace=ParticleSystemSimulationSpace.World;main.playOnAwake=true;
            var shape=dust.shape;shape.shapeType=ParticleSystemShapeType.Sphere;shape.radius=1.92f;
            var emission=dust.emission;emission.rateOverTime=9;
            dust.GetComponent<ParticleSystemRenderer>().sharedMaterial=plaster;
            var lighting=new LightingSettings {bakedGI=true,lightmapResolution=7,lightmapMaxSize=1024,
                indirectSampleCount=32,directSampleCount=16,environmentSampleCount=32};
            AssetDatabase.CreateAsset(lighting,"Assets/Scenes/Dusk.lighting");
            Lightmapping.lightingSettings=lighting;
        }
        [MenuItem("Nexus/Bake lighting and visibility")]
        public static void Bake()
        {
            if(SceneManager.GetActiveScene().path!=Path)EditorSceneManager.OpenScene(Path);
            StaticOcclusionCulling.Compute();
            if(!Lightmapping.Bake())throw new System.InvalidOperationException("Lightmap baking failed");
            EditorSceneManager.SaveOpenScenes();
        }
    }
}
