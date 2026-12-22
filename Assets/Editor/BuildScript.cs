using System;
using System.IO;
using UnityEditor;
using UnityEditor.Build;
using UnityEditor.Build.Reporting;
using UnityEditor.SceneManagement;
using UnityEngine;

public static class BuildScript
{
    public static void Build()
    {
        Directory.CreateDirectory("Assets/Scenes");
        Directory.CreateDirectory("Assets/Resources");
        AssetDatabase.Refresh();

        // Material ini memastikan shader Standard ikut masuk ke APK.
        AssetDatabase.CreateAsset(new Material(Shader.Find("Standard")), "Assets/Resources/Base.mat");

        const string scenePath = "Assets/Scenes/Main.unity";
        var scene = EditorSceneManager.NewScene(NewSceneSetup.DefaultGameObjects, NewSceneMode.Single);
        EditorSceneManager.SaveScene(scene, scenePath);
        AssetDatabase.SaveAssets();

        PlayerSettings.companyName = "Boss";
        PlayerSettings.productName = "Adventure Rojali";
        PlayerSettings.SetApplicationIdentifier(NamedBuildTarget.Android, "com.boss.adventurerojali");
        PlayerSettings.defaultInterfaceOrientation = UIOrientation.LandscapeLeft;
        PlayerSettings.stripEngineCode = false;
        PlayerSettings.SetScriptingBackend(NamedBuildTarget.Android, ScriptingImplementation.IL2CPP);
        PlayerSettings.Android.targetArchitectures = AndroidArchitecture.ARM64 | AndroidArchitecture.ARMv7;
        EditorUserBuildSettings.buildAppBundle = false;

        string path = Argument("-customBuildPath") ?? "build/Android/AdventureRojali.apk";
        if (!path.EndsWith(".apk")) path += ".apk";
        Directory.CreateDirectory(Path.GetDirectoryName(path));

        var report = BuildPipeline.BuildPlayer(new BuildPlayerOptions
        {
            scenes = new[] { scenePath },
            locationPathName = path,
            target = BuildTarget.Android,
            options = BuildOptions.None
        });

        EditorApplication.Exit(report.summary.result == BuildResult.Succeeded ? 0 : 1);
    }

    static string Argument(string name)
    {
        var args = Environment.GetCommandLineArgs();
        int i = Array.IndexOf(args, name);
        return i >= 0 && i + 1 < args.Length ? args[i + 1] : null;
    }
}
