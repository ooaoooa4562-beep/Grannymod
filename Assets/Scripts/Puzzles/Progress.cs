using System;
using System.Collections.Generic;
using System.Linq;

namespace Nexus
{
    public enum Level { Practice, Easy, Normal, Hard, Extreme, Nightmare }
    public enum Site { Free, Workshop, Garage, Shed, Safe, Study, Vent, Well, Gallery, Nursery, Library, Loft, Fusebox,
        Hatch, Shutter, Alarm, Dynamo, Memorial, Front, Car, Tunnel, Gate }
    public enum Relic { None, MainKey, GarageKey, ShedKey, SafeKey, CarKey, GateKey, WorkshopKey, CellarKey,
        Hammer, Screwdriver, Cutters, Wrench, Crowbar, Pliers, Fuse, Battery, Petrol, Plug, Engine, Gear, Lever,
        Crank, Rope, Plank, Book, SafeCode, PortraitLeft, PortraitRight, Medal, Bear, Torch, Cells, Stone, Scrap,
        ToyKey, Note, Rotor }

    [Serializable]
    public sealed class Progress
    {
        public int seed, day=1;
        public Level level;
        public long installed;
        public bool codeEntered, safeEntered;
        public string Code(bool safe) => new Random(seed ^ (safe ? 927 : 414)).Next(1000,10000).ToString();
        public static readonly Dictionary<Site,Relic[]> Needs=new Dictionary<Site,Relic[]>
        {
            [Site.Free]=Array.Empty<Relic>(),
            [Site.Workshop]=new[]{Relic.WorkshopKey},
            [Site.Garage]=new[]{Relic.GarageKey},
            [Site.Shed]=new[]{Relic.ShedKey},
            [Site.Safe]=new[]{Relic.SafeKey,Relic.SafeCode},
            [Site.Study]=new[]{Relic.CellarKey},
            [Site.Vent]=new[]{Relic.Screwdriver},
            [Site.Well]=new[]{Relic.Crank,Relic.Rope},
            [Site.Gallery]=new[]{Relic.PortraitLeft,Relic.PortraitRight},
            [Site.Nursery]=new[]{Relic.ToyKey},
            [Site.Library]=new[]{Relic.Book},
            [Site.Loft]=new[]{Relic.Crowbar},
            [Site.Fusebox]=new[]{Relic.Fuse,Relic.Pliers},
            [Site.Hatch]=new[]{Relic.Wrench,Relic.Lever},
            [Site.Shutter]=new[]{Relic.Gear},
            [Site.Alarm]=new[]{Relic.Cutters},
            [Site.Dynamo]=new[]{Relic.Scrap,Relic.Plank},
            [Site.Memorial]=new[]{Relic.Medal,Relic.Bear},
            [Site.Front]=new[]{Relic.MainKey,Relic.Hammer,Relic.Note},
            [Site.Car]=new[]{Relic.Battery,Relic.Petrol,Relic.Plug,Relic.Engine,Relic.CarKey},
            [Site.Tunnel]=new[]{Relic.Rotor},
            [Site.Gate]=new[]{Relic.GateKey}
        };
        public bool Has(Relic id)=> (installed & (1L << (int)id))!=0;
        public void Install(Relic id)=>installed|=1L << (int)id;
        public bool Accepts(Site site,Relic id)=>!Has(id) && Array.IndexOf(Needs[site],id)>=0;
        public bool NeedsCode(Site s)=>(s==Site.Front || s==Site.Safe) && Needs[s].All(Has) && !Ready(s);
        public bool Ready(Site s) => Needs[s].All(Has) && (s!=Site.Front || codeEntered) && (s!=Site.Safe || safeEntered);
        public Site Missing(Site s)
        {
            bool hard=level>=Level.Hard;
            switch(s)
            {
                case Site.Front:
                    if(!Ready(Site.Alarm))return Site.Alarm;
                    if(hard && !Ready(Site.Fusebox))return Site.Fusebox;
                    break;
                case Site.Car:
                    if(!Ready(Site.Garage))return Site.Garage;
                    if(!Ready(Site.Shutter))return Site.Shutter;
                    if(hard && !Ready(Site.Workshop))return Site.Workshop;
                    break;
                case Site.Tunnel:
                    if(!Ready(Site.Hatch))return Site.Hatch;
                    if(hard && !Ready(Site.Library))return Site.Library;
                    break;
                case Site.Gate:
                    if(!Ready(Site.Shed))return Site.Shed;
                    if(!Ready(Site.Dynamo))return Site.Dynamo;
                    if(hard && !Ready(Site.Well))return Site.Well;
                    break;
            }
            if(s>=Site.Front && level>=Level.Extreme && !Ready(Site.Safe)) return Site.Safe;
            return Site.Free;
        }
        public bool Won(Site s)=>s>=Site.Front && Ready(s) && Missing(s)==Site.Free;
        public bool NextDay()
        {
            if(day>=(Ready(Site.Memorial)?6:5))return false;
            day++;
            return true;
        }
    }
}
