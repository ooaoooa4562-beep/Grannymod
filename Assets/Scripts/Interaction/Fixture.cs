using UnityEngine;

namespace Nexus
{
    public sealed class Fixture : MonoBehaviour
    {
        public bool exit, open;
        float fraction;
        public void Use(Explorer user)
        {
            if (exit)
            {
                if (user.item == null) { Session.Current.Hint("Find the brass key"); return; }
                Session.Current.End(true);
            }
            open = !open;
            Session.Current.keeper.Hear(transform.position,8);
        }
        public void OpenForKeeper() { if (!exit) open = true; }
        void Update()
        {
            float f = Mathf.MoveTowards(fraction,open ? 1 : 0,Time.deltaTime*1.9f);
            if (fraction==f) return;
            fraction=f;
            transform.localRotation = Quaternion.Euler(0,Mathf.SmoothStep(0,100,f),0);
        }
    }
}
