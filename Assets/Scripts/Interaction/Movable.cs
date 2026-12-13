using UnityEngine;
namespace Nexus
{
    public sealed class Movable : MonoBehaviour
    {
        void OnCollisionEnter(Collision other)
        {
            if(other.relativeVelocity.magnitude>1.8f)
                Session.Current.Sound("impact",transform.position,18,5);
        }
    }
}
