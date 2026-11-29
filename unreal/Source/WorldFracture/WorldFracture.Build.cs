using UnrealBuildTool;

/** The game module: actors, pawns, game mode and HUD. Rules (rewards, quests, missions) come from WorldFractureCore. */
public class WorldFracture : ModuleRules
{
	public WorldFracture(ReadOnlyTargetRules Target) : base(Target)
	{
		PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;

		PublicDependencyModuleNames.AddRange(new string[]
		{
			"Core",
			"CoreUObject",
			"Engine",
			"RHI", // AWFAtmosphere reads the feature level (mobile renderer or desktop)
			"InputCore",
			"EnhancedInput",
			"ProceduralMeshComponent", // AWFTerrain's streamed ground tiles
			"AIModule",
			"Json",
			"WorldFractureCore",
			"RenderCore", // UWFGameUserSettings asks whether ray tracing is compiled in
			"OnlineSubsystem", // UWFSteamSubsystem: achievements, presence, the Steam name (Steam version)
			"OnlineSubsystemUtils",
			"CoreOnline", // FUniqueNetId
		});
		// Steam itself is loaded at run time where the plugin exists (PC); phones fall back to no online subsystem
		if (Target.Platform == UnrealTargetPlatform.Win64 || Target.Platform == UnrealTargetPlatform.Mac || Target.Platform == UnrealTargetPlatform.Linux)
		{
			DynamicallyLoadedModuleNames.Add("OnlineSubsystemSteam");
		}
	}
}
