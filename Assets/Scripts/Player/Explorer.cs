using UnityEngine;

namespace Nexus
{
    [RequireComponent(typeof(CharacterController))]
    public sealed class Explorer : MonoBehaviour
    {
        public Camera view;
        public Light torch;
        public Pickup item;
        public Fixture hidden;
        public string prompt;
        public bool crouching;
        public float pitch, vertical,slowUntil;
        public const int Solid = 1 | (1<<8) | (1<<12);
        Vector3 origin,destination;
        float stride,hideT;
        bool leaving;
        Session Game=>Session.Current;
        public void Respawn(Vector3 point)
        {
            var cc=GetComponent<CharacterController>();
            cc.enabled=false;
            transform.SetPositionAndRotation(point,Quaternion.Euler(0,90,0));
            pitch=vertical=hideT=0;
            hidden=null;leaving=crouching=false;
            view.transform.localPosition=Vector3.up*1.59f;
            view.transform.localRotation=Quaternion.identity;
            cc.height=1.76f;cc.center=Vector3.up*.88f;
            cc.enabled=true;
        }
        public void Consume()
        {
            Destroy(item.gameObject);item=null;
            torch.enabled=false;
        }
        public void Release(bool toss,bool place)
        {
            if(!item || hidden)return;
            var eye=view.transform;
            Vector3 at=eye.position;
            if(place)
            {
                if(!Physics.Raycast(at,eye.forward,out var hit,2.4f,Solid) || hit.normal.y<.65f)return;
                at=hit.point+Vector3.up*.21f;
            }
            else if(!Physics.SphereCast(at,.23f,eye.forward,out _,.54f,Solid))
                at+=eye.forward*.54f;
            if(Physics.CheckSphere(at,.12f,Solid,QueryTriggerInteraction.Ignore))return;
            item.Drop(at,toss?eye.forward*7.8f:Vector3.zero);
            Physics.IgnoreCollision(item.GetComponent<Collider>(),GetComponent<CharacterController>(),true);
            item=null;torch.enabled=false;
        }
        public void Hide(Fixture spot)
        {
            Game.keeper.Witness(spot);
            hidden=spot;
            origin=view.transform.position;
            destination=spot.transform.TransformPoint(spot.lookout);
            Game.Sound("rustle",origin,3);
            leaving=false;
        }
        void Acquire(Pickup pick)
        {
            item=pick;pick.Hold(view.transform);
            Game.Sound("click",transform.position,1);
            if(pick.id==Relic.Cells || pick.id==Relic.Torch)
            {
                Game.state.Install(pick.id);Consume();Game.Save();
                Game.Hint(Lex.Item(pick.id));
            }
            if(pick.id==Relic.Note || pick.id==Relic.SafeCode)
                Game.Hint(Lex.Text("Code")+" "+Game.state.Code(pick.id==Relic.SafeCode));
        }
        public void Tick(Vector2 input,Vector2 look,bool run,bool use,bool drop,bool place,bool duck)
        {
            var eye=view.transform;
            transform.Rotate(0,look.x,0);
            pitch=Mathf.Clamp(pitch-look.y,-83,83);
            eye.localRotation=Quaternion.Euler(pitch,0,0);
            if(hidden)
            {
                if(use && !leaving){leaving=true;Game.Sound("rustle",transform.position,3);}
                hideT=Mathf.MoveTowards(hideT,leaving?0:1,Time.deltaTime*2);
                eye.position=Vector3.Lerp(origin,destination,Mathf.SmoothStep(0,1,hideT));
                prompt=Lex.Text("Leave");
                if(hideT<=0 && leaving){hidden=null;leaving=false;}
                return;
            }
            if(duck && (!crouching || !Physics.CheckSphere(transform.position+Vector3.up*1.51f,.27f,Solid)))crouching=!crouching;
            var cc=GetComponent<CharacterController>();
            cc.height=crouching?1.03f:1.76f;
            cc.center=Vector3.up*(cc.height*.5f);
            vertical=cc.isGrounded?-3:vertical-21*Time.deltaTime;
            float speed=Time.time<slowUntil?.46f:crouching?1.25f:run?4.45f:2.4f;
            var velocity=transform.TransformDirection(Vector3.ClampMagnitude(new Vector3(input.x,0,input.y),1))*speed;
            cc.Move((velocity+Vector3.up*vertical)*Time.deltaTime);
            if(transform.position.y<-5.8f)Respawn(Game.start);
            if(cc.isGrounded)stride+=cc.velocity.magnitude*Time.deltaTime;
            if(stride>1.65f){stride=0;Game.Step(transform.position,false,crouching?1:run?14:4);}
            eye.localPosition=Vector3.Lerp(eye.localPosition,Vector3.up*((crouching?.87f:1.59f)+.023f*Mathf.Sin(stride*3.81f)),12*Time.deltaTime);
            torch.enabled=Game.state.Has(Relic.Torch) && Game.state.Has(Relic.Cells);
            if(drop || place)Release(drop,place);
            prompt="";
            if(!Physics.Raycast(eye.position,eye.forward,out var hit,2.65f,Solid | 1<<9))return;
            var door=hit.collider.GetComponentInParent<Fixture>();
            var loot=hit.collider.GetComponentInParent<Pickup>();
            if(door)
            {
                prompt=door.Label();
                if(use)door.Use(this);
            }
            else if(loot && !loot.held)
            {
                prompt=Lex.Item(loot.id);
                if(use && !item)Acquire(loot);
            }
            else if(hit.rigidbody && hit.rigidbody.GetComponent<Movable>())
            {
                prompt=Lex.Text("Push");
                if(use)hit.rigidbody.AddForceAtPosition(eye.forward*6,hit.point,ForceMode.VelocityChange);
            }
        }
    }
}
