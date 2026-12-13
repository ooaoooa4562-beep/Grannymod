using UnityEngine;
using UnityEngine.AI;
using UnityEditor;
using System.Collections.Generic;
using System.Linq;
using UnityEngine.Audio;
using UnityEngine.Rendering.Universal;

namespace Nexus.Editor
{
    public static partial class Estate
    {
        static Material oak,iron,plaster,paper,cloth,glass,black,brass,lamp,moss;
        static List<Transform> sockets;
        static List<Vector3> stops;
        static List<Vector3> probes;
        static Transform Group(string name,Transform parent,Vector3 pos,float yaw=0)
        {
            var t=new GameObject(name).transform;t.SetParent(parent,false);
            t.localPosition=pos;t.localRotation=Quaternion.Euler(0,yaw,0);return t;
        }
        static GameObject Piece(Transform t,Material mat,float x,float y,float z,float w,float h,float d,string n="Joinery",int layer=0)
            =>Box(n,V(x,y,z),V(w,h,d),mat,t,layer);
        static GameObject Round(Transform t,Material mat,float x,float y,float z,float w,float h,float d,int layer=0)
            =>Box("Turned",V(x,y,z),V(w,h*.5f,d),mat,t,layer,PrimitiveType.Cylinder);
        static Fixture Device(Transform root,string name,Vector3 pos,Kind kind,Site site=Site.Free)
        {
            var f=Group(name,root,pos).gameObject.AddComponent<Fixture>();
            f.kind=kind;f.site=site;return f;
        }
        static void Socket(Transform parent,float x,float y,float z)
        {
            sockets.Add(Group("Socket "+sockets.Count,parent,V(x,y,z)));
        }
        static void Build()
        {
            sockets=new List<Transform>();stops=new List<Vector3>();probes=new List<Vector3>();
            oak=Paint("Oak",new Color(.63f,.45f,.30f));iron=Paint("Rust",new Color(.54f,.37f,.26f));
            plaster=Paint("Plaster",new Color(.68f,.68f,.6f));paper=Paint("Paper",new Color(.58f,.58f,.4f));
            cloth=Paint("Cloth",new Color(.49f,.30f,.29f));glass=Paint("Glass",new Color(.39f,.55f,.68f));
            black=Paint("Soot",new Color(.117f,.117f,.13f));brass=Paint("Brass",new Color(.96f,.69f,.28f));
            moss=Paint("Moss",new Color(.22f,.31f,.21f));lamp=Paint("Amber",new Color(1,.75f,.41f));
            lamp.EnableKeyword("_EMISSION");lamp.SetColor("_EmissionColor",new Color(1,.64f,.23f)*1.7f);
            for(int i=-1;i<=2;i++)Hall(i);
            foreach(var wing in Map.Wings)
            {
                float y=wing.floor*Map.Rise;
                int s=wing.side;
                for(int i=0;i<wing.names.Length;i++)
                {
                    string name=wing.names[i];float lo=wing.bounds[i],hi=wing.bounds[i+1];
                    var room=Group(name,null,V(s*8,y,(lo+hi)*.5f),-90*s);
                    float width=hi-lo;
                    var wall=wing.floor<0?plaster:wing.floor==2?oak:paper;
                    if(name=="Cache")
                    {
                        Piece(room,oak,0,-.1f,-2.55f,width,.2f,2.9f);
                        Piece(room,oak,0,-.1f,2.55f,width,.2f,2.9f);
                        Piece(room,oak,-4.5f,-.1f,0,2,.2f,2.2f);
                        Piece(room,oak,4.5f,-.1f,0,2,.2f,2.2f);
                        Stair(null,8,Map.Rise,8.5f,7,1);
                    }
                    else Piece(room,wing.floor<0?plaster:oak,0,-.1f,0,width,.2f,8,"Floor");
                    if(wing.floor==2)Piece(room,oak,0,3.45f,0,width,.22f,8,"Rafters");
                    if(i!=0)Piece(room,wall,-s*width*.5f,1.75f,0,.16f,3.5f,8);
                    if(i==0 && name!="Garage")Piece(room,wall,-s*width*.5f,1.75f,0,.16f,3.5f,8);
                    if(i==wing.names.Length-1 && name!="Crypt")Piece(room,wall,s*width*.5f,1.75f,0,.16f,3.5f,8);
                    if(name=="Garage")Wall(null,V(-8,y,-14),8,0,"Shutter",Site.Shutter,3.5f);
                    if(name=="Crypt")Wall(null,V(8,y,14),8,0,"Hatch",Site.Hatch);
                    Wall(room,V(0,0,4),width,0,name,Map.Lock(name));
                    Piece(room,wall,0,1.75f,-4,width,3.5f,.15f);
                    if(wing.floor>=0)Window(room,-width*.29f,-3.87f);
                    else Round(room,iron,width*.4f,1.65f,-3.6f,.26f,3.3f,.26f);
                    if(name=="Larder" || name=="Drain" || name=="Boxes")
                        Piece(room,oak,0,2.87f,0,width,.25f,8,"Low ceiling");
                    if(name=="Library" || name=="Parlour" || name=="Dining")
                        foreach(int sign in new[]{-1,1})Piece(room,wall,sign*(width*.5f-.6f),1.62f,-3.4f,.2f,3.24f,1.68f).transform.localRotation=Quaternion.Euler(0,-45*sign,0);
                    stops.Add(room.TransformPoint(V(0,.05f,2.35f)));
                    Furnish(room,name,width);
                    Bulb(room,0,2.54f,1.8f);
                }
            }
            Yard();
            if(sockets.Count!=Map.Locks().Length)throw new System.InvalidOperationException("Check socket order");
            game.sockets=sockets.ToArray();
            game.start=V(-7.4f,3.67f,-9.65f);
            game.keeper=RigBuilder.Build(V(0,.03f,-8));
            game.keeper.face=game.keeper.GetComponentsInChildren<Transform>().First(t=>t.name=="Head");
            game.keeper.patrol=stops.ToArray();
            game.keeper.gameObject.layer=11;
            var hit=game.keeper.gameObject.AddComponent<CapsuleCollider>();hit.height=1.89f;hit.radius=.34f;hit.center=Vector3.up*.95f;
            game.keeper.trap=Snare();
            game.models=SpawnManager.All.Select(Model).ToArray();
            game.gameObject.AddComponent<LightProbeGroup>().probePositions=probes.ToArray();
            Audio();
        }
        static void Hall(int floor)
        {
            float y=Map.Rise*floor;
            var h=Group("Spine "+floor,null,V(0,y,0));
            bool ground=floor==0;
            if(floor<0)Piece(h,plaster,0,-.1f,0,8,.2f,28);
            else
            {
                float cx=floor==1?1.4f:-1.4f;
                Piece(h,oak,(cx-1.1f-4)*.5f,-.1f,0,cx+2.9f,.2f,28);
                Piece(h,oak,(cx+1.1f+4)*.5f,-.1f,0,2.9f-cx,.2f,28);
                foreach(int sign in new[]{-1,1})
                    Piece(h,oak,cx,-.1f,9.25f*sign,2.2f,.2f,9.5f);
            }
            if(floor<=1)Stair(h,ground?1.4f:-1.4f,0,0,9,ground?-1:1);
            else Piece(h,oak,0,3.48f,0,8,.22f,28);
            if(ground)
            {
                Wall(h,V(0,0,-14),8,0,"Front",Site.Front);
                Wall(h,V(0,0,14),8,0,"Garden",Site.Free);
                Panel(h,V(2,1,-12.9f),"Alarm",Site.Alarm);
                var bell=Device(h,"Bell",V(-2.2f,1.65f,-6.4f),Kind.Bell);
                Round(bell.transform,brass,0,0,0,.45f,.48f,.45f,8);
                Round(bell.transform,iron,0,.96f,0,.04f,1.5f,.04f,8);
                Danger(h,Hazard.Type.Alarm,V(0,.12f,-11.7f));
            }
            else
            {
                Piece(h,paper,0,1.75f,-14,8,3.5f,.18f);
                if(floor==1)
                {
                    Wall(h,V(0,0,14),8,0,"Balcony",Site.Free);
                    Piece(h,oak,0,-.1f,15.6f,7,.2f,3.2f);
                    foreach(int sign in new[]{-1,1})Piece(h,oak,sign*3.5f,.54f,15.6f,.12f,1.08f,3.2f);
                    Piece(h,oak,0,.54f,17.2f,7,1.08f,.1f);
                }
                else Piece(h,plaster,0,1.75f,14,8,3.5f,.18f);
            }
            foreach(int s in new[]{-1,1})
            {
                Bulb(h,0,2.95f,s*7.5f);
                stops.Add(h.TransformPoint(V(0,.08f,s*6)));
            }
            Danger(h,Hazard.Type.Boards,V(0,.04f,8));
        }
        static void Stair(Transform parent,float x,float y,float z,float length,int direction)
        {
            var t=Group("Stairs",parent,V(x,y,z),direction==1?0:180);
            float angle=-Mathf.Atan(Map.Rise/length)*Mathf.Rad2Deg;
            float rise=Map.Rise/21;
            var ramp=Piece(t,oak,0,1.71f,0,2.16f,.18f,Mathf.Sqrt(length*length+12.96f),"Continuous slope");
            ramp.transform.localRotation=Quaternion.Euler(angle,0,0);
            for(int i=0;i<21;i++)
            {
                float depth=length/21,z0=-length*.5f+depth*(i+.5f);
                Piece(t,oak,0,rise*(i+.05f),z0,2.14f,rise,depth,"Tread",2);
                if(i%2==0)foreach(int sign in new[]{-1,1})
                    Piece(t,iron,sign*1.035f,rise*(i+.5f)+.47f,z0,.065f,.96f,.065f,"Baluster",2);
            }
            foreach(int sign in new[]{-1,1})
            {
                var rail=Piece(t,oak,sign*1.035f,2.74f,0,.1f,.105f,Mathf.Sqrt(length*length+12.96f),"Rail");
                rail.transform.localRotation=ramp.transform.localRotation;
                var fence=Piece(t,oak,sign*1.035f,2.28f,0,.05f,.92f,Mathf.Sqrt(length*length+12.96f),"Guard");
                fence.GetComponent<Renderer>().enabled=false;fence.transform.localRotation=ramp.transform.localRotation;
            }
        }
        static void Wall(Transform parent,Vector3 p,float width,float yaw,string name,Site site,float opening=1.84f)
        {
            var wall=Group("Arch",parent,p,yaw);
            foreach(int sign in new[]{-1,1})
            {
                Piece(wall,paper,sign*(opening+width)*.25f,1.75f,0,(width-opening)*.5f,3.5f,.15f);
                Piece(wall,oak,sign*(opening*.5f+.04f),1.26f,0,.11f,2.52f,.22f);
            }
            Piece(wall,paper,0,3,0,opening,1,.15f);
            var f=Device(wall,name,Vector3.zero,Kind.Door,site);
            f.moving=Group("Leaf",f.transform,Vector3.zero);
            f.slide=V(0,0,0);
            if(site==Site.Shutter)f.slide=V(0,2.65f,0);
            else if(site==Site.Library || site==Site.Hatch)f.slide=V(opening+.06f,0,0);
            else { f.moving.localPosition=V(-opening*.5f,0,0);f.pivot=V(0,parent && parent.name!="Spine 0"?99:-99,0); }
            float center=f.pivot.y!=0?opening*.5f:0;
            Piece(f.moving,site==Site.Shutter?iron:oak,center,1.23f,0,opening-.035f,2.46f,.1f,"Panel",8);
            foreach(int sign in new[]{-1,1})
            {
                Piece(f.moving,iron,center,1.25f+sign*.81f,0,opening-.08f,.095f,.138f,"Brace",8);
                Round(f.moving,brass,center+opening*.36f,1.12f,sign*.104f,.105f,.15f,.105f,8);
            }
            if(site!=Site.Free)
            {
                var obstacle=f.gameObject.AddComponent<NavMeshObstacle>();
                obstacle.center=Vector3.up*1.22f;obstacle.size=V(opening,2.45f,.27f);obstacle.carving=true;
                Piece(f.moving,brass,center+.45f,.91f,.093f,.22f,.3f,.11f,"Lock",8);
                if(site==Site.Front)
                {
                    f.barrier=Piece(f.moving,oak,center,1.37f,.11f,2.19f,.18f,.07f,"Barricade",8);
                    f.barrier.transform.localRotation=Quaternion.Euler(0,0,19);
                }
            }
        }
        static void Audio()
        {
            const string file="Assets/Audio/House.mixer";
            var mixer=AssetDatabase.LoadAssetAtPath<AudioMixer>(file);
            if(!mixer)
            {
                var type=typeof(UnityEditor.Editor).Assembly.GetType("UnityEditor.Audio.AudioMixerController",true);
                type.GetMethod("CreateMixerControllerAtPath",System.Reflection.BindingFlags.Static|System.Reflection.BindingFlags.Public|System.Reflection.BindingFlags.NonPublic)
                    .Invoke(null,new object[]{file});
                mixer=AssetDatabase.LoadAssetAtPath<AudioMixer>(file);
            }
            var bank=ScriptableObject.CreateInstance<SoundBank>();
            bank.clips=AssetDatabase.FindAssets("t:AudioClip",new[]{"Assets/Audio"}).Select(g=>AssetDatabase.LoadAssetAtPath<AudioClip>(AssetDatabase.GUIDToAssetPath(g))).ToArray();
            bank.output=mixer.FindMatchingGroups("Master")[0];
            AssetDatabase.CreateAsset(bank,"Assets/Audio/SoundBank.asset");
            game.bank=bank;
        }
    }
}
