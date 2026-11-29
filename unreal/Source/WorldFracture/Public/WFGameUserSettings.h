#pragma once

#include "CoreMinimal.h"
#include "GameFramework/GameUserSettings.h"
#include "WFGameUserSettings.generated.h"

/**
 * The PC graphics and display settings (Steam version, owner Nov 28: "better graphics"). Unreal's own
 * UGameUserSettings — window mode, resolution, v-sync, frame cap, the five quality presets (Low / Medium / High / Epic /
 * Cinematic, each driving Lumen, shadows, foliage, post and textures through Config/DefaultScalability.ini) — plus:
 *  - the 3D resolution scale TSR renders at before it upscales (r.ScreenPercentage, 50..100 %),
 *  - hardware ray tracing for Lumen on cards that have it (sharper reflections and bounce light),
 *  - a one-time hardware benchmark on the first launch that picks the preset for the machine.
 * Saved to GameUserSettings.ini in the player's saved folder. Registered in Config/DefaultEngine.ini
 * ([/Script/Engine.Engine] GameUserSettingsClassName). The in-game menu is AWFHUD's SETTINGS panel (F10 / Esc).
 */
UCLASS(config = GameUserSettings, configdonotcheckdefaults)
class WORLDFRACTURE_API UWFGameUserSettings : public UGameUserSettings
{
	GENERATED_BODY()

public:
	UWFGameUserSettings();

	static UWFGameUserSettings* Get();

	virtual void ApplyNonResolutionSettings() override;
	virtual void SetToDefaults() override;

	/** First launch on a PC: run Unreal's hardware benchmark, take its preset, apply and save. No-op afterwards. */
	void FirstRunSetup();

	/** The machine and the build can run hardware ray tracing (an RTX / RX 6000+ class card on DX12). */
	static bool RayTracingSupported();

	UFUNCTION(BlueprintCallable, Category = "World Fracture|Settings") void SetResolutionScalePercent(float Percent);
	UFUNCTION(BlueprintPure, Category = "World Fracture|Settings") float GetResolutionScalePercent() const { return ResolutionScalePercent; }
	UFUNCTION(BlueprintCallable, Category = "World Fracture|Settings") void SetRayTracing(bool bOn) { bRayTracing = bOn; }
	UFUNCTION(BlueprintPure, Category = "World Fracture|Settings") bool GetRayTracing() const { return bRayTracing; }

	/** Ray-traced Lumen when the card can (off by default: the benchmark leaves it to the player). */
	UPROPERTY(config) bool bRayTracing = false;
	/** TSR's input resolution as a share of the output (100 = native). */
	UPROPERTY(config) float ResolutionScalePercent = 100.f;
	/** The first-run benchmark has picked the preset. */
	UPROPERTY(config) bool bAutoDetected = false;
};
