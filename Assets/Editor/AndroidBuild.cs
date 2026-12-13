using UnityEditor;
using UnityEditor.Build;
using UnityEditor.Build.Reporting;
using UnityEngine;
using System.IO;

namespace Nexus.Editor
{
    public static class AndroidBuild
    {
        [MenuItem("Nexus/Build Android APK")]
        public static void Run()
        {
            if(EditorUserBuildSettings.activeBuildTarget!=BuildTarget.Android)
                throw new BuildFailedException("Select Android or use -buildTarget Android first");
            var android=NamedBuildTarget.Android;
            PlayerSettings.companyName="NEXUS PRODUCTION";
            PlayerSettings.productName="Grandpa: No Escape";
            PlayerSettings.SetApplicationIdentifier(android,"com.nexus.grandpanoescape");
            PlayerSettings.bundleVersion="0.2.0";
            PlayerSettings.Android.bundleVersionCode=2;
            PlayerSettings.Android.minSdkVersion=AndroidSdkVersions.AndroidApiLevel26;
            PlayerSettings.Android.targetSdkVersion=AndroidSdkVersions.AndroidApiLevel35;
            PlayerSettings.Android.targetArchitectures=AndroidArchitecture.ARM64 | AndroidArchitecture.ARMv7;
            PlayerSettings.Android.forceInternetPermission=false;
            PlayerSettings.Android.buildApkPerCpuArchitecture=false;
            PlayerSettings.Android.useCustomKeystore=false;
            PlayerSettings.SetScriptingBackend(android,ScriptingImplementation.IL2CPP);
            PlayerSettings.SetStaticBatchingForPlatform(BuildTarget.Android,true);
            PlayerSettings.defaultInterfaceOrientation=UIOrientation.LandscapeLeft;
            EditorUserBuildSettings.buildAppBundle=false;
            EditorUserBuildSettings.androidBuildSubtarget=MobileTextureSubtarget.ETC2;
            Estate.Generate();
            if(System.Array.IndexOf(System.Environment.GetCommandLineArgs(),"-bakeAshwick")>=0)Estate.Bake();
            Directory.CreateDirectory("build/Android");
            var report=BuildPipeline.BuildPlayer(new BuildPlayerOptions {
                scenes=new[]{Estate.Intro,Estate.Path},locationPathName="build/Android/Grandpa-0.2.0.apk",
                target=BuildTarget.Android,options=BuildOptions.StrictMode
            });
            if(report.summary.result!=BuildResult.Succeeded)
                throw new BuildFailedException(report.summary.result.ToString());
        }
    }
}
