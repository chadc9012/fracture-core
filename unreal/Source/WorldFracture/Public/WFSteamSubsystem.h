#pragma once

#include "CoreMinimal.h"
#include "Subsystems/GameInstanceSubsystem.h"
#include "Interfaces/OnlineAchievementsInterface.h"
#include "WFSteamSubsystem.generated.h"

/**
 * Steam for the PC release (owner, Nov 28: "start working on steam version with better graphics", on Unreal).
 *
 * Talks to Steam through Unreal's own OnlineSubsystemSteam (enabled in WorldFracture.uproject, configured in
 * Config/DefaultEngine.ini [OnlineSubsystemSteam]): the player's Steam name, achievements and rich presence. It listens
 * to the game's own events — level-ups, the Fracture Descent quest chain, mission first clears, Unique Scenario kills,
 * worlds unlocked — so no gameplay code has to know Steam exists. Off Steam (a phone, the editor without Steam running,
 * a build launched outside the client) every call quietly does nothing.
 *
 * The achievement ids are the API names to create in Steamworks (App Admin > Stats & Achievements); the list is
 * docs in unreal/steam/README.md and Config/DefaultEngine.ini (Achievement_N_Id, which the Steam subsystem reads).
 */
UCLASS()
class WORLDFRACTURE_API UWFSteamSubsystem : public UGameInstanceSubsystem
{
	GENERATED_BODY()

public:
	virtual void Initialize(FSubsystemCollectionBase& Collection) override;
	virtual void Deinitialize() override;

	/** Steam is up and signed in (the client is running and launched the game, or steam_appid.txt in a dev build). */
	UFUNCTION(BlueprintPure, Category = "World Fracture|Steam") bool IsSteamRunning() const;
	/** The player's Steam persona name ("" off Steam): the default callsign for a new operator. */
	UFUNCTION(BlueprintPure, Category = "World Fracture|Steam") FString GetPersonaName() const;
	/** Unlocks an achievement by its Steamworks API name; queued until Steam has sent the player's achievements. */
	UFUNCTION(BlueprintCallable, Category = "World Fracture|Steam") void UnlockAchievement(const FString& Id);
	/** The line under the player's name in their friends' Steam lists ("Fracture Descent - The Failure Core"). */
	UFUNCTION(BlueprintCallable, Category = "World Fracture|Steam") void SetRichPresence(const FString& Status);

	/** Every achievement the game awards, in the order DefaultEngine.ini lists them (Achievement_N_Id). */
	static const TArray<FString>& AchievementIds();

private:
	UFUNCTION() void HandleLevelUp(int32 NewLevel);
	UFUNCTION() void HandleQuestCompleted(const FString& QuestId);
	UFUNCTION() void HandleActiveQuest(const FString& QuestId);
	UFUNCTION() void HandleScenarioClaimed(const FString& ScenarioId, bool bPaid);
	UFUNCTION() void HandleMissionPaid(const FString& MissionId, double Factor, bool bFirstClear);
	UFUNCTION() void HandleWorldUnlocked(const FString& World);

	class IOnlineSubsystem* Steam() const;
	FUniqueNetIdPtr User() const;
	void QueryAchievements();
	void Write(const FString& Id);

	/** unlocks asked for before Steam answered the query */
	TSet<FString> Pending;
	/** already unlocked on this account (from the query, and what we wrote since) */
	TSet<FString> Unlocked;
	bool bQueried = false;
	bool bQuerying = false;
};
