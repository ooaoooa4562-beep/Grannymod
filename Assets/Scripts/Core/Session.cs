using UnityEngine;
using UnityEngine.AI;
using UnityEngine.SceneManagement;
using System.Collections;

namespace Nexus
{
    public sealed partial class Session : MonoBehaviour
    {
        public static Session Current {get; private set;}
        public Explorer player;
        public Keeper keeper;
        public Vector3 start;
        public Transform[] sockets;
        public Pickup[] models;
        public Progress state=new Progress();
        public Options options;
        public bool playing;
        public string message,caption="";
        public float messageUntil,fade;
        public void Hint(string text){message=text;messageUntil=Time.time+3;}
        void Awake()
        {
            Current=this;Time.timeScale=1;
            options=Options.Load();
            Lex.ru=options.ru;
            state.level=options.level;
            keeper.GetComponent<NavMeshAgent>().enabled=false;
            InitSound();
        }
        void Start()
        {
            Apply();
            keeper.Play("Idle");
            menu=Studio.shown?Page.Home:Page.Splash;
            StartCoroutine(Intro());
        }
        IEnumerator Intro()
        {
            yield return new WaitForSecondsRealtime(1.65f);
            if(menu==Page.Splash)menu=Page.Home;
            while(menu==Page.Home)
            {
                yield return new WaitForSecondsRealtime(8);
                if(menu!=Page.Home)yield break;
                keeper.Play("Sit");
                yield return new WaitForSecondsRealtime(1.28f);
                if(menu==Page.Home)keeper.Play("Stand");
            }
        }
        public void Begin(bool resume)
        {
            var save=resume?Journal.Read():null;
            if(resume && save==null){Hint(Lex.Text("No save"));return;}
            state=save!=null ? save.progress : new Progress {level=options.level,seed=System.Guid.NewGuid().GetHashCode()};
            var deck=SpawnManager.Deal(state.seed,Map.Locks());
            for(int i=0;i<sockets.Length;i++)
            {
                var id=deck[i];
                if(id==Relic.None || state.Has(id))continue;
                var p=sockets[i].position;
                var loot=Instantiate(models[(int)id-1],p,sockets[i].rotation);
                loot.home=p;
                if(save!=null)save.Restore(loot);
            }
            foreach(var f in FindObjectsByType<Fixture>(FindObjectsSortMode.None))
            {
                if(f.barrier && state.Has(Relic.Hammer))f.barrier.SetActive(false);
                if(f.site!=Site.Free && !f.Locked && f.site<Site.Front)f.Set(true,true,true);
            }
            keeper.gameObject.SetActive(state.level!=Level.Practice);
            if(keeper.gameObject.activeSelf)keeper.Begin();
            menu=Page.None;
            Apply();
            StartCoroutine(Wake());
        }
        IEnumerator Wake()
        {
            fade=1;
            player.Respawn(start);
            caption=Lex.Text("Day")+" "+state.day;
            yield return new WaitForSeconds(1.6f);
            caption="";
            while(fade>0){fade=Mathf.Max(0,fade-Time.deltaTime);yield return null;}
            playing=true;
            CaptureMouse(true);Save();
        }
        public void End(Site route)
        {
            if(!playing)return;
            playing=false;menu=Page.Film;
            StartCoroutine(Finale(route));
        }
        IEnumerator Finale(Site route)
        {
            var eye=player.view.transform;
            bool lost=route==Site.Free;
            var begin=eye.position;
            bool startled=false;
            if(lost)
            {
                keeper.Play("Catch");
                #if UNITY_ANDROID
                if(options.vibration && !options.soft)Handheld.Vibrate();
                #endif
                Sound("scare",begin,0,0,options.soft?.18f:1f);
                player.Release(false,false);
            }
            else Sound(route==Site.Car?"engine":"door",begin,19);
            float length=lost?1.8f:3.2f;
            for(float t=0;t<1;t+=Time.deltaTime/length)
            {
                if(lost)
                {
                    if(!options.soft)
                    {
                        var head=keeper.face.position+Vector3.up*.13f;
                        eye.position=Vector3.Lerp(begin,head+keeper.transform.forward*.42f,Mathf.SmoothStep(0,1,t*1.9f));
                        eye.LookAt(head);
                        if(t>.39f && !startled){keeper.Play("Scare");startled=true;}
                    }
                }
                else
                {
                    switch(route)
                    {
                        case Site.Front:eye.position=begin+Vector3.back*(t*5)+Vector3.up*(.06f*Mathf.Sin(28*t));eye.LookAt(eye.position+Vector3.back);break;
                        case Site.Gate:eye.position=begin+Vector3.forward*(t*6);eye.rotation=Quaternion.Euler(-24*t,180*t*t,0);break;
                        case Site.Car:eye.position=Vector3.Lerp(begin,new Vector3(-8,-2.32f,-10),Mathf.Clamp01(4*t))+Vector3.back*10*t*t;eye.LookAt(eye.position+Vector3.back);break;
                        case Site.Tunnel:eye.position=begin+(Vector3.forward*5+Vector3.up*1.4f)*t;eye.rotation=Quaternion.Euler(-50*t,0,4*Mathf.Sin(23*t));break;
                    }
                }
                fade=Mathf.Clamp01((t-.61f)*2.6f);
                yield return null;
            }
            fade=1;
            if(lost && state.NextDay())
            {
                menu=Page.None;
                if(keeper.isActiveAndEnabled)keeper.Begin();
                Save();
                yield return Wake();
                yield break;
            }
            if(lost)
            {
                keeper.Play("Look");
                eye.position=keeper.transform.position+keeper.transform.forward*2+Vector3.up*.2f;
                eye.LookAt(keeper.face.position);
                Sound("thunder",eye.position);
                for(float t=0;t<1;t+=Time.deltaTime*.55f)
                {
                    fade=1-.75f*Mathf.Sin(t*Mathf.PI);
                    eye.Rotate(0,0,Time.deltaTime*38);yield return null;
                }
            }
            Journal.Clear();
            caption=lost?"GAME OVER":Lex.Text("Escaped")+" · "+Lex.Text(route.ToString());
            menu=Page.Result;CaptureMouse(false);
        }
        void Update()
        {
            Controls();Ambience();Adapt();
            if(menu==Page.Home || menu==Page.Splash || menu==Page.Help || menu==Page.Credits || menu==Page.Difficulty || menu==Page.Extras || menu==Page.Settings && !paused)
            {
                var t=keeper.transform;var cam=player.view.transform;
                cam.position=t.position+t.forward*3.2f+Vector3.up*(1.4f+.045f*Mathf.Sin(Time.time));
                cam.LookAt(t.position+Vector3.up*1.21f+t.right*.95f);
            }
        }
        public void Restart()
        {
            Time.timeScale=1;CaptureMouse(false);
            SceneManager.LoadScene(SceneManager.GetActiveScene().name);
        }
        void OnApplicationPause(bool pause){if(pause && playing){Save();Pause();}}
        void OnApplicationQuit(){if(playing)Save();}
        public void Save()=>Journal.Write(state);
    }
}
