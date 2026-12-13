using UnityEngine;
using UnityEditor;
using System.Linq;
using UnityEngine.AI;

namespace Nexus.Editor
{
    public static partial class Estate
    {
        static void Yard()
        {
            var yard=Group("Orchard",null,Vector3.zero);
            Piece(yard,moss,-3,-.16f,24,18,.32f,20);
            Piece(yard,moss,11,-.16f,24,2,.32f,20);
            Piece(yard,moss,8,-.16f,30,4,.32f,8);
            Piece(yard,plaster,8,-3.7f,15.5f,4,.2f,3);
            Stair(yard,8,-3.6f,21.5f,9,1);
            foreach(int sign in new[]{-1,1})
            {
                Piece(yard,plaster,8+sign*1.59f,-1.8f,20,1.04f,3.6f,12);
                Piece(yard,oak,8+sign*2,.5f,20,.15f,1,12);
                Piece(yard,oak,12*sign,1.26f,24,.12f,2.52f,20);
                for(int i=0;i<33;i++)Piece(yard,oak,11.86f*sign,1.28f,14.3f+i*.6f,.18f,2.61f,.08f,"Picket");
            }
            Wall(yard,V(8,0,26.2f),4,0,"Tunnel",Site.Tunnel);
            Wall(yard,V(0,0,34),24,0,"Gate",Site.Gate);
            foreach(bool shed in new[]{true,false})
            {
                string n=shed?"Shed":"Greenhouse";
                var hut=Group(n,yard,V(-8.4f,0,shed?19:28.4f),90);
                Wall(hut,V(0,0,3.35f),6,0,n,Map.Lock(n));
                foreach(int sign in new[]{-1,1})
                    Piece(hut,shed?oak:glass,3*sign,1.55f,0,.12f,3.1f,6.9f);
                Piece(hut,oak,0,1.56f,-3.56f,6,3.12f,.16f);
                Piece(hut,shed?iron:glass,0,3.19f,0,6.34f,.21f,7.54f);
                Cabinet(hut,Site.Free,0,-2.87f);
                Bulb(hut,0,2.6f,0);
                if(shed)Panel(hut,V(1.91f,1,-2.98f),"Dynamo",Site.Dynamo);
                else
                {
                    Table(hut,-1.62f,-1,1.51f,.81f);
                    Socket(hut,-1.62f,1.05f,-1);
                    for(int i=0;i<3;i++)Bush(hut,2,0,-1+i);
                }
            }
            var well=Group("Wishing well",yard,V(2.65f,0,22));
            Round(well,plaster,0,.4f,0,1.74f,.79f,1.74f);
            foreach(int s in new[]{-1,1})Piece(well,oak,s*.75f,1.4f,0,.12f,1.72f,.15f);
            Piece(well,iron,0,2,0,1.81f,.12f,.12f);
            var lid=Device(well,"Well",Vector3.zero,Kind.Drawer,Site.Well);
            lid.moving=Group("Cap",lid.transform,V(0,1.33f,0));lid.slide=V(0,0,1.93f);
            Round(lid.moving,oak,0,0,0,1.36f,.13f,1.36f,8);
            foreach(int s in new[]{-1,1})
            {
                Piece(lid.moving,iron,s*.61f,-.28f,0,.07f,.52f,1.25f,"Skirt",8);
                Piece(lid.moving,iron,0,-.28f,s*.61f,1.26f,.52f,.07f,"Skirt",8);
            }
            Socket(well,0,.975f,0);
            foreach(int i in new[]{0,1})
            {
                var hut=Group(i==0?"Kennel":"Privy",yard,V(4.3f,0,16+i*14));
                float h=i==0?.91f:2.28f;
                foreach(int s in new[]{-1,1})
                {
                    Piece(hut,oak,s*.61f,h*.5f,0,.09f,h,1.45f);
                    Piece(hut,iron,s*.36f,h+.16f,0,.93f,.1f,1.76f).transform.localRotation=Quaternion.Euler(0,0,-s*27);
                }
                Piece(hut,oak,0,h*.5f,-.71f,1.27f,h,.09f);
                if(i==1)Round(hut,plaster,0,.28f,0,.58f,.55f,.58f);
            }
            for(int i=0;i<8;i++)
            {
                float x=i%2==0?-3.28f:i<5?4.87f:9.72f;
                float z=i%2==0?17+i*2.23f:17+i*2.1f;
                var tree=Group("Yew",yard,V(x,0,z));
                Round(tree,oak,0,1.88f,0,.42f,3.76f,.42f);
                var group=tree.gameObject.AddComponent<LODGroup>();
                var leaves=Enumerable.Range(0,4).Select(j=>Bush(tree,Mathf.Sin(j*2),3.42f+j*.46f,Mathf.Cos(j*2),2.66f)).ToArray();
                var far=Bush(tree,0,4.2f,0,3.9f);
                group.SetLODs(new[]{new LOD(.22f,leaves),new LOD(.035f,new Renderer[]{far})});group.RecalculateBounds();
                Bush(yard,x+.44f,.31f,z-.66f);
            }
            for(int i=0;i<3;i++)
            {
                var crate=Piece(yard,oak,-1.96f,.5f,23+i*.97f,.85f,.87f,.88f,"Crate",9);
                crate.AddComponent<Rigidbody>().mass=7;crate.AddComponent<Movable>();
            }
            stops.Add(V(0,.05f,20));stops.Add(V(0,.05f,30));
            Piece(null,plaster,-8,-3.72f,-19,8,.24f,10,"Drive");
            Piece(null,moss,0,-.13f,-19,8,.26f,10,"Porch");
            Piece(null,moss,0,-.13f,39,8,.26f,10,"Road");
        }
        static Renderer Bush(Transform t,float x,float y,float z,float size=1.15f)
            =>Box("Leaves",V(x,y,z),V(size,size*.86f,size),moss,t,2,PrimitiveType.Sphere).GetComponent<Renderer>();

        static Fixture Snare()
        {
            var f=Device(null,"Disarm",Vector3.zero,Kind.Trap);
            var root=f.gameObject;root.layer=8;
            root.AddComponent<Hazard>().type=Hazard.Type.Snare;
            var zone=root.AddComponent<BoxCollider>();zone.isTrigger=true;zone.size=V(.73f,.19f,.73f);
            Round(f.transform,iron,0,0,0,.63f,.07f,.63f,8);
            for(int j=0;j<12;j++)Piece(f.transform,brass,.27f*Mathf.Sin(j*.524f),.046f,.27f*Mathf.Cos(j*.524f),.06f,.081f,.06f,"Clasp",2);
            var asset=PrefabUtility.SaveAsPrefabAsset(root,"Assets/Prefabs/Snare.prefab");
            Object.DestroyImmediate(root);return asset.GetComponent<Fixture>();
        }
        static Pickup Model(Relic id)
        {
            var g=new GameObject(id.ToString());g.layer=9;
            var t=g.transform;
            var col=g.AddComponent<BoxCollider>();col.size=V(.35f,.16f,.235f);
            var body=g.AddComponent<Rigidbody>();body.mass=.35f;body.collisionDetectionMode=CollisionDetectionMode.ContinuousSpeculative;
            g.AddComponent<Pickup>().id=id;
            void Part(Material m,float x,float y,float z,float w,float h,float d,float angle=0)
            {
                Piece(t,m,x,y,z,w,h,d,"Inlay",2).transform.localRotation=Quaternion.Euler(0,angle,0);
            }
            void Disc(Material m,float x,float y,float z,float w,float h)
                =>Round(t,m,x,y,z,w,h,w,2);
            if(id.ToString().EndsWith("Key"))
            {
                Disc(brass,-.09f,0,0,.117f,.036f);Disc(black,-.09f,0,0,.054f,.039f);
                Part(brass,.038f,0,0,.229f,.035f,.032f);
                for(int i=0;i<2+(int)id%3;i++)Part(brass,.137f-.026f*i,0,.027f,.019f,.032f,.062f);
            }
            else switch(id)
            {
                case Relic.Cutters:case Relic.Pliers:
                    for(int s=-1;s<=1;s+=2)Part(iron,0,0,0,.32f,.04f,.04f,22*s);
                    Disc(brass,0,0,0,.06f,.063f);break;
                case Relic.Lever:case Relic.Wrench:case Relic.Crowbar:case Relic.Screwdriver:case Relic.Hammer:case Relic.Crank:
                    Part(iron,0,0,0,.31f,.048f,.045f);
                    Part(oak,-.085f,0,0,.16f,.06f,.064f);
                    if(id!=Relic.Screwdriver)Part(iron,.11f,0,.023f,.066f,.056f,.144f,id==Relic.Crowbar?26:0);
                    break;
                case Relic.Torch:case Relic.Fuse:case Relic.Plug:case Relic.Cells:
                    Round(t,iron,0,0,0,.087f,.27f,.087f,2).transform.localRotation=Quaternion.Euler(0,0,90);
                    Disc(brass,.1f,0,0,.094f,.088f);break;
                case Relic.Gear:case Relic.Medal:case Relic.Rotor:case Relic.Rope:
                    Disc(id==Relic.Rope?oak:brass,0,0,0,.19f,.052f);
                    for(int i=0;i<9;i++)Part(iron,0,0,0,.224f,.043f,.024f,i*20);
                    Disc(black,0,0,0,.078f,.058f);break;
                case Relic.Bear:case Relic.Stone:
                    Box("Body",Vector3.zero,V(.19f,.16f,.175f),id==Relic.Bear?cloth:plaster,t,2,PrimitiveType.Sphere);
                    if(id==Relic.Bear)foreach(int s in new[]{-1,1}){Disc(oak,-.081f,0,s*.067f,.07f,.06f);Disc(black,-.024f,.07f,s*.036f,.026f,.025f);}
                    break;
                case Relic.Battery:case Relic.Engine:case Relic.Petrol:
                    body.mass=2.5f;Part(id==Relic.Petrol?cloth:iron,0,0,0,.284f,.135f,.175f);
                    Disc(brass,.09f,.07f,0,.054f,.052f);Disc(black,-.09f,.07f,0,.054f,.052f);break;
                case Relic.Plank:case Relic.Scrap:
                    Part(id==Relic.Plank?oak:iron,0,0,0,.34f,.055f,.107f);break;
                default:
                    Part(id==Relic.Book?cloth:plaster,0,0,0,.29f,.04f,.21f);
                    for(int i=0;i<4;i++)Part(iron,0,.023f,-.06f+i*.036f,.21f-i*.018f,.006f,.006f);
                    break;
            }
            var asset=PrefabUtility.SaveAsPrefabAsset(g,"Assets/Prefabs/"+id+".prefab");
            Object.DestroyImmediate(g);
            return asset.GetComponent<Pickup>();
        }
    }
}
