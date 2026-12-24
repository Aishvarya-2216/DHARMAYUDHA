using UnrealBuildTool;
public class DharmayudhaEditorTarget : TargetRules
{
    public DharmayudhaEditorTarget(TargetInfo target) : base(target)
    {
        Type = TargetType.Editor;
        DefaultBuildSettings = BuildSettingsVersion.V6;
        IncludeOrderVersion = EngineIncludeOrderVersion.Unreal5_9;
        ExtraModuleNames.Add("Dharmayudha");
    }
}
