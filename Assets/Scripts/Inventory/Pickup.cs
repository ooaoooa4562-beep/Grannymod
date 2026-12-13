using UnityEngine;

namespace Nexus
{
    [RequireComponent(typeof(Rigidbody))]
    public sealed class Pickup : MonoBehaviour
    {
        public Relic id;
        public Vector3 home;
        public bool held;
        float lastNoise;
        public void Hold(Transform camera)
        {
            var body=GetComponent<Rigidbody>();
            body.isKinematic=true;
            body.detectCollisions=false;
            held=true;
            transform.SetParent(camera,false);
            transform.localPosition=new Vector3(.24f,-.18f,.49f);
            transform.localRotation=Quaternion.Euler(16,40,5);
        }
        public void Drop(Vector3 position,Vector3 velocity)
        {
            held=false;
            transform.SetParent(null);
            transform.position=position;
            var body=GetComponent<Rigidbody>();
            body.detectCollisions=true;
            body.isKinematic=false;
            body.linearVelocity=velocity;
        }
        void FixedUpdate()
        {
            if(!held && transform.position.y<-6)Drop(home,Vector3.zero);
        }
        void OnCollisionEnter(Collision c)
        {
            var g=Session.Current;
            if(!g || !g.playing || Time.time<lastNoise)return;
            float speed=c.relativeVelocity.magnitude;
            if(speed<1.45f)return;
            lastNoise=Time.time+.32f;
            if(speed>3 && c.collider.GetComponentInParent<Fixture>() is Fixture window && window.kind==Kind.Window)window.Break();
            if(speed>2.6f && id==Relic.Stone && c.collider.GetComponentInParent<Keeper>())g.keeper.Stun();
            g.Sound("impact",transform.position,id==Relic.Stone?28:Mathf.Min(19,speed*2.6f),5);
        }
    }
}
