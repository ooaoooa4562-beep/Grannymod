using NUnit.Framework;
using UnityEngine;
using UnityEngine.SceneManagement;
using UnityEngine.TestTools;
using System.Collections;
using System.Linq;

namespace Nexus.Tests
{
    // A clean PlayMode-only runner has not run the EditMode fixture.
    public class ManorTests : IPrebuildSetup
    {
        public void Setup()
        {
#if UNITY_EDITOR
            System.Type.GetType("Nexus.Editor.Estate, Nexus.Editor",true).GetMethod("Generate").Invoke(null,null);
#endif
        }
        string original;
        [SetUp] public void Isolate()
        {
            original=Journal.FileName;
            Journal.FileName=System.IO.Path.Combine(Application.temporaryCachePath,"nexus-test-"+System.Guid.NewGuid()+".json");
        }
        [TearDown] public void Restore(){Journal.Clear();Journal.FileName=original;}
        [UnityTest]
        public IEnumerator PracticeAndPhysicalObjects()
        {
            yield return SceneManager.LoadSceneAsync("Ashwick");
            yield return null;
            var g=Session.Current;
            g.options.level=Level.Practice;
            g.Begin(false);
            yield return new WaitForSeconds(3);
            Assert.IsTrue(g.playing);
            Assert.IsFalse(g.keeper.gameObject.activeSelf);
            Assert.That(g.player.transform.position.y,Is.EqualTo(Map.Rise).Within(.18f));
            var items=Object.FindObjectsByType<Pickup>(FindObjectsSortMode.None);
            Assert.AreEqual(37,items.Length);
            foreach(var pickup in items)
            {
                var p=pickup.transform.position;
                Assert.Greater(p.y,-4,pickup.id.ToString());
                pickup.Hold(g.player.view.transform);
                Assert.IsTrue(pickup.GetComponent<Rigidbody>().isKinematic);
                pickup.Drop(p,Vector3.zero);
                Assert.IsFalse(pickup.GetComponent<Rigidbody>().isKinematic);
            }
            var doors=Object.FindObjectsByType<Fixture>(FindObjectsSortMode.None);
            foreach(var f in doors.Where(d=>d.kind==Kind.Door && !d.Locked))f.Use(g.player);
            yield return new WaitForSeconds(.8f);
            foreach(var f in doors.Where(d=>d.kind==Kind.Door && !d.Locked))
                Assert.IsTrue(f.open && !f.Moving,f.name);
            foreach(var f in doors.Where(d=>d.kind==Kind.Hide))
            {
                Vector3 initial=g.player.view.transform.position;
                g.player.Hide(f);
                Assert.AreSame(f,g.player.hidden);
                g.player.Tick(Vector2.zero,Vector2.zero,false,true,false,false,false);
                Assert.IsNull(g.player.hidden);
                Assert.Less((g.player.view.transform.position-initial).magnitude,.01f);
            }
            g.Save();
            Assert.AreEqual(g.state.seed,Journal.Read().progress.seed);
            g.playing=false;
        }
    }
}
