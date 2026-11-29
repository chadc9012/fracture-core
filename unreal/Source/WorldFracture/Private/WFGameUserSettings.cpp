#include "WFGameUserSettings.h"

#include "HAL/IConsoleManager.h"
#include "RHI.h"
#include "RenderUtils.h"
#include "Engine/Engine.h"

UWFGameUserSettings::UWFGameUserSettings()
{
}

UWFGameUserSettings* UWFGameUserSettings::Get()
{
	return GEngine ? Cast<UWFGameUserSettings>(GEngine->GetGameUserSettings()) : nullptr;
}

void UWFGameUserSettings::SetToDefaults()
{
	Super::SetToDefaults();
	bRayTracing = false;
	ResolutionScalePercent = 100.f;
	// keep bAutoDetected: "reset to defaults" in the menu should not re-run the benchmark
}

bool UWFGameUserSettings::RayTracingSupported()
{
	// the card can (GRHISupportsRayTracing) and the project ships with ray tracing compiled in (r.RayTracing=True in
	// DefaultEngine.ini, read at startup)
	return GRHISupportsRayTracing && IsRayTracingEnabled();
}

void UWFGameUserSettings::SetResolutionScalePercent(float Percent)
{
	ResolutionScalePercent = FMath::Clamp(Percent, 50.f, 100.f);
}

void UWFGameUserSettings::ApplyNonResolutionSettings()
{
	Super::ApplyNonResolutionSettings();
	IConsoleManager& Console = IConsoleManager::Get();
	if (IConsoleVariable* ScreenPercentage = Console.FindConsoleVariable(TEXT("r.ScreenPercentage")))
		ScreenPercentage->Set(FMath::Clamp(ResolutionScalePercent, 50.f, 100.f), ECVF_SetByGameSetting);
	const bool bRT = bRayTracing && RayTracingSupported();
	if (IConsoleVariable* LumenHwrt = Console.FindConsoleVariable(TEXT("r.Lumen.HardwareRayTracing")))
		LumenHwrt->Set(bRT ? 1 : 0, ECVF_SetByGameSetting);
}

void UWFGameUserSettings::FirstRunSetup()
{
#if PLATFORM_DESKTOP
	if (bAutoDetected) return;
	// Unreal's CPU/GPU benchmark picks a preset per group; cap it at Epic (Cinematic is for screenshots) and start at
	// the screen's native resolution, borderless
	RunHardwareBenchmark();
	ApplyHardwareBenchmarkResults();
	if (GetOverallScalabilityLevel() > 3) SetOverallScalabilityLevel(3);
	SetFullscreenMode(EWindowMode::WindowedFullscreen);
	SetScreenResolution(GetDesktopResolution());
	bAutoDetected = true;
	ApplySettings(false);
	SaveSettings();
#endif
}
