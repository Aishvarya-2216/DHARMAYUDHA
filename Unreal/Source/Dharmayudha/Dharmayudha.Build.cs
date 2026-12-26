using UnrealBuildTool;
public class Dharmayudha : ModuleRules
{
    public Dharmayudha(ReadOnlyTargetRules target) : base(target)
    {
        PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
        PublicDependencyModuleNames.AddRange(new[] { "Core", "CoreUObject", "Engine", "InputCore" });
        PrivateDependencyModuleNames.AddRange(new[] { "AnimationCore", "Niagara", "RHI", "RenderCore", "Slate", "SlateCore", "LevelSequence", "MovieScene", "MovieSceneTracks", "MotionCombatSystem" });
    }
}
