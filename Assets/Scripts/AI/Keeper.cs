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
        NavMeshAgent agent;
        Vector3 last;
        float until, decision;
        void Start() { agent=GetComponent<NavMeshAgent>(); }
        public void Hear(Vector3 origin,float radius)
        {
            if (mode==Mode.Chase || Vector3.Distance(origin,transform.position)>radius) return;
            last=origin; mode=Mode.Investigate; until=Time.time+7;
        }
        bool Visible(Transform target)
        {
            var origin=transform.position+Vector3.up*1.65f;
            var d=target.position-origin;
            return d.magnitude<15 && Vector3.Angle(transform.forward,d)<56 &&
                !Physics.Linecast(origin,target.position,Explorer.Solid,QueryTriggerInteraction.Ignore);
        }
        void Update()
        {
            if(!agent.isOnNavMesh) return;
            agent.isStopped=!Session.Current.playing;
            if(agent.isStopped) return;
            animator.SetFloat("Speed",agent.velocity.magnitude,.12f,Time.deltaTime);
            if(Time.time<decision) return;
            decision=Time.time+.12f;
            var player=Session.Current.player;
            if(Visible(player.view.transform))
            {
                last=player.transform.position;until=Time.time+4;mode=Mode.Chase;
                if(Vector3.Distance(transform.position,last)<1.45f)
                {
                    mode=Mode.Attack; animator.CrossFadeInFixedTime("Catch",.12f);
                    Session.Current.End(false);return;
                }
            }
            else if(mode==Mode.Chase) mode=Mode.Search;
            if(Time.time>until || mode==Mode.Patrol && !agent.pathPending && agent.remainingDistance<.6f)
            {
                last=patrol[Random.Range(0,patrol.Length)]; mode=Mode.Patrol;until=Time.time+15;
            }
            agent.speed=mode==Mode.Chase?3.7f:1.65f;
            agent.SetDestination(last);
            if(Physics.SphereCast(transform.position+Vector3.up,.26f,transform.forward,out var hit,1.1f,1<<8))
                hit.collider.GetComponentInParent<Fixture>()?.OpenForKeeper();
        }
    }
}
