using System;
using System.Linq;
using System.Collections.Generic;

namespace Nexus
{
    public static class SpawnManager
    {
        public static readonly Relic[] All=Enum.GetValues(typeof(Relic)).Cast<Relic>().Skip(1).ToArray();

        // A slot is a physical location behind zero or more locks. Try a permutation,
        // then independently simulate acquiring everything accessible until a fixed point.
        public static Relic[] Deal(int seed, Site[][] locks)
        {
            if(locks.Length<All.Length)throw new ArgumentException("Not enough sockets");
            var random=new Random(seed);
            var deck=new Relic[locks.Length];
            Array.Copy(All,deck,All.Length);
            for(int trial=0;trial<512;trial++)
            {
                for(int i=deck.Length-1;i>0;--i)
                {
                    int j=random.Next(i+1);
                    (deck[i],deck[j])=(deck[j],deck[i]);
                }
                if(Reachable(deck,locks))return deck;
            }
            throw new InvalidOperationException("No solvable item layout for seed "+seed);
        }
        public static bool Reachable(Relic[] deck,Site[][] locks)
        {
            if(deck.Length!=locks.Length)return false;
            var p=new Progress {codeEntered=true,safeEntered=true,level=Level.Nightmare};
            long before;
            do
            {
                before=p.installed;
                for(int i=0;i<deck.Length;i++)
                    if(deck[i]!=Relic.None && !p.Has(deck[i]) && locks[i].All(p.Ready)) p.Install(deck[i]);
            } while(before!=p.installed);
            return All.All(p.Has) && p.Won(Site.Front) && p.Won(Site.Car) && p.Won(Site.Tunnel) && p.Won(Site.Gate);
        }
    }
}
