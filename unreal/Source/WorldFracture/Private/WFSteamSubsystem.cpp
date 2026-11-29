#include "WFSteamSubsystem.h"

#include "OnlineSubsystem.h"
#include "OnlineSubsystemNames.h"
#include "Interfaces/OnlineIdentityInterface.h"
#include "Interfaces/OnlinePresenceInterface.h"
#include "WFProgressionSubsystem.h"
#include "WFQuestSubsystem.h"

DEFINE_LOG_CATEGORY_STATIC(LogWFSteam, Log, All);

namespace
{
	// first and last chapter of the Fracture Descent (DataTables/Quests.json)
	const TCHAR* FirstQuest = TEXT("fd-01");
	const TCHAR* LastQuest = TEXT("fd-18");
}

const TArray<FString>& UWFSteamSubsystem::AchievementIds()
{
	static const TArray<FString> Ids = {
		TEXT("WF_FIRST_STEPS"),      // finish the first Fracture Descent chapter (fd-01)
		TEXT("WF_DESCENT_COMPLETE"), // finish the last chapter, The System Core (fd-18)
		TEXT("WF_FIRST_CLEAR"),      // first clear of any story mission
		TEXT("WF_NEW_WORLD"),        // unlock a world beyond the start
		TEXT("WF_LEVEL_10"),
		TEXT("WF_LEVEL_25"),
		TEXT("WF_LEVEL_50"),
		TEXT("WF_FIRST_UNIQUE"),     // defeat any Unique Scenario boss
		TEXT("WF_SKY_SOVEREIGN"),    // defeat Vyrak, the Sky Sovereign (title "Sky Sovereign's Equal")
	};
	return Ids;
}

void UWFSteamSubsystem::Initialize(FSubsystemCollectionBase& Collection)
{
	Super::Initialize(Collection);
	// the game's own events: these subsystems must be up first
	if (UWFProgressionSubsystem* Progression = Cast<UWFProgressionSubsystem>(Collection.InitializeDependency(UWFProgressionSubsystem::StaticClass())))
	{
		Progression->OnLevelUp.AddDynamic(this, &UWFSteamSubsystem::HandleLevelUp);
		Progression->OnScenarioClaimed.AddDynamic(this, &UWFSteamSubsystem::HandleScenarioClaimed);
		Progression->OnMissionPaid.AddDynamic(this, &UWFSteamSubsystem::HandleMissionPaid);
	}
	if (UWFQuestSubsystem* Quests = Cast<UWFQuestSubsystem>(Collection.InitializeDependency(UWFQuestSubsystem::StaticClass())))
	{
		Quests->OnQuestCompleted.AddDynamic(this, &UWFSteamSubsystem::HandleQuestCompleted);
		Quests->OnActiveQuestChanged.AddDynamic(this, &UWFSteamSubsystem::HandleActiveQuest);
		Quests->OnWorldUnlocked.AddDynamic(this, &UWFSteamSubsystem::HandleWorldUnlocked);
	}
	if (IsSteamRunning())
	{
		UE_LOG(LogWFSteam, Log, TEXT("Steam is up: signed in as %s"), *GetPersonaName());
		QueryAchievements();
		SetRichPresence(TEXT("In the Fracture"));
	}
	else
	{
		UE_LOG(LogWFSteam, Log, TEXT("Steam is not running: achievements and presence are off for this session"));
	}
}

void UWFSteamSubsystem::Deinitialize()
{
	Pending.Empty();
	Super::Deinitialize();
}

IOnlineSubsystem* UWFSteamSubsystem::Steam() const
{
	// only the Steam subsystem, never the NULL fallback: off Steam there is nothing to talk to
	return IOnlineSubsystem::Get(STEAM_SUBSYSTEM);
}

FUniqueNetIdPtr UWFSteamSubsystem::User() const
{
	IOnlineSubsystem* OSS = Steam();
	IOnlineIdentityPtr Identity = OSS ? OSS->GetIdentityInterface() : nullptr;
	return Identity.IsValid() ? Identity->GetUniquePlayerId(0) : nullptr;
}

bool UWFSteamSubsystem::IsSteamRunning() const
{
	const FUniqueNetIdPtr Id = User();
	return Id.IsValid() && Id->IsValid();
}

FString UWFSteamSubsystem::GetPersonaName() const
{
	IOnlineSubsystem* OSS = Steam();
	IOnlineIdentityPtr Identity = OSS ? OSS->GetIdentityInterface() : nullptr;
	return Identity.IsValid() ? Identity->GetPlayerNickname(0) : FString();
}

void UWFSteamSubsystem::QueryAchievements()
{
	IOnlineSubsystem* OSS = Steam();
	IOnlineAchievementsPtr Achievements = OSS ? OSS->GetAchievementsInterface() : nullptr;
	const FUniqueNetIdPtr Id = User();
	if (!Achievements.IsValid() || !Id.IsValid() || bQuerying) return;
	bQuerying = true;
	TWeakObjectPtr<UWFSteamSubsystem> Self(this);
	Achievements->QueryAchievements(*Id, FOnQueryAchievementsCompleteDelegate::CreateLambda([Self](const FUniqueNetId& PlayerId, const bool bOk)
	{
		if (!Self.IsValid()) return;
		Self->bQuerying = false;
		IOnlineSubsystem* SteamOss = Self->Steam();
		IOnlineAchievementsPtr Ach = SteamOss ? SteamOss->GetAchievementsInterface() : nullptr;
		if (!bOk || !Ach.IsValid())
		{
			UE_LOG(LogWFSteam, Warning, TEXT("Steam did not send the achievements (are they set up in Steamworks for this App ID?)"));
			return;
		}
		Self->bQueried = true;
		TArray<FOnlineAchievement> Have;
		Ach->GetCachedAchievements(PlayerId, Have);
		for (const FOnlineAchievement& A : Have)
			if (A.Progress >= 100.0) Self->Unlocked.Add(A.Id);
		// anything earned while we waited
		const TArray<FString> Waiting = Self->Pending.Array();
		Self->Pending.Empty();
		for (const FString& Earned : Waiting) Self->Write(Earned);
	}));
}

void UWFSteamSubsystem::UnlockAchievement(const FString& Id)
{
	if (Id.IsEmpty() || Unlocked.Contains(Id) || !IsSteamRunning()) return;
	if (!bQueried)
	{
		Pending.Add(Id);
		QueryAchievements();
		return;
	}
	Write(Id);
}

void UWFSteamSubsystem::Write(const FString& Id)
{
	if (Unlocked.Contains(Id)) return;
	IOnlineSubsystem* OSS = Steam();
	IOnlineAchievementsPtr Achievements = OSS ? OSS->GetAchievementsInterface() : nullptr;
	const FUniqueNetIdPtr Me = User();
	if (!Achievements.IsValid() || !Me.IsValid()) return;
	FOnlineAchievementsWritePtr WriteObject = MakeShared<FOnlineAchievementsWrite, ESPMode::ThreadSafe>();
	WriteObject->SetFloatStat(FName(*Id), 100.0f);
	FOnlineAchievementsWriteRef WriteRef = WriteObject.ToSharedRef();
	Unlocked.Add(Id);
	Achievements->WriteAchievements(*Me, WriteRef, FOnAchievementsWrittenDelegate::CreateLambda([Id](const FUniqueNetId&, bool bOk)
	{
		UE_LOG(LogWFSteam, Log, TEXT("Achievement %s %s"), *Id, bOk ? TEXT("unlocked") : TEXT("failed to write"));
	}));
}

void UWFSteamSubsystem::SetRichPresence(const FString& Status)
{
	IOnlineSubsystem* OSS = Steam();
	IOnlinePresencePtr Presence = OSS ? OSS->GetPresenceInterface() : nullptr;
	const FUniqueNetIdPtr Id = User();
	if (!Presence.IsValid() || !Id.IsValid()) return;
	FOnlineUserPresenceStatus State;
	State.State = EOnlinePresenceState::Online;
	State.StatusStr = Status;
	Presence->SetPresence(*Id, State);
}

// ---- the game's events -> achievements and presence ----

void UWFSteamSubsystem::HandleLevelUp(int32 NewLevel)
{
	if (NewLevel >= 10) UnlockAchievement(TEXT("WF_LEVEL_10"));
	if (NewLevel >= 25) UnlockAchievement(TEXT("WF_LEVEL_25"));
	if (NewLevel >= 50) UnlockAchievement(TEXT("WF_LEVEL_50"));
}

void UWFSteamSubsystem::HandleQuestCompleted(const FString& QuestId)
{
	if (QuestId == FirstQuest) UnlockAchievement(TEXT("WF_FIRST_STEPS"));
	if (QuestId == LastQuest) UnlockAchievement(TEXT("WF_DESCENT_COMPLETE"));
}

void UWFSteamSubsystem::HandleActiveQuest(const FString& QuestId)
{
	if (QuestId.IsEmpty()) return;
	FString Title = QuestId;
	if (UGameInstance* Game = GetGameInstance())
		if (UWFQuestSubsystem* Quests = Game->GetSubsystem<UWFQuestSubsystem>())
		{
			const FString Name = Quests->GetActiveQuestTitle();
			if (!Name.IsEmpty()) Title = Name;
		}
	SetRichPresence(FString::Printf(TEXT("Fracture Descent - %s"), *Title));
}

void UWFSteamSubsystem::HandleScenarioClaimed(const FString& ScenarioId, bool bPaid)
{
	UnlockAchievement(TEXT("WF_FIRST_UNIQUE"));
	if (ScenarioId == TEXT("vyrak")) UnlockAchievement(TEXT("WF_SKY_SOVEREIGN"));
}

void UWFSteamSubsystem::HandleMissionPaid(const FString& MissionId, double Factor, bool bFirstClear)
{
	if (bFirstClear) UnlockAchievement(TEXT("WF_FIRST_CLEAR"));
}

void UWFSteamSubsystem::HandleWorldUnlocked(const FString& World)
{
	UnlockAchievement(TEXT("WF_NEW_WORLD"));
}
