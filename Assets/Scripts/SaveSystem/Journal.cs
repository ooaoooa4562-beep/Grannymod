using UnityEngine;
using System;
using System.IO;
using System.Collections.Generic;

namespace Nexus
{
    [Serializable]
    public sealed class Journal
    {
        [Serializable]
        public struct Entry { public Relic item;public Vector3 position;public Quaternion rotation; }
        public Progress progress;
        public List<Entry> dropped=new List<Entry>();
        public static string FileName {get;set;}=Path.Combine(Application.persistentDataPath,"ashwick-v2.json");
        public static bool Exists=>File.Exists(FileName);
        public static void Clear(){if(Exists)File.Delete(FileName);}
        public static Journal Read()
        {
            try
            {
                if(!Exists)return null;
                var record=JsonUtility.FromJson<Journal>(File.ReadAllText(FileName));
                if(record?.progress==null || record.progress.day<1 || record.progress.day>6 || record.dropped==null)return null;
                return record;
            }
            catch(Exception e){Debug.LogWarning(e.Message);return null;}
        }
        public void Restore(Pickup pickup)
        {
            foreach(var e in dropped)
                if(e.item==pickup.id && e.position.y>-5 && e.position.sqrMagnitude<2304)
                    pickup.transform.SetPositionAndRotation(e.position,e.rotation);
        }
        public static void Write(Progress p)
        {
            try
            {
                var journal=new Journal {progress=p};
                foreach(var loot in UnityEngine.Object.FindObjectsByType<Pickup>(FindObjectsSortMode.None))
                    if(!loot.held && !p.Has(loot.id))journal.dropped.Add(new Entry {item=loot.id,position=loot.transform.position,rotation=loot.transform.rotation});
                File.WriteAllText(FileName+".new",JsonUtility.ToJson(journal));
                if(Exists)File.Replace(FileName+".new",FileName,null);
                else File.Move(FileName+".new",FileName);
            }
            catch(Exception e){Debug.LogWarning(e.Message);Session.Current.Hint(Lex.Text("Save failed"));}
        }
    }
}
