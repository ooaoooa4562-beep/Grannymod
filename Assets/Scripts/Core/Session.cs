using UnityEngine;
using System.Collections;

namespace Nexus
{
    public sealed partial class Session : MonoBehaviour
    {
        public static Session Current { get; private set; }
        public Explorer player;
        public Keeper keeper;
        public Vector3 start;
        public bool playing;
        public int day = 1;
        public string message;
        public float messageUntil;
        public float fade;
        public string caption;
        public void Hint(string text) { message = text; messageUntil = Time.time + 3; }

        void Awake() { Current = this; }
        void Start()
        {
            player.Respawn(start);
            playing = true;
        }
        public void End(bool won)
        {
            if (!playing) return;
            playing = false;
            StartCoroutine(Transition(won));
        }
        IEnumerator Transition(bool won)
        {
            yield return new WaitForSeconds(.65f);
            while (fade < 1) { fade += Time.deltaTime; yield return null; }
            caption = won ? "Escaped" : day >= 5 ? "Game Over" : "Day " + ++day;
            if (won || caption == "Game Over") yield break;
            player.Respawn(start);
            yield return new WaitForSeconds(2);
            caption = "";
            while (fade > 0) { fade -= Time.deltaTime; yield return null; }
            playing = true;
        }
        void OnGUI()
        {
            var r = new Rect(0,0,Screen.width, Screen.height);
            GUI.color = new Color(0,0,0,fade);
            GUI.DrawTexture(r, Texture2D.whiteTexture);
            GUI.color = Color.white;
            var style = new GUIStyle(GUI.skin.label) {alignment=TextAnchor.MiddleCenter, fontSize=Screen.height/24};
            GUI.Label(r, fade > 0 ? caption : "+\n" + (Time.time < messageUntil ? message : player.prompt),style);
        }
    }
}
