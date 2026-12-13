using NUnit.Framework;
using UnityEngine;
using UnityEngine.AI;
using UnityEditor;
using UnityEditor.SceneManagement;
using System.Linq;
using Nexus.Editor;

namespace Nexus.Tests
{
    public class EstateTests
    {
        Session session;
        [OneTimeSetUp]
        public void Generate()
        {
            Estate.Generate();
            session=Object.FindFirstObjectByType<Session>();
        }
        [OneTimeTearDown]
        public void Close()=>EditorSceneManager.NewScene(NewSceneSetup.EmptyScene,NewSceneMode.Single);
        [Test]
        public void AllRoomsAndRoutesAreBound()
        {
            Assert.That(session.sockets.Length,Is.EqualTo(Map.Locks().Length));
            Assert.That(session.models.Select(m=>m.id),Is.EquivalentTo(SpawnManager.All));
            var fixtures=Object.FindObjectsByType<Fixture>(FindObjectsSortMode.None);
            foreach(var site in Progress.Needs.Keys)
                Assert.IsTrue(fixtures.Any(f=>f.site==site),site.ToString());
            foreach(var door in fixtures.Where(f=>f.kind==Kind.Door))
            {
                Assert.IsNotNull(door.moving,door.name);
                Assert.IsTrue(door.slide!=Vector3.zero || door.pivot!=Vector3.zero,door.name);
            }
            foreach(var point in session.sockets)
            {
                Assert.IsTrue(Physics.Raycast(point.position,Vector3.down,1,Explorer.Solid),point.name);
                Assert.IsFalse(Physics.CheckBox(point.position,new Vector3(.15f,.06f,.09f),point.rotation,Explorer.Solid),point.name);
            }
        }
        [Test]
        public void BonesAndAnimationLibrary()
        {
            var clips=session.keeper.animator.runtimeAnimatorController.animationClips;
            Assert.AreEqual(21,clips.Select(c=>c.name).Distinct().Count());
            foreach(var c in clips)Assert.Greater(c.length,.4f,c.name);
            Assert.GreaterOrEqual(session.keeper.GetComponentInChildren<SkinnedMeshRenderer>().bones.Length,12);
        }
        [Test]
        public void EveryFloorHasContinuousNavigation()
        {
            var path=new NavMeshPath();
            Assert.IsTrue(NavMesh.SamplePosition(new Vector3(0,0,-7),out var source,1,NavMesh.AllAreas));
            foreach(var p in new[]{new Vector3(0,-3.6f,7),new Vector3(0,3.6f,7),new Vector3(0,7.2f,7),new Vector3(0,0,20)})
            {
                Assert.IsTrue(NavMesh.SamplePosition(p,out var end,1,NavMesh.AllAreas),p.ToString());
                Assert.IsTrue(NavMesh.CalculatePath(source.position,end.position,NavMesh.AllAreas,path));
                Assert.AreEqual(NavMeshPathStatus.PathComplete,path.status,p.ToString());
            }
        }
        [Test]
        public void ThousandsOfSolvableLayouts()
        {
            var locks=Map.Locks();
            for(int seed=0;seed<2048;seed++)
            {
                var deck=SpawnManager.Deal(seed,locks);
                Assert.IsTrue(SpawnManager.Reachable(deck,locks));
                Assert.AreEqual(37,deck.Where(i=>i!=Relic.None).Distinct().Count());
            }
        }
        [Test]
        public void AllDifficultiesAndFinalLocks()
        {
            foreach(Level level in System.Enum.GetValues(typeof(Level)))
            {
                var p=new Progress {level=level,codeEntered=true,safeEntered=true};
                foreach(var item in SpawnManager.All)p.Install(item);
                foreach(var route in new[]{Site.Front,Site.Car,Site.Tunnel,Site.Gate})
                {
                    Assert.IsTrue(p.Won(route));
                    foreach(var id in Progress.Needs[route])
                    {
                        var copy=JsonUtility.FromJson<Progress>(JsonUtility.ToJson(p));
                        copy.installed &= ~(1L<<(int)id);
                        Assert.IsFalse(copy.Won(route));
                    }
                }
                for(int i=1;i<=5;i++)Assert.IsTrue(p.NextDay());
                Assert.IsFalse(p.NextDay());
            }
        }
    }
}
