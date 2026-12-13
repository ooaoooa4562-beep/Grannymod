using System.Collections.Generic;

namespace Nexus
{
    public static class Map
    {
        public const float Rise=3.6f;
        public sealed class Wing
        {
            public int floor, side;
            public string[] names;
            public float[] bounds;
            public Wing(int f,int s,string names,params float[] limits)
            {
                floor=f;side=s;this.names=names.Split('|');bounds=limits;
            }
        }
        public static readonly Wing[] Wings={
            new Wing(-1,-1,"Garage|Workshop|Boiler|Drain",-14,-5,2,9,14),
            new Wing(-1,1,"Vault|Switchgear|Dungeon|Crypt",-14,-7,-1,6,14),
            new Wing(0,-1,"Parlour|Dining|Kitchen",-14,-3,5,14),
            new Wing(0,1,"Study|Washroom|Larder|Conservatory",-14,-6,0,6,14),
            new Wing(1,-1,"Guest|Nursery|Bath|Gallery",-14,-6,1,7,14),
            new Wing(1,1,"Master|Library|Archive",-14,-5,4,14),
            new Wing(2,-1,"Boxes|Ruins|Loft",-14,-4,7,14),
            new Wing(2,1,"Dormitory|Ventilation|Cache",-14,-6,3,14)
        };
        public static Site Lock(string room)
        {
            switch(room)
            {
                case "Garage":return Site.Garage;
                case "Workshop":return Site.Workshop;
                case "Drain":case "Study":return Site.Study;
                case "Loft":return Site.Loft;
                case "Archive":return Site.Library;
                case "Shed":return Site.Shed;
                default:return Site.Free;
            }
        }
        public static Site Container(string room)
        {
            switch(room)
            {
                case "Vault":return Site.Safe;
                case "Ventilation":return Site.Vent;
                case "Gallery":return Site.Gallery;
                case "Nursery":return Site.Nursery;
                case "Switchgear":return Site.Fusebox;
                case "Crypt":return Site.Hatch;
                default:return Site.Free;
            }
        }
        public static IEnumerable<string> Rooms()
        {
            foreach(var w in Wings)foreach(string n in w.names)yield return n;
            yield return "Shed";yield return "Greenhouse";
        }
        public static Site[][] Locks()
        {
            var slots=new List<Site[]>();
            foreach(string room in Rooms())
            {
                slots.Add(new[]{Lock(room),Container(room)});
                if(Extra(room))slots.Add(new[]{Lock(room)});
            }
            slots.Add(new[]{Site.Well});
            return slots.ToArray();
        }
        public static bool Extra(string room)=>room=="Guest" || room=="Master" || room=="Parlour" ||
            room=="Garage" || room=="Kitchen" || room=="Library" || room=="Boiler" ||
            room=="Dormitory" || room=="Greenhouse" || room=="Drain" || room=="Cache";
    }
}
