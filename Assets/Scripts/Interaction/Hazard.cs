using UnityEngine;

namespace Nexus
{
    public sealed class Hazard : MonoBehaviour
    {
        public enum Type { Snare, Boards, Spider, Rat, Rubble, Alarm, Rot, Steam }
        public Type type;
        public Transform moving;
        float cooldown;
        void Update()
        {
            if(moving && (type==Type.Spider || type==Type.Rat))
                moving.localPosition=Vector3.right*Mathf.Sin(Time.time*2)*.38f;
        }
        void OnTriggerEnter(Collider other)
        {
            var g=Session.Current;
            if(!g.playing || !other.GetComponent<Explorer>() || Time.time<cooldown)return;
            cooldown=Time.time+3;
            var p=g.player;
            if(type==Type.Boards)
                g.Sound("creak",transform.position,p.crouching?3:14);
            else if(type==Type.Alarm)
            {
                if(!g.state.Ready(Site.Alarm) && !p.crouching)g.Sound("alarm",transform.position,31,7);
            }
            else if(type==Type.Rubble || type==Type.Rot)
            {
                if(p.crouching)return;
                if(moving && moving.TryGetComponent<Rigidbody>(out var body))body.isKinematic=false;
                g.Sound("impact",transform.position,17);
                if(type==Type.Rot)p.slowUntil=Time.time+1.8f;
                enabled=false;
            }
            else
            {
                if((type==Type.Rat || type==Type.Spider) && p.torch.enabled)return;
                p.slowUntil=Time.time+(type==Type.Snare?3:1.2f);
                g.Sound(type==Type.Snare?"snap":"rustle",transform.position,17,6);
                if(type==Type.Snare)gameObject.SetActive(false);
            }
        }
    }
}
