using UnityEngine;
using UnityEngine.Audio;
using System.Collections.Generic;

namespace Nexus
{
    [CreateAssetMenu(menuName="Nexus/Sound Bank")]
    public sealed class SoundBank : ScriptableObject
    {
        public AudioClip[] clips;
        public AudioMixerGroup output;
        Dictionary<string,AudioClip> index;
        public AudioClip Get(string id)
        {
            if(index==null)
            {
                index=new Dictionary<string,AudioClip>();
                foreach(var c in clips)index[c.name]=c;
            }
            return index[id];
        }
    }
}
