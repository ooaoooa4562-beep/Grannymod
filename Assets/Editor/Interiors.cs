using UnityEngine;
using UnityEditor;
using System.Linq;

namespace Nexus.Editor
{
    public static partial class Estate
    {
        static void Panel(Transform t,Vector3 p,string name,Site site)
        {
            var f=Device(t,name,p,Kind.Mechanism,site);
            Piece(f.transform,iron,0,0,0,.72f,.83f,.36f,"Frame",8);
            f.moving=Group("Lever",f.transform,V(0,0,.21f));f.pivot=V(0,0,-92);
            Piece(f.moving,brass,0,.14f,0,.085f,.32f,.09f,"Lever",8);
            Round(f.moving,cloth,0,.32f,0,.16f,.1f,.16f,8);
        }
        static void Bulb(Transform t,float x,float y,float z)
        {
            var holder=Group("Pendant",t,V(x,y,z));
            Round(holder,iron,0,.46f,0,.04f,.94f,.04f,2);
            Round(holder,iron,0,.09f,0,.46f,.09f,.46f,2);
            Round(holder,lamp,0,0,0,.17f,.14f,.17f,2);
            var light=Group("Light",holder,V(0,-.2f,0)).gameObject.AddComponent<Light>();
            light.type=LightType.Point;light.color=new Color(1,.74f,.51f);light.intensity=4.4f;light.range=7.4f;
            light.lightmapBakeType=LightmapBakeType.Mixed;
            probes.Add(holder.position-Vector3.up*1.95f);probes.Add(holder.position);
        }
        static void Window(Transform t,float x,float z)
        {
            var frame=Group("Sash",t,V(x,1.69f,z));
            var win=Device(frame,"Glass",Vector3.zero,Kind.Window);
            Piece(win.transform,glass,0,0,0,1.71f,1.82f,.05f,"Glass",8);
            for(int i=-1;i<2;i++)
            {
                Piece(frame,oak,i*.86f,0,.045f,.065f,1.93f,.1f);
                Piece(frame,oak,0,i*.92f,.045f,1.8f,.07f,.1f);
            }
            var curtain=Hiding(frame,"Curtain",V(-.74f,-1.69f,.29f),V(0,1.28f,-.144f),"Search");
            curtain.gameObject.AddComponent<Curtain>();
            for(int i=0;i<8;i++)
                Piece(curtain.transform,cloth,(i-3.5f)*.083f,1.52f,.046f*Mathf.Cos(i*2.7f),.104f,2.48f,.047f,"Pleat",8);
        }
        static Fixture Hiding(Transform t,string label,Vector3 p,Vector3 eye,string clip)
        {
            var f=Device(t,label,p,Kind.Hide);f.lookout=eye;f.check=clip;return f;
        }
        static void Cabinet(Transform t,Site lockId,float x=0,float z=-3.32f)
        {
            var baseT=Group("Recess",t,V(x,0,z));
            var mat=lockId==Site.Safe || lockId==Site.Vent?iron:oak;
            var f=Device(baseT,lockId==Site.Free?"Drawer":lockId.ToString(),Vector3.zero,Kind.Drawer,lockId);
            f.moving=Group("Cover",f.transform,V(0,1.03f,.43f));f.slide=V(1.42f,0,0);
            Piece(baseT,mat,0,.34f,0,1.52f,.68f,.84f);
            Piece(baseT,mat,0,1.44f,0,1.52f,.1f,.84f);
            Piece(baseT,mat,0,1.02f,-.397f,1.52f,.76f,.08f);
            foreach(int sign in new[]{-1,1})Piece(baseT,mat,sign*.72f,1,0,.09f,.79f,.84f);
            Piece(f.moving,mat,0,0,0,1.41f,.72f,.07f,"Slide",8);
            if(lockId==Site.Gallery)
            {
                Piece(f.moving,cloth,0,0,.046f,1.2f,.63f,.04f,"Portrait",8);
                Box("Silhouette",V(0,.06f,.08f),V(.32f,.42f,.055f),black,f.moving,8,PrimitiveType.Sphere);
            }
            if(lockId==Site.Vent)
                for(int i=-2;i<=2;i++)Piece(f.moving,black,0,i*.113f,.05f,1.19f,.04f,.04f,"Louvre",8);
            Piece(f.moving,brass,.51f,0,.08f,.16f,.06f,.08f,"Pull",8);
            Socket(baseT,0,.85f,.07f);
        }
        static void Table(Transform t,float x,float z,float w,float d,float h=.83f)
        {
            Piece(t,oak,x,h,z,w,.11f,d);
            foreach(int a in new[]{-1,1})foreach(int b in new[]{-1,1})
                Round(t,oak,x+a*(w*.5f-.09f),h*.5f,z+b*(d*.5f-.09f),.085f,h,.085f);
        }
        static void Seat(Transform t,float x,float z,float angle)
        {
            var seat=Group("Chair",t,V(x,0,z),angle);Table(seat,0,0,.58f,.58f,.49f);
            Piece(seat,oak,0,.81f,-.248f,.55f,.63f,.081f);
        }
        static void Bed(Transform t,bool extra)
        {
            var f=Hiding(t,"Bed",V(1.73f,0,-1.89f),V(0,.3f,.15f),"Bed");
            Piece(f.transform,oak,0,.57f,0,1.48f,.16f,2.51f,"Frame",8);
            Piece(f.transform,cloth,0,.74f,0,1.47f,.24f,2.4f,"Quilt",8);
            Box("Pillow",V(0,.93f,-.88f),V(.96f,.26f,.49f),plaster,f.transform,8,PrimitiveType.Sphere);
            foreach(int s in new[]{-1,1})
            {
                Piece(t,oak,1.73f,.51f,-1.89f+s*1.24f,1.56f,.56f,.105f);
                foreach(int u in new[]{-1,1})Round(t,oak,1.73f+.69f*u,.58f,-1.89f+s*1.24f,.115f,1.16f,.115f);
            }
            if(extra)Socket(t,1.74f,.18f,-.98f);
        }
        static void Wardrobe(Transform t,float x,float z,bool small)
        {
            float h=small?1.11f:2.31f;
            var a=Group("Cabinet",t,V(x,0,z),180);
            Piece(a,oak,0,h*.5f,-.47f,1.4f,h,.08f);
            Piece(a,oak,0,h,0,1.4f,.09f,.98f);
            foreach(int s in new[]{-1,1})Piece(a,oak,s*.66f,h*.5f,0,.1f,h,.98f);
            var f=Device(a,"Open",Vector3.zero,Kind.Cupboard);
            f.moving=Group("Hinge",a,V(-.6f,0,.46f));f.pivot=V(0,-108,0);
            Piece(f.moving,oak,.6f,h*.5f,0,1.2f,h,.08f,"Leaf",8);
            Piece(f.moving,brass,1,h*.52f,.06f,.08f,.19f,.081f,"Pull",8);
            var hide=Hiding(a,small?"Chest":"Wardrobe",Vector3.zero,V(0,h*.64f,.11f),"Wardrobe");
            Piece(hide.transform,cloth,0,.27f,0,1.16f,.49f,.8f,"Hide",8);
        }
        static void Shelves(Transform t,float x,float z)
        {
            var shelf=Group("Books",t,V(x,0,z),-90);
            Piece(shelf,oak,0,1.27f,-.2f,2.25f,2.54f,.1f);
            for(int row=0;row<=5;row++)
            {
                Piece(shelf,oak,0,.08f+row*.46f,0,2.25f,.07f,.51f);
                if(row==5)continue;
                for(int j=0;j<11;j++)
                {
                    float height=.22f+.05f*((j+row*3)%4);
                    Piece(shelf,new[]{cloth,iron,moss,black}[(row+j*3)%4],j*.18f-.95f,.12f+row*.46f+height*.5f,.07f,.16f,height,.28f,"Book",2);
                }
            }
        }
        static void Car(Transform t)
        {
            var v=Group("Hearth estate",t,V(0,0,-.24f));
            var f=Device(v,"Car",Vector3.zero,Kind.Mechanism,Site.Car);
            Piece(f.transform,iron,0,.65f,0,4.5f,.67f,1.78f,"Chassis",8);
            Piece(f.transform,black,0,1.6f,0,2.36f,.15f,1.62f,"Roof",8);
            foreach(int a in new[]{-1,1})
            {
                Piece(f.transform,glass,a*1.12f,1.29f,0,.08f,.7f,1.63f,"Windscreen",8).transform.localRotation=Quaternion.Euler(0,0,22*a);
                foreach(int b in new[]{-1,1})
                {
                    Round(v,black,a*1.42f,.39f,b*.86f,.82f,.25f,.82f).transform.localRotation=Quaternion.Euler(90,0,0);
                    Piece(f.transform,a==1?lamp:cloth,2.25f*a,.75f,b*.62f,.1f,.21f,.28f,"Lamp",8);
                }
            }
            var cabin=Hiding(v,"Cabin",Vector3.zero,V(0,1.25f,.04f),"Wardrobe");
            Piece(cabin.transform,cloth,0,1.09f,.34f,1.63f,.15f,.73f,"Seat",8);
            Socket(v,.46f,1.31f,.43f);
        }
        static void Furnish(Transform t,string n,float w)
        {
            Cabinet(t,Map.Container(n));
            bool extra=Map.Extra(n);
            switch(n)
            {
                case "Guest":case "Master":case "Nursery":case "Dormitory":
                    Bed(t,extra);extra=false;
                    Wardrobe(t,-1.7f,2.98f,false);
                    if(n=="Nursery")Panel(t,V(1.5f,1,3.43f),"Memorial",Site.Memorial);
                    break;
                case "Garage":Car(t);extra=false;break;
                case "Parlour":
                    var sofa=Group("Settee",t,V(2.6f,0,.16f),-90);
                    Piece(sofa,cloth,0,.45f,0,2.54f,.51f,.95f);
                    Piece(sofa,cloth,0,.89f,-.44f,2.54f,.82f,.25f);
                    foreach(int s in new[]{-1,1})Piece(sofa,oak,s*1.22f,.6f,0,.19f,.76f,.95f);
                    var tv=Device(t,"Television",V(-2.52f,.95f,.21f),Kind.Television);
                    Piece(tv.transform,oak,0,0,0,.76f,.97f,1.27f,"TV",8);
                    Piece(tv.transform,black,.39f,0,0,.06f,.78f,1.11f,"CRT",8);
                    tv.moving=Piece(tv.transform,lamp,.43f,0,0,.05f,.74f,1.08f,"Static",8).transform;
                    tv.moving.gameObject.SetActive(false);
                    Table(t,-2.52f,.21f,.9f,1.34f,.46f);
                    break;
                case "Bath":case "Washroom":case "Kitchen":
                    var unit=Group("Basin",t,V(w*.5f-.76f,0,-.85f),-90);
                    Piece(unit,plaster,0,.32f,0,2.35f,.58f,1.05f);
                    Piece(unit,black,0,.62f,0,2.1f,.05f,.84f);
                    Piece(unit,glass,0,1.64f,-.48f,1.3f,1.2f,.09f);
                    Round(unit,iron,0,.83f,-.32f,.11f,.46f,.11f);
                    Piece(unit,iron,0,1.04f,-.21f,.12f,.07f,.32f);
                    if(n=="Kitchen")
                    {
                        Piece(t,plaster,-3.43f,1,-1.13f,1,2,1.16f,"Fridge");
                        Piece(t,iron,-2.89f,1.15f,-1,.08f,.62f,.09f);
                        Piece(t,iron,1.6f,.45f,2.98f,1.14f,.89f,1.06f,"Range");
                        for(int i=0;i<4;i++)Round(t,black,1.33f+i%2*.53f,.93f,2.73f+i/2*.5f,.33f,.06f,.33f);
                    }
                    break;
                case "Library":case "Study":case "Gallery":
                    Shelves(t,w*.5f-.39f,.36f);
                    Table(t,1.41f,1.4f,1.93f,.92f);Seat(t,1.47f,.54f,0);break;
                case "Dining":
                    Table(t,0,-.55f,3.64f,1.21f);
                    foreach(int s in new[]{-1,1})foreach(int j in new[]{-1,0,1})Seat(t,j*1.14f,-.55f+s*1.05f,s==1?180:0);
                    var clock=Device(t,"Clock",V(2.53f,0,-3.43f),Kind.Clock);
                    clock.open=true;Piece(clock.transform,oak,0,1.18f,0,.7f,2.36f,.53f,"Case",8);
                    Round(clock.transform,brass,0,1.89f,.29f,.51f,.08f,.51f,8).transform.localRotation=Quaternion.Euler(90,0,0);
                    Piece(clock.transform,black,0,1.98f,.34f,.034f,.2f,.02f,"Hand",8);
                    break;
                case "Boiler":case "Drain":case "Switchgear":case "Workshop":
                    for(int i=0;i<3;i++)Round(t,iron,w*.5f-.68f,.89f,-2+i*1.32f,.91f,1.78f,.91f);
                    if(n=="Boiler")Danger(t,Hazard.Type.Steam,V(.65f,.21f,1.4f));
                    if(n=="Workshop")Table(t,-1.84f,.44f,1.46f,.74f);
                    break;
                case "Dungeon":case "Crypt":
                    for(int i=0;i<5;i++)Round(t,iron,1.23f,1.66f,1.9f-i*.54f,.1f,3.32f,.1f);
                    Danger(t,Hazard.Type.Spider,V(-.81f,.12f,1.05f));break;
                case "Ventilation":
                    var duct=Hiding(t,"Duct",V(2,0,.18f),V(0,.51f,0),"Bed");
                    Piece(duct.transform,iron,0,1,0,1.48f,.15f,3.6f,"Duct",8);
                    foreach(int sign in new[]{-1,1})Piece(duct.transform,iron,.66f*sign,.5f,0,.12f,.95f,3.6f,"Duct",8);
                    break;
                case "Archive":case "Cache":
                    var secret=Hiding(t,"Secret",V(-1.7f,0,2.68f),V(0,.88f,.58f),"Search");
                    Piece(secret.transform,oak,0,1,0,1.46f,2,.14f,"Screen",8);break;
                default:
                    Wardrobe(t,-1.6f,2.94f,true);
                    for(int i=0;i<3;i++)Piece(t,oak,w*.5f-.68f,.46f,-1.15f+i*.98f,.83f,.91f,.85f,"Packing case");
                    if(n=="Ruins")
                    {
                        Seat(t,-1,-.65f,38);
                        Danger(t,Hazard.Type.Rot,V(0,.04f,1.23f));
                    }
                    if(n=="Larder")Danger(t,Hazard.Type.Rat,V(0,.12f,1.16f));
                    if(n=="Boxes")Danger(t,Hazard.Type.Rubble,V(0,.02f,.33f));
                    break;
            }
            if(extra)
            {
                Table(t,-1.58f,-2.57f,1.08f,.75f);
                Socket(t,-1.58f,1.05f,-2.57f);
            }
        }
        static void Danger(Transform parent,Hazard.Type type,Vector3 position)
        {
            var hazard=Group(type.ToString(),parent,position).gameObject.AddComponent<Hazard>();
            hazard.type=type;var t=hazard.transform;
            var trigger=t.gameObject.AddComponent<BoxCollider>();trigger.isTrigger=true;trigger.size=V(1.45f,.53f,.86f);
            if(type==Hazard.Type.Spider || type==Hazard.Type.Rat)
            {
                hazard.moving=Group("Vermin",t,Vector3.zero);
                Box("Back",Vector3.zero,V(.33f,.22f,.25f),black,hazard.moving,2,PrimitiveType.Sphere);
                for(int i=0;i<4;i++)Piece(hazard.moving,iron,0,-.04f,i*.072f-.1f,.63f,.033f,.031f,"Leg",2).transform.localRotation=Quaternion.Euler(0,12*i-18,0);
            }
            else if(type==Hazard.Type.Rubble || type==Hazard.Type.Rot)
            {
                bool fall=type==Hazard.Type.Rubble;
                var o=Piece(t,oak,fall?.43f:0,fall?2.34f:.06f,0,fall?.46f:1.31f,fall?.43f:.08f,.49f,"Loose",9);
                o.AddComponent<Rigidbody>().isKinematic=true;o.AddComponent<Movable>();hazard.moving=o.transform;
            }
            else Piece(t,type==Hazard.Type.Alarm?cloth:iron,0,.02f,0,1.41f,.04f,.41f,"Warning",2);
        }
    }
}
