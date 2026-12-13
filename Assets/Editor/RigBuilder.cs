using System;
using System.Linq;
using UnityEngine;
using UnityEditor;
using UnityEditor.Animations;


namespace Nexus.Editor
{
    sealed class KeeperImport : AssetPostprocessor
    {
        void OnPreprocessModel()
        {
            if (!assetPath.EndsWith("/Keeper.fbx")) return;
            var m=(ModelImporter)assetImporter;
            m.animationType=ModelImporterAnimationType.Generic;
            m.importAnimation=true;
            m.optimizeGameObjects=false;
            m.isReadable=true;
            m.materialImportMode=ModelImporterMaterialImportMode.ImportStandard;
            var clips=m.defaultClipAnimations;
            foreach(var clip in clips)
            {
                clip.name=clip.takeName.Split('|').Last();
                clip.loopTime=new[]{"Walk","Run","Idle","Up","Down","Stun"}.Contains(clip.name);
            }
            if(clips.Length>0) m.clipAnimations=clips;
        }
    }
    public static class RigBuilder
    {
        const string File="Assets/Models/Keeper.fbx";
        public static Keeper Build(Vector3 p)
        {
            var prefab=AssetDatabase.LoadAssetAtPath<GameObject>(File);
            var root=new GameObject("Grandpa");
            root.transform.position=p;
            var body=UnityEngine.Object.Instantiate(prefab,root.transform,false);
            var head=body.GetComponentsInChildren<Transform>().First(t=>t.name=="Head");
            if(head.position.z<p.z) body.transform.Rotate(0,180,0);
            foreach(var r in body.GetComponentsInChildren<SkinnedMeshRenderer>())
                Estate.Atlas(r);
            var keeper=root.AddComponent<Keeper>();
            var animator=keeper.animator=body.GetComponent<Animator>() ?? body.AddComponent<Animator>();
            animator.applyRootMotion=false;
            var clips=AssetDatabase.LoadAllAssetsAtPath(File).OfType<AnimationClip>()
                .Where(c=>!c.name.StartsWith("__")).ToDictionary(c=>c.name.Split('|').Last());
            const string controllerPath="Assets/Animations/Keeper.controller";
            if(AssetDatabase.LoadAssetAtPath<AnimatorController>(controllerPath))AssetDatabase.DeleteAsset(controllerPath);
            var controller=AnimatorController.CreateAnimatorControllerAtPath(controllerPath);
            controller.AddParameter("Speed",AnimatorControllerParameterType.Float);
            var sm=controller.layers[0].stateMachine;
            var tree=new BlendTree {name="Stride",blendParameter="Speed",useAutomaticThresholds=false};
            AssetDatabase.AddObjectToAsset(tree,controller);
            tree.AddChild(clips["Idle"],0);tree.AddChild(clips["Walk"],1.65f);tree.AddChild(clips["Run"],3.8f);
            var normal=sm.AddState("Stride");normal.motion=tree;
            sm.defaultState=normal;
            foreach(var pair in clips)
            {
                var state=sm.AddState(pair.Key);state.motion=pair.Value;
                if(pair.Key=="Stun") continue;
                var back=state.AddTransition(normal);
                back.hasExitTime=true;back.exitTime=.93f;back.duration=.12f;
            }
            animator.runtimeAnimatorController=controller;
            var agent=keeper.GetComponent<UnityEngine.AI.NavMeshAgent>();
            agent.radius=.34f;agent.height=1.92f;agent.acceleration=9;agent.angularSpeed=260;agent.stoppingDistance=.4f;
            return keeper;
        }
    }
}
