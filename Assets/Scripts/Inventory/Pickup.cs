using UnityEngine;
namespace Nexus
{
    [RequireComponent(typeof(Rigidbody))]
    public sealed class Pickup : MonoBehaviour
    {
        public void Hold(Transform camera)
        {
            var body = GetComponent<Rigidbody>();
            body.isKinematic=true;
            body.detectCollisions=false;
            transform.SetParent(camera,false);
            transform.localPosition=new Vector3(.23f,-.18f,.51f);
            transform.localRotation=Quaternion.Euler(16,40,5);
        }
        public void Drop(Vector3 position,Vector3 velocity)
        {
            transform.SetParent(null);
            transform.position=position;
            var body=GetComponent<Rigidbody>();
            body.detectCollisions=true;
            body.isKinematic=false;
            body.linearVelocity=velocity;
        }
        void OnCollisionEnter(Collision c)
        {
            float speed=c.relativeVelocity.magnitude;
            if (speed>1.8f && Session.Current) Session.Current.keeper.Hear(transform.position,speed*2);
        }
    }
}
