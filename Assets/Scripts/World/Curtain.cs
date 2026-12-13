using UnityEngine;
namespace Nexus
{
    public sealed class Curtain : MonoBehaviour
    {
        float phase;
        void Awake(){phase=transform.position.x+transform.position.z;}
        void Update()
        {
            if((Session.Current.player.transform.position-transform.position).sqrMagnitude>64)return;
            transform.localRotation=Quaternion.Euler(0,2.2f*Mathf.Sin(Time.time*.83f+phase),1.7f*Mathf.Sin(Time.time+phase));
        }
    }
}
