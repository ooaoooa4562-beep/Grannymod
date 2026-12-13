using UnityEngine;
using UnityEngine.AI;

namespace Nexus
{
    [RequireComponent(typeof(NavMeshAgent))]
    public sealed class Keeper : MonoBehaviour
    {
        public enum Mode { Idle,Patrol,Investigate,Suspicious,Chase,Search,Attack,PlaceTrap,Stunned,Recover }
        public Mode mode;
        public Animator animator;
        public Vector3[] patrol;
        public Fixture trap;
        public Transform face;
        public Vector3 lastSeen {get; private set;}
        NavMeshAgent agent;
        Session game;
        Fixture witness,door;
        Vector3 target,previous;
        float grace,until,decision,noiseScore,nextStep,nextTrap,motionUntil,checkProgress,blockedUntil,nextLook;
        int traps;
        int Rank=>(int)game.state.level;
        bool incapacitated=>mode==Mode.Stunned || mode==Mode.Recover || mode==Mode.Attack;
        public void Begin()
        {
            game=Session.Current;
            agent=GetComponent<NavMeshAgent>();
            agent.enabled=true;
            nextTrap=Time.time+19;
            previous=transform.position;
            noiseScore=0;
            witness=null;
            door=null;
            mode=Mode.Idle;
            until=Time.time+2;
            Play("Stand");
            if(game.state.day>1)
            {
                // Walk away after a catch. Never jump to a new patrol point.
                grace=Time.time+11;
                Go(Mode.Patrol,new Vector3(0,0,9),32);
            }
        }
        public void Play(string clip,float duration=0)
        {
            animator.CrossFadeInFixedTime(clip,.13f,0,0);
            motionUntil=Time.time+duration;
        }
        public bool Visible(Vector3 point)
        {
            if(!isActiveAndEnabled || !game || incapacitated || Time.time<grace)return false;
            var origin=transform.position+Vector3.up*1.67f;
            var d=point-origin;
            return d.magnitude<10+Rank*2.3f &&
                (d.magnitude<1.3f || Vector3.Angle(transform.forward,d)<46+4*Rank) &&
                !Physics.Linecast(origin,point,Explorer.Solid,QueryTriggerInteraction.Ignore);
        }
        public void Witness(Fixture spot)
        {
            if(!Visible(game.player.view.transform.position))return;
            witness=spot;
            lastSeen=game.player.transform.position;
            Go(Mode.Search,lastSeen,16);
        }
        public void Hear(Vector3 origin,float radius,int priority)
        {
            if(!game || incapacitated || mode==Mode.Chase || witness || Time.time<grace)return;
            float reach=radius*(.68f+.16f*Rank)*Session.Transmission(origin,transform.position);
            float distance=(origin-transform.position).magnitude;
            if(distance>reach)return;
            float score=priority*(1.1f-distance/reach);
            if(score<noiseScore && Time.time<until)return;
            noiseScore=score;
            Go(score<.75f?Mode.Suspicious:Mode.Investigate,origin,10);
        }
        void Go(Mode state,Vector3 position,float seconds)
        {
            mode=state;until=Time.time+seconds;
            if(NavMesh.SamplePosition(position,out var hit,1.75f,NavMesh.AllAreas))target=hit.position;
            else target=position;
            if(agent.isOnNavMesh)agent.SetDestination(target);
        }
        void Patrol()
        {
            noiseScore=0;
            witness=null;
            Go(Mode.Patrol,patrol[Random.Range(0,patrol.Length)],35);
        }
        public void Stun()
        {
            if(!isActiveAndEnabled || !game || incapacitated)return;
            mode=Mode.Stunned;until=Time.time+12-1.65f*Rank;
            agent.isStopped=true;
            Play("Fall");
            game.Sound("voice",transform.position);
            Invoke(nameof(Down),.59f);
        }
        void Down(){if(mode==Mode.Stunned)Play("Stun");}
        void Strike()
        {
            agent.isStopped=true;mode=Mode.Attack;
            Play("Attack");game.End(Site.Free);
        }
        void Update()
        {
            if(!game || !agent.isOnNavMesh)return;
            if(mode==Mode.Attack){agent.isStopped=true;return;}
            if(!game.playing) {agent.isStopped=true;return;}
            float now=Time.time;
            if(mode==Mode.Stunned || mode==Mode.Recover)
            {
                if(now<until)return;
                if(mode==Mode.Stunned){mode=Mode.Recover;Play("Rise");until=now+1.05f;return;}
                Go(Mode.Search,transform.position,4);
            }
            agent.isStopped=now<blockedUntil || mode==Mode.Idle || mode==Mode.PlaceTrap;
            float speed=agent.velocity.magnitude;
            animator.SetFloat("Speed",speed,.13f,Time.deltaTime);
            if(speed>.4f && now>nextStep)
            {
                game.Step(transform.position,true,0);
                nextStep=now+Mathf.Clamp(.83f/speed,.27f,.58f);
                if(Mathf.Abs(agent.velocity.y)>.23f && now>motionUntil)
                    Play(agent.velocity.y>0?"Up":"Down",1);
            }
            if(now<decision)return;
            decision=now+.12f;
            var p=game.player;
            if(!p.hidden && Visible(p.view.transform.position))
            {
                if(mode!=Mode.Chase)game.Sound("voice",transform.position);
                witness=null;
                lastSeen=p.transform.position;
                Go(Mode.Chase,lastSeen,7);
                if((transform.position-lastSeen).sqrMagnitude<1.85f){Strike();return;}
            }
            else if(mode==Mode.Chase)Go(Mode.Search,lastSeen,10);
            agent.speed=mode==Mode.Chase?2.24f+Rank*.57f:1.17f+.21f*Rank;
            if(mode==Mode.Idle || mode==Mode.PlaceTrap)
            {
                if(now>until)Patrol();
                return;
            }
            if(now>until || !agent.pathPending && agent.pathStatus!=NavMeshPathStatus.PathComplete && mode!=Mode.Chase)
            { Patrol();return; }
            var origin=transform.position+Vector3.up;
            Vector3 direction=agent.steeringTarget-transform.position;
            if(Physics.SphereCast(origin,.3f,direction.normalized,out var h,1.05f,1<<8,QueryTriggerInteraction.Ignore))
            {
                var f=h.collider.GetComponentInParent<Fixture>();
                if(f && f.kind==Kind.Door && !f.open)
                {
                    if(!f.OpenForKeeper()){Patrol();return;}
                    Play("Open",1);
                    blockedUntil=now+.64f;
                    agent.isStopped=true;door=f;
                    game.Sound("door",f.transform.position);
                }
            }
            else if(door && (transform.position-door.transform.position).sqrMagnitude>6f &&
                    (p.transform.position-door.transform.position).sqrMagnitude>3 && mode!=Mode.Chase)
            {
                door.Set(false,true);game.Sound("door",door.transform.position);Play("Close",1);door=null;
            }
            if(now>checkProgress)
            {
                if((transform.position-previous).sqrMagnitude<.025f && agent.remainingDistance>1.6f)Patrol();
                previous=transform.position;checkProgress=now+2.7f;
            }
            if(agent.pathPending || agent.remainingDistance>.82f || mode==Mode.Chase)return;
            if(witness && p.hidden==witness)
            {
                if((transform.position-lastSeen).sqrMagnitude<3 && !Physics.Linecast(origin,lastSeen+Vector3.up,Explorer.Solid))
                {
                    Play(witness.check);mode=Mode.Attack;agent.isStopped=true;Invoke(nameof(CatchHidden),1.12f);
                }
                return;
            }
            witness=null;
            if(mode==Mode.Search || mode==Mode.Investigate || mode==Mode.Suspicious)
            {
                if(now>nextLook)
                {
                    Play(mode==Mode.Suspicious?"Turn":"Search",2);
                    nextLook=now+2.5f;
                    blockedUntil=now+1.1f;
                    Vector2 offset=Random.insideUnitCircle*3.4f;
                    Go(Mode.Search,target+new Vector3(offset.x,0,offset.y),Mathf.Max(.1f,until-now));
                }
                return;
            }
            if(now>nextTrap && traps<Rank*2)
            {
                mode=Mode.PlaceTrap;Play("Place");until=now+1.6f;nextTrap=now+24;
                Instantiate(trap,transform.position+Vector3.up*.045f,transform.rotation);
                traps++;
            }
            else { mode=Mode.Idle;Play("Look");until=now+Random.Range(.6f,2.6f); }
        }
        void CatchHidden()
        {
            if(!game.playing)return;
            if(witness && game.player.hidden==witness)Strike();
            else Patrol();
        }
    }
}
