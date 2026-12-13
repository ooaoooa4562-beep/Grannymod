using UnityEngine;
using UnityEngine.AI;
using System.Linq;

namespace Nexus
{
    public enum Kind { Door, Cupboard, Mechanism, Hide, Television, Clock, Window, Trap, Bell, Drawer }
    public sealed class Fixture : MonoBehaviour
    {
        public Site site;
        public Kind kind;
        public Vector3 slide, lookout, pivot;
        public bool open;
        public bool witnessed;
        public Transform moving;
        public GameObject barrier;
        public string check="Search";
        Vector3 rest;
        float fraction, nextSound;
        public bool Moving=>fraction>.01f && fraction<.99f;
        Session Game=>Session.Current;
        public bool Locked=>!Game.state.Ready(site);
        void Awake() { if(moving)rest=moving.localPosition; }
        public string Label()
        {
            var state=Game.state;
            string title=Lex.Text(name);
            if(Locked)
            {
                var id=Progress.Needs[site].FirstOrDefault(i=>!state.Has(i));
                return title+" · "+(id!=Relic.None ? Lex.Item(id) : Lex.Text("Code"));
            }
            if(site>=Site.Front && state.Missing(site)!=Site.Free) return title+" · "+Lex.Text(state.Missing(site).ToString());
            return title;
        }
        public void Use(Explorer user)
        {
            var state=Game.state;
            if(kind==Kind.Hide) { user.Hide(this);return; }
            if(kind==Kind.Trap)
            {
                Game.Sound("click",transform.position,4);
                gameObject.SetActive(false);
                return;
            }
            if(kind==Kind.Bell)
            {
                Game.Sound("impact",transform.position,24,6);
                if((transform.position-Game.keeper.transform.position).sqrMagnitude<25)Game.keeper.Stun();
                return;
            }
            if(kind==Kind.Window)
            {
                if(!user.item) { Game.Hint(Lex.Text("Throw"));return; }
                Break();return;
            }
            if(Locked)
            {
                if(user.item && state.Accepts(site,user.item.id))
                {
                    var id=user.item.id;
                    state.Install(id);
                    user.Consume();
                    Game.Sound("click",transform.position,4);
                    if(id==Relic.Hammer && barrier)barrier.SetActive(false);
                    if(site==Site.Memorial && state.Ready(site))Game.Hint(Lex.Text("Bonus"));
                    Game.Save();
                }
                if(Locked)
                {
                    if(state.NeedsCode(site))Game.Keypad(this);
                    else Game.Hint(Label());
                    return;
                }
            }
            if(site>=Site.Front)
            {
                if(!state.Won(site))
                {
                    Game.Hint(Label());
                    if(site==Site.Front && !state.Ready(Site.Alarm))Game.Sound("alarm",transform.position,35,8);
                    return;
                }
                Set(true);
                Game.End(site); return;
            }
            if(kind==Kind.Mechanism && open) { Game.Hint(Lex.Text("Done"));return; }
            if(open && Occupied())return;
            Set(!open);
        }
        public void Break()
        {
            Game.Sound("glass",transform.position,27,7);
            gameObject.SetActive(false);
        }
        bool Occupied()
        {
            if(kind!=Kind.Door)return false;
            var p=transform.position;
            return (Game.player.transform.position-p).sqrMagnitude<.82f ||
                (Game.keeper.transform.position-p).sqrMagnitude<1.3f;
        }
        public void Set(bool value,bool silent=false)
        {
            open=value;
            var obstacle=GetComponent<NavMeshObstacle>();
            if(obstacle)obstacle.enabled=!open && Locked;
            if(!silent)
                Game.Sound(kind==Kind.Door?"door":"click",transform.position,kind==Kind.Door?10:4);
            if(kind==Kind.Television && moving)moving.gameObject.SetActive(value);
            if(silent)Animate(true);
        }
        public bool OpenForKeeper()
        {
            if(kind!=Kind.Door || site>=Site.Front || Locked)return false;
            if(!open)open=true;
            return true;
        }
        void Animate(bool snap)
        {
            if(!moving || kind==Kind.Television)return;
            var goal=open ? 1f : 0f;
            if(!snap && fraction==goal)return;
            fraction=snap?goal:Mathf.MoveTowards(fraction,goal,Time.deltaTime*1.75f);
            float t=Mathf.SmoothStep(0,1,fraction);
            moving.localPosition=rest+slide*t;
            moving.localRotation=Quaternion.Euler(0,pivot.y*t,pivot.z*t);
        }
        void Update()
        {
            Animate(false);
            if(!Game.playing || Time.time<nextSound)return;
            if(kind==Kind.Clock && open || kind==Kind.Television && open)
            {
                bool tv=kind==Kind.Television;
                Game.Sound(tv?"voice":"tick",transform.position,tv?20:6,tv?5:1);
                nextSound=Time.time+(tv?1.6f:1);
            }
        }
    }
}
