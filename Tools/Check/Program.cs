using System;
using System.Linq;
using Nexus;

foreach(var w in Map.Wings)
{
    if(w.bounds.Length!=w.names.Length+1 || w.bounds[0]!=-14 || w.bounds[^1]!=14)throw new Exception("wing coverage");
    for(int j=0;j<w.names.Length;j++)if(w.bounds[j+1]-w.bounds[j]<5)throw new Exception("room too narrow");
}
if(Map.Rooms().Distinct().Count()!=Map.Rooms().Count())throw new Exception("duplicate room");
var used=Progress.Needs.Values.SelectMany(items=>items).Concat(new[]{Relic.Stone,Relic.Cells,Relic.Torch}).OrderBy(x=>x);
if(!used.SequenceEqual(SpawnManager.All))throw new Exception("unmatched tool");
var locks=Map.Locks();
var distribution=new int[locks.Length];
var routes=new[]{Site.Front,Site.Car,Site.Tunnel,Site.Gate};
for(int seed=0;seed<10000;seed++)
{
    var deck=SpawnManager.Deal(seed,locks);
    if(!deck.SequenceEqual(SpawnManager.Deal(seed,locks)))throw new Exception("seed");
    // Alternate oracle: explicitly process uncollected slots in reverse order.
    var state=new Progress { level=Level.Nightmare,seed=seed };
    int collected=0;
    while(collected<SpawnManager.All.Length)
    {
        int old=collected;
        for(int i=deck.Length-1;i>=0;i--)
        {
            var id=deck[i];
            if(id==Relic.None || state.Has(id))continue;
            if(locks[i].Any(s=>Progress.Needs[s].Any(x=>!state.Has(x))))continue;
            if(id==Relic.SafeCode)state.safeEntered=true;
            if(id==Relic.Note)state.codeEntered=true;
            state.Install(id);collected++;
        }
        if(old==collected)throw new Exception("unreachable "+seed);
    }
    for(int i=0;i<deck.Length;i++)if(deck[i]!=Relic.None)distribution[i]++;
    foreach(Level level in Enum.GetValues<Level>())
    {
        state.level=level;
        if(routes.Any(s=>!state.Won(s)))throw new Exception("escape");
    }
}
if(distribution.Min()==0)throw new Exception("unused socket");
foreach(var s in routes)
{
    var p=new Progress{level=Level.Hard};
    foreach(var item in Progress.Needs[s])p.Install(item);
    if(p.Won(s))throw new Exception("missing lock");
}
foreach(bool safeLock in new[]{true,false})
{
    var p=new Progress {seed=284};
    var site=safeLock?Site.Safe:Site.Front;
    foreach(var item in Progress.Needs[site])p.Install(item);
    if(p.Ready(site) || !p.NeedsCode(site) || p.Code(safeLock).Length!=4)throw new Exception("code");
}
var loop=SpawnManager.Deal(42,locks);
int safe=Array.FindIndex(locks,ls=>ls.Contains(Site.Safe)),key=Array.IndexOf(loop,Relic.SafeKey);
(loop[key],loop[safe])=(loop[safe],loop[key]);
if(SpawnManager.Reachable(loop,locks))throw new Exception("safe locked inside itself");
foreach(bool bonus in new[]{false,true})
{
    var p=new Progress();
    if(bonus)foreach(var id in Progress.Needs[Site.Memorial])p.Install(id);
    while(p.NextDay())if(p.day>6)throw new Exception("infinite days");
    if(p.day!=(bonus?6:5))throw new Exception("days");
}
Console.WriteLine($"OK 10000 seeds, {distribution.Length} sockets, {SpawnManager.All.Length} items, 6 modes x 4 endings, blocked locks, cycle, days");
