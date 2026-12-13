using UnityEngine;

namespace Nexus
{
    public sealed partial class Session
    {
        public SoundBank bank;
        AudioSource[] pool;
        AudioSource music;
        int cursor;
        float thunder,breath;
        AudioSource Channel(bool spatial)
        {
            var s=new GameObject("Audio").AddComponent<AudioSource>();
            s.transform.SetParent(transform);s.playOnAwake=false;
            s.outputAudioMixerGroup=bank.output;
            s.spatialBlend=spatial?1:0;s.rolloffMode=AudioRolloffMode.Linear;
            s.minDistance=1;s.dopplerLevel=0;
            return s;
        }
        void InitSound()
        {
            pool=new AudioSource[18];
            for(int i=0;i<pool.Length;i++)pool[i]=Channel(true);
            music=Channel(false);music.loop=true;
        }
        void Ambience()
        {
            bool chase=playing && keeper.mode==Keeper.Mode.Chase;
            var clip=bank.Get(chase?"chase":"menu");
            if(music.clip!=clip){music.clip=clip;music.Play();}
            music.volume=options.music*(playing && !chase?.13f:.55f);
            if(!playing)return;
            var pos=player.transform.position;
            if(Time.time>thunder)
            {
                thunder=Time.time+Random.Range(7,15);
                Sound(Random.value<.4?"thunder":"wind",pos+Vector3.forward*5,0);
            }
            if(Time.time>breath)
            {
                breath=Time.time+(chase?3.8f:9);
                Sound("breath",pos,0,0,chase?.46f:.13f);
            }
        }
        public void Step(Vector3 p,bool pursuer,float radius)
        {
            string surface=p.z>14?"grass":p.y<-.4f?"stone":"wood";
            string id=Mathf.Abs(p.z)<4.6f && Mathf.Abs(p.x)<3 && Random.value<.38f?"creak":surface+Random.Range(0,3);
            Sound(id,p,pursuer?0:radius,2,pursuer?.96f:.56f);
        }
        public static float Transmission(Vector3 a,Vector3 b)
        {
            float mult=Mathf.Pow(.64f,Mathf.Floor(Mathf.Abs(a.y-b.y)/Map.Rise));
            if(Physics.Linecast(a+Vector3.up*.45f,b+Vector3.up*.45f,Explorer.Solid,QueryTriggerInteraction.Ignore))mult*=.54f;
            return mult;
        }
        public void Sound(string id,Vector3 p,float radius=0,int priority=3,float gain=.8f)
        {
            if(pool==null)return;
            var s=pool[cursor++%pool.Length];
            s.transform.position=p;s.maxDistance=Mathf.Max(16,radius*1.6f);
            s.pitch=Random.Range(.91f,1.09f)*(state.level==Level.Nightmare?.78f:1f);
            s.volume=options.effects*gain*Transmission(p,player.transform.position);
            s.clip=bank.Get(id);s.Play();
            if(playing && radius>0 && keeper.isActiveAndEnabled)keeper.Hear(p,radius,priority);
        }
    }
}
