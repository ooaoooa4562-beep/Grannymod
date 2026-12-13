using System.Collections;
using UnityEngine;
using UnityEngine.SceneManagement;

namespace Nexus
{
    public sealed class Studio : MonoBehaviour
    {
        public static bool shown;
        float progress;
        IEnumerator Start()
        {
            shown=true;
            var camera=gameObject.AddComponent<Camera>();
            camera.clearFlags=CameraClearFlags.SolidColor;
            camera.backgroundColor=new Color(.018f,.018f,.019f);
            camera.cullingMask=0;
            var load=SceneManager.LoadSceneAsync("Ashwick");
            load.allowSceneActivation=false;
            float begin=Time.realtimeSinceStartup;
            while(load.progress<.9f || Time.realtimeSinceStartup-begin<2.35f)
            {
                progress=Mathf.Min(load.progress/.9f,(Time.realtimeSinceStartup-begin)/2.35f);
                yield return null;
            }
            load.allowSceneActivation=true;
        }
        void OnGUI()
        {
            if(Event.current.type!=EventType.Repaint)return;
            float unit=Screen.height/720f;
            float fade=Mathf.Min(1,Mathf.Min(progress,1-progress)*6);
            var text=new GUIStyle(GUI.skin.label){alignment=TextAnchor.MiddleCenter,fontSize=(int)(49*unit)};
            GUI.color=new Color(.9f,.82f,.7f,fade);
            GUI.Label(new Rect(0,0,Screen.width,Screen.height),"N E X U S    P R O D U C T I O N",text);
            GUI.color=new Color(.64f,.18f,.09f,fade);
            float span=unit*Mathf.SmoothStep(16,336,progress);
            GUI.DrawTexture(new Rect(Screen.width*.5f-span*.5f,Screen.height*.58f,span,2*unit),Texture2D.whiteTexture);
        }
    }
}
