using UnityEngine;
using UnityEngine.InputSystem;

namespace Nexus
{
    [RequireComponent(typeof(CharacterController))]
    public sealed partial class Explorer : MonoBehaviour
    {
        public Camera view;
        public Pickup item;
        public string prompt;
        public float pitch, vertical;
        public const int Solid = 1 | (1<<8);
        public void Respawn(Vector3 point)
        {
            var cc=GetComponent<CharacterController>();
            cc.enabled=false;
            transform.SetPositionAndRotation(point,Quaternion.identity);
            pitch=vertical=0;
            view.transform.localRotation=Quaternion.identity;
            cc.enabled=true;
        }
        void Update()
        {
            if (!Session.Current.playing) return;
            var k=Keyboard.current;
            if(k==null || Mouse.current==null) return;
            Vector2 move=new Vector2((k.dKey.isPressed?1:0)-(k.aKey.isPressed?1:0),(k.wKey.isPressed?1:0)-(k.sKey.isPressed?1:0));
            Tick(move,Mouse.current.delta.ReadValue()*.11f,k.leftShiftKey.isPressed,k.eKey.wasPressedThisFrame,k.qKey.wasPressedThisFrame);
        }
        void Tick(Vector2 input,Vector2 look,bool run,bool use,bool drop)
        {
            transform.Rotate(0,look.x,0);
            pitch=Mathf.Clamp(pitch-look.y,-80,80);
            view.transform.localRotation=Quaternion.Euler(pitch,0,0);
            var cc=GetComponent<CharacterController>();
            vertical=cc.isGrounded ? -3 : vertical-21*Time.deltaTime;
            var velocity=transform.TransformDirection(Vector3.ClampMagnitude(new Vector3(input.x,0,input.y),1))*(run?4.4f:2.35f);
            cc.Move((velocity+Vector3.up*vertical)*Time.deltaTime);
            var eye=view.transform;
            if (drop && item)
            {
                item.Drop(eye.position+eye.forward*.4f,eye.forward*5);
                item=null;
            }
            prompt="";
            if (!Physics.Raycast(eye.position,eye.forward,out var hit,2.5f,Solid | 1<<9)) return;
            var door=hit.collider.GetComponentInParent<Fixture>();
            var loot=hit.collider.GetComponentInParent<Pickup>();
            if (door) { prompt=door.name; if (use) door.Use(this); }
            if (loot && !item)
            {
                prompt=loot.name;
                if (use) { item=loot; loot.Hold(eye); }
            }
        }
    }
}
