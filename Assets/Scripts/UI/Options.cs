using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;
using System;
using System.Linq;

namespace Nexus
{
    [Serializable]
    public sealed class Options
    {
        public int preset=1, fps=60, shadows=1, textures=1;
        public float scale=.85f, sensitivity=1, size=1, music=.65f, effects=.88f;
        public bool ru,vibration=true,soft;
        public Level level=Level.Normal;
        public static Options Load()=>PlayerPrefs.HasKey("options")?
            JsonUtility.FromJson<Options>(PlayerPrefs.GetString("options")):
            new Options {ru=Application.systemLanguage==SystemLanguage.Russian};
        public void Save(){PlayerPrefs.SetString("options",JsonUtility.ToJson(this));PlayerPrefs.Save();}
    }
    public sealed partial class Session
    {
        public ScreenSpaceAmbientOcclusion occlusion;
        Light[] lights;
        float nextLights,interval;
        int frames;
        UniversalRenderPipelineAsset pipeline;
        void Apply()
        {
            Lex.ru=options.ru;
            int hz=(int)Math.Round(Screen.currentResolution.refreshRateRatio.value);
            Application.targetFrameRate=hz>0?Math.Min(options.fps,hz):options.fps;
            QualitySettings.vSyncCount=0;
            QualitySettings.globalTextureMipmapLimit=2-options.textures;
            pipeline=GraphicsSettings.currentRenderPipeline as UniversalRenderPipelineAsset;
            if(pipeline)
            {
                pipeline.renderScale=options.scale;
                pipeline.shadowDistance=options.shadows*12;
                pipeline.mainLightShadowmapResolution=512<<options.shadows;
            }
            if(occlusion)occlusion.SetActive(options.preset>=2);
            bool dark=state.level>=Level.Extreme;
            RenderSettings.fog=true;RenderSettings.fogMode=FogMode.ExponentialSquared;
            RenderSettings.fogColor=dark?new Color(.046f,.036f,.05f):new Color(.13f,.16f,.2f);
            RenderSettings.fogDensity=dark?.073f:.032f;
            player.view.backgroundColor=RenderSettings.fogColor;
            player.view.clearFlags=CameraClearFlags.SolidColor;
            lights=FindObjectsByType<Light>(FindObjectsSortMode.None).Where(l=>l.type==LightType.Point).ToArray();
            options.Save();
        }
        void Adapt()
        {
            if(Time.unscaledTime>=nextLights)
            {
                nextLights=Time.unscaledTime+.22f;
                Vector3 eye=player.view.transform.position;
                Array.Sort(lights,(a,b)=>(a.transform.position-eye).sqrMagnitude.CompareTo((b.transform.position-eye).sqrMagnitude));
                for(int i=0;i<lights.Length;i++)
                {
                    lights[i].enabled=i<2+options.preset;
                    if(lights[i].enabled)lights[i].intensity=UnityEngine.Random.value>.95f?.68f:state.level==Level.Nightmare?2:4.4f;
                }
            }
            if(!pipeline || !playing)return;
            frames++;interval+=Time.unscaledDeltaTime;
            if(interval<2)return;
            float rate=frames/interval;
            float target=Application.targetFrameRate;
            float delta=rate<target*.86f?-.05f:rate>=target*.97f?.025f:0;
            if(delta!=0)pipeline.renderScale=Mathf.Clamp(pipeline.renderScale+delta,.55f,options.scale);
            frames=0;interval=0;
        }
    }
}
