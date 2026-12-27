#include "LankaMode.h"
#include "Sound/SoundBase.h"
#include "Kismet/GameplayStatics.h"

#include "Animation/AnimSequence.h"
#include "DuelAnimation.h"
#include "Camera/CameraActor.h"
#include "Camera/CameraComponent.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Components/SkeletalMeshComponent.h"
#include "Components/StaticMeshComponent.h"
#include "DynamicRHI.h"
#include "DrawDebugHelpers.h"
#include "RHIStats.h"
#include "ShaderPipelineCache.h"
#include "PipelineStateCache.h"
#include "Misc/CommandLine.h"
#include "Engine/Engine.h"
#include "GameFramework/GameUserSettings.h"
#include "Engine/DirectionalLight.h"
#include "Engine/SkeletalMesh.h"
#include "SubSystems/MCS_TargetingSubsystem.h"
#include "InputKeyEventArgs.h"
#include "HAL/PlatformMemory.h"
#include "HAL/FileManager.h"
#include "HAL/IConsoleManager.h"
#include "LevelSequence.h"
#include "LevelSequencePlayer.h"
#include "MovieScene.h"
#include "RHIGlobals.h"
#include "Sections/MovieSceneFadeSection.h"
#include "Tracks/MovieSceneFadeTrack.h"
#include "Misc/ConfigCacheIni.h"
#include "Misc/Paths.h"
#include "Misc/FileHelper.h"
#include "Engine/StaticMesh.h"
#include "UnrealClient.h"

using namespace Duel;

namespace
{
enum Action { Left, Right, Step, Crouch, Jab, Cross, Kick, Roundhouse, Special, Jump, Throw, Pause };
const FKey DefaultKeyboard[] = {EKeys::A, EKeys::D, EKeys::W, EKeys::S, EKeys::U, EKeys::I, EKeys::J, EKeys::K,
                                EKeys::L, EKeys::SpaceBar, EKeys::H, EKeys::Escape};
const FKey DefaultGamepad[] = {EKeys::Gamepad_DPad_Left, EKeys::Gamepad_DPad_Right, EKeys::Gamepad_DPad_Up,
                               EKeys::Gamepad_DPad_Down, EKeys::Gamepad_FaceButton_Left, EKeys::Gamepad_FaceButton_Top,
                               EKeys::Gamepad_FaceButton_Bottom, EKeys::Gamepad_FaceButton_Right,
                               EKeys::Gamepad_RightShoulder, EKeys::Gamepad_LeftShoulder,
                               EKeys::Gamepad_Special_Left, EKeys::Gamepad_Special_Right};
const TCHAR* SettingsSection = TEXT("Dharmayudha.Controls");
const TCHAR* GuardClip[] = {TEXT("Fighting_Idle"),TEXT("WarGuard"),TEXT("WindGuard"),TEXT("TitanGuard"),TEXT("PrinceGuard"),TEXT("ShadeGuard")};
const TCHAR* AdvanceClip[] = {TEXT("HunterStep"),TEXT("RoyalAdvance"),TEXT("WindStep"),TEXT("Standing_Walk_Forward"),TEXT("PrinceStep"),TEXT("Standing_Walk_Forward")};
const TCHAR* ExtraClips[] = {TEXT("Sunshot Earthbreaker"),TEXT("KingsCut ReturnCut Earthbreaker"),
    TEXT("GadaArc GadaReturn MountainFall WindLeap"),TEXT("IronGuard TitanClout IronFist TitanSlam"),
    TEXT("Sunshot PrinceCut"),TEXT("Sunshot ShadeCut SnareCast")};
constexpr double FixedStep = 1.0 / 60.0;

FString Pose(const Match& Battle, int32 Index, float& Progress, bool& Loop, bool Royal)
{
    const Fighter& Unit = Battle.Units[Index];
    Progress = -1;
    Loop = false;
    if (Battle.State == Phase::Menu || Battle.State == Phase::Select || Battle.State == Phase::Settings)
    {
        if (Unit.Style().Archer) { Progress = 0.91f; return TEXT("Standing_Draw_Arrow"); }
        Loop = true;
        return Royal ? GuardClip[Unit.Hero] : TEXT("Sword_Ready_Preview");
    }
    if (Battle.State == Phase::RoundEnd || Battle.State == Phase::Finish)
    {
        return Index == Battle.Winner ? TEXT("Golf_Putt_Victory") : TEXT("Defeat");
    }
    if (Royal && Unit.Dodge > 0 && !Unit.Stun)
    {
        Progress = 1.f - Unit.Dodge / 15.f;
        return Unit.Facing * Unit.DodgeY > 0 ? TEXT("Protector_Dodge_R") : TEXT("Protector_Dodge_L");
    }
    if (Unit.Stun)
    {
        if (Royal && !Unit.Down)
        {
            Progress = FMath::Clamp((Unit.StunDuration - Unit.Stun) / float(FMath::Max(1,Unit.StunDuration)), 0.02f, 0.92f);
            return Unit.Hero == Ravana ? TEXT("GreatSword_Hit_F") : TEXT("Protector_Hit_F");
        }
        Progress = Unit.Down ? 0.68f - Unit.Stun * 0.01f : 0.32f;
        return Unit.Down ? TEXT("Livershot_Knockdown") : TEXT("Standing_Block_Start");
    }
    if (Unit.Guard || Unit.Block)
    {
        if (Royal && !Unit.Low)
        {
            if (Unit.Block) { Progress = (9 - Unit.Block) / 10.f; return TEXT("Protector_Defense1_Hit"); }
            Loop = true;
            return Unit.Hero == Kumbhakarna ? TEXT("IronGuard") : TEXT("Protector_Defense1_Loop");
        }
        Progress = 0.55f;
        return Unit.Low ? TEXT("Crouch_Idle") : TEXT("Standing_Block_Start");
    }
    if (Unit.Current != Move::None)
    {
        const Attack& AttackData = Unit.Timing();
        // Normalized impact landmarks from the sampled wrist/toe tracks.
        float Strike = AttackData.Reach == 0 ? .94f : .42f;
        const TCHAR* Override = nullptr;
        switch (Unit.Current)
        {
        case Move::Jab: Strike = .275f; break;
        case Move::Cross: Strike = .575f; break;
        case Move::Hook: Strike = .525f; break;
        case Move::Kick: Strike = .425f; break;
        case Move::Round: Strike = .45f; break;
        case Move::Sweep: Strike = .475f; break;
        case Move::Chandrahasa:
            if (Royal) { Override = Unit.Followup ? TEXT("GreatSword_Attack02") : TEXT("GreatSword_Attack01"); Strike = Unit.Followup ? .17f : .265f; }
            break;
        case Move::Quake:
            if (Royal) { Override = TEXT("GreatSword_Attack03"); Strike = .36f; }
            break;
        case Move::Nightfall:
            if (Royal) { Override = TEXT("Zweihander_Cleave"); Strike = .55f; }
            break;
        default: break;
        }
        if (Royal)
        {
            const int Hero = Unit.Hero;
            if (Unit.Current == Move::Agneyastra || Unit.Current == Move::Varunastra)
            { Override = TEXT("Sunshot"); Strike = .55f; }
            if (Hero==Ravana && Unit.Current==Move::Nightfall)
            {
                const float T=Unit.Frame/float(AttackData.Startup);
                if (T<.34f) { Progress=T*2.25f; return TEXT("KingsCut"); }
                if (T<.66f) { Progress=(T-.34f)*2.4f; return TEXT("ReturnCut"); }
                Progress=T<1.f ? .19f*(T-.66f)/.34f :
                    .19f+.81f*(Unit.Frame-AttackData.Startup)/float(AttackData.Active+AttackData.Recovery);
                return TEXT("Earthbreaker");
            }
            if (Hero == Rama && Unit.Current == Move::Launch) { Override = TEXT("Earthbreaker"); Strike = .19f; }
            if (Hero == Ravana && Unit.Current == Move::Chandrahasa)
            { Override = Unit.Followup ? TEXT("ReturnCut") : TEXT("KingsCut"); Strike = .19f; }
            if (Hero == Ravana && Unit.Current == Move::Quake) { Override = TEXT("Earthbreaker"); Strike = .2f; }
            if (Hero == Hanuman)
            {
                if (Unit.Current == Move::Chandrahasa) { Override = Unit.Followup ? TEXT("GadaReturn") : TEXT("GadaArc"); Strike = .45f; }
                if (Unit.Current == Move::Quake || Unit.Current == Move::Nightfall) { Override = TEXT("MountainFall"); Strike = .24f; }
            }
            if (Hero == Kumbhakarna)
            {
                if (Unit.Current == Move::Chandrahasa || Unit.Current == Move::Cross)
                { Override = Unit.Followup || Unit.Current == Move::Cross ? TEXT("IronFist") : TEXT("TitanClout"); Strike = .36f; }
                if (Unit.Current == Move::Quake || Unit.Current == Move::Nightfall) { Override = TEXT("TitanSlam"); Strike = .25f; }
            }
            if (Hero == Lakshmana && Unit.Current == Move::Hook) { Override = TEXT("PrinceCut"); Strike = .25f; }
            if (Hero == Meghnad && Unit.Current == Move::Hook) { Override = TEXT("ShadeCut"); Strike = .25f; }
            if (Hero == Meghnad && Unit.Current == Move::Brahmastra) { Override = TEXT("SnareCast"); Strike = .32f; }
        }
        Progress = Unit.Frame <= AttackData.Startup ? Strike * Unit.Frame / AttackData.Startup :
            Strike + (1 - Strike) * (Unit.Frame - AttackData.Startup) / (AttackData.Active + AttackData.Recovery);
        if (Override) { return Override; }
        return UTF8_TO_TCHAR(AttackData.Clip);
    }
    if (Unit.Position.Z > 0)
    {
        Progress = FMath::Clamp(.5f - Unit.Vertical * .028f,.14f,.86f);
        return Unit.Hero == Hanuman ? TEXT("WindLeap") : TEXT("Jumping");
    }
    Loop = true;
    if (Unit.Low) { return TEXT("Crouch_Idle"); }
    if (Unit.Walk) { return Unit.Walk == Unit.Facing && Royal ? AdvanceClip[Unit.Hero] : Unit.Walk == Unit.Facing ? TEXT("Standing_Walk_Forward") : TEXT("Standing_Walk_Back"); }
    if (Royal) { return GuardClip[Unit.Hero]; }
    return TEXT("Fighting_Idle");
}
}

ALankaMode::ALankaMode()
{
    PrimaryActorTick.bCanEverTick = true;
    DefaultPawnClass = nullptr;
    PlayerControllerClass = ALankaController::StaticClass();
    HUDClass = ALankaHUD::StaticClass();
}

void ALankaMode::BeginPlay()
{
    Super::BeginPlay();
    for (int32 Index = 0; Index < 12; ++Index)
    {
        for (int32 Pad = 0; Pad < 2; ++Pad)
        {
            FString Value;
            const FString Setting = FString::Printf(TEXT("%s%d"), Pad ? TEXT("Pad") : TEXT("Key"), Index);
            GConfig->GetString(SettingsSection, *Setting, Value, GGameUserSettingsIni);
            const FKey Stored{FName(*Value)};
            (Pad ? Gamepad : Keyboard)[Index] = Stored.IsValid() ? Stored : (Pad ? DefaultGamepad : DefaultKeyboard)[Index];
        }
    }
    GConfig->GetInt(SettingsSection, TEXT("Quality"), Quality, GGameUserSettingsIni);
    GConfig->GetInt(SettingsSection, TEXT("Difficulty"), Battle.Difficulty, GGameUserSettingsIni);
    Battle.Difficulty = FMath::Clamp(Battle.Difficulty, 0, 2);
    FParse::Value(FCommandLine::Get(), TEXT("-DharmaQuality="), Quality);
    SetQuality(Quality, false);
    Camera = GetWorld()->SpawnActor<ACameraActor>();
    Camera->GetCameraComponent()->SetFieldOfView(52);
    CreateStage();
    const TCHAR* Cues[]={TEXT("Blow"),TEXT("Blade"),TEXT("Break"),TEXT("Draw"),TEXT("Gale"),TEXT("Step"),TEXT("SolarSnap"),TEXT("Crescent"),TEXT("GadaWind"),TEXT("ShulaQuake"),TEXT("Thunder"),TEXT("Serpent")};
    for (int32 I=0; I<UE_ARRAY_COUNT(Cues); ++I)
    {
        const FString Path=FString::Printf(TEXT("/Game/Lanka/Foley/MS_%s.MS_%s"),Cues[I],Cues[I]);
        Foley[I]=LoadObject<USoundBase>(nullptr,*Path);
    }
    Tour = FParse::Param(FCommandLine::Get(), TEXT("DharmaTour"));
    FParse::Value(FCommandLine::Get(), TEXT("-DharmaHero="), Showcase);
    if (Showcase >= 0 && Showcase < HeroCount) { LoadPair(Showcase, Showcase == Ravana ? Rama : Ravana); }
    else { Showcase = -1; CreateFighters(); }
    CreateUltimateSequence();
    if (APlayerController* Player = GetWorld()->GetFirstPlayerController()) { Player->SetViewTarget(Camera); }

    AbilityTest=FParse::Param(FCommandLine::Get(), TEXT("DharmaAbilities"));
    Benchmark = AbilityTest || Tour || FParse::Param(FCommandLine::Get(), TEXT("DharmaBenchmark"));
    if (Benchmark) { Battle.Difficulty = 1; }
    Capture = FParse::Param(FCommandLine::Get(), TEXT("DharmaCapture"));
    CaptureAll = FParse::Param(FCommandLine::Get(), TEXT("DharmaCaptureAll"));
    if (CaptureAll) { Battle.Menu(); CaptureStep = 0; CaptureHold = 60; }
    if (Benchmark)
    {
        Battle.Demo = !AbilityTest;
        Battle.Training=AbilityTest;
        Battle.Start(Seed);
        if (AbilityTest) { Battle.State=Phase::Fight; }
        if (UGameUserSettings* Settings = GEngine->GetGameUserSettings())
        {
            Settings->SetVSyncEnabled(false);
            Settings->SetFrameRateLimit(FParse::Param(FCommandLine::Get(), TEXT("DharmaCap60")) ? 60.f : 0.f);
            Settings->ApplyNonResolutionSettings();
        }
        UE_LOG(LogTemp, Display, TEXT("DHARMA GPU: %s"), *GRHIAdapterName);
    }
    else { Navigate(Phase::Menu); }
    Present(0);
}

void ALankaMode::LoadPair(int32 First, int32 Second)
{
    Battle.Units[0].Hero = First;
    Battle.Units[1].Hero = Second;
    CreateFighters();
}

void ALankaMode::SelectHero(int32 Slot, int32 Hero)
{
    if (Battle.Units[1-Slot].Hero == Hero) { Battle.Units[1-Slot].Hero = Battle.Units[Slot].Hero; }
    Battle.Units[Slot].Hero = Hero;
    CreateFighters();
}

void ALankaMode::CreateFighters()
{
    static const TCHAR* MetaHumanClasses[] = {
        TEXT("/Game/MetaHumans/Gameplay/Mateo/BP_Mateo.BP_Mateo_C"),
        TEXT("/Game/MetaHumans/Dominic/BP_Dominic.BP_Dominic_C")
    };
    const bool RequestPreview = FParse::Param(FCommandLine::Get(), TEXT("DharmaPreviewMetaHumans"));
    static const TCHAR* OtherClips[] = {TEXT("Crouch_Idle"), TEXT("Fighting_Idle"), TEXT("Standing_Walk_Forward"),
        TEXT("Standing_Walk_Back"), TEXT("Jumping"), TEXT("Standing_Block_Start"), TEXT("Defeat"),
        TEXT("Golf_Putt_Victory"), TEXT("Sword_Ready_Preview")};
    for (int32 Index = 0; Index < 2; ++Index)
    {
        const int32 Hero = Battle.Units[Index].Hero;
        if (Loaded[Index] == Hero && Rig[Index]) { continue; }
        if (Rig[Index])
        {
            if (Loaded[Index] == Ravana) { Sword = nullptr; BladeHistory.Reset(); }
            Rig[Index]->GetOwner()->Destroy();
            Rig[Index] = nullptr;
        }
        Loaded[Index] = Hero;
        const bool PreviewMetaHumans = RequestPreview && Hero <= Ravana;
        const FString Name = UTF8_TO_TCHAR(Roster[Hero].Name);
        // Select by hero identity, never by player side. The two original
        // warriors keep their own fitted rigs in every standard game mode.
        const bool Original = Hero==Rama || Hero==Ravana;
        if (!Original || (!RequestPreview && FParse::Param(FCommandLine::Get(),TEXT("DharmaNativePreview"))))
        {
            static const TCHAR* NativeNames[] = {TEXT("Greystone"), TEXT("Kwang"), TEXT("SunWukong"),
                TEXT("Steel"), TEXT("FengMao"), TEXT("Gideon")};
            const FString Base = FString::Printf(TEXT("/Game/NativeRoster/%s/"), NativeNames[Hero]);
            auto* Asset = LoadObject<USkeletalMesh>(nullptr, *(Base + TEXT("Body.Body")));
            auto& Library = Index == 0 ? RamaClips : RavanaClips;
            Library.Reset();
            static const TCHAR* Labels[] = {TEXT("Ready"), TEXT("Advance"), TEXT("Retreat"), TEXT("Leap"),
                TEXT("Hurt"), TEXT("Fall"), TEXT("Quick"), TEXT("Heavy"), TEXT("Hook"), TEXT("Sweep"), TEXT("Special"), TEXT("Ultimate")};
            for (const TCHAR* Label : Labels)
            {
                auto* Sequence = LoadObject<UAnimSequence>(nullptr, *(Base + Label + TEXT(".") + Label));
                if (Asset && Sequence && Sequence->GetSkeleton() == Asset->GetSkeleton())
                {
                    Library.Add(FName(Label), Sequence);
                }
            }
            if (Asset && Library.Num() == UE_ARRAY_COUNT(Labels))
            {
                auto Transfer = [&](const TCHAR* Pack, const TCHAR* Label, const TCHAR* Key)
                {
                    const FString Path=Base+Pack+TEXT("/")+Label+TEXT(".")+Label;
                    auto* Clip=LoadObject<UAnimSequence>(nullptr,*Path);
                    if (Clip && Clip->GetSkeleton()==Asset->GetSkeleton()) { Library.Add(FName(Key),Clip); }
                };
                if (Roster[Hero].Archer)
                {
                    Transfer(TEXT("Sparrow"),TEXT("RMB_Drawback"),TEXT("Draw"));
                    Transfer(TEXT("Sparrow"),TEXT("RMB_Loop"),TEXT("Aim"));
                    Transfer(TEXT("Sparrow"),TEXT("RMB_Fire"),TEXT("Loose"));
                    Transfer(TEXT("Sparrow"),Hero==Rama ? TEXT("Primary_Fire_Slow") :
                        Hero==Lakshmana ? TEXT("Primary_Fire_Fast") : TEXT("Primary_Fire_Med"),TEXT("Volley"));
                }
                if (Hero==Kumbhakarna)
                {
                    Transfer(TEXT("FengMao"),TEXT("Primary_A"),TEXT("Thrust"));
                    Transfer(TEXT("Crunch"),TEXT("Ability_GutPunch"),TEXT("Heavy"));
                    Transfer(TEXT("Rampage"),TEXT("Attack_Biped_Melee_A"),TEXT("Hook"));
                }
                if (Hero==Ravana) { Transfer(TEXT("Greystone"),TEXT("Attack_C_Med"),TEXT("Finisher")); }
                auto* NativeActor = GetWorld()->SpawnActor<AActor>();
                auto* NativeBody = NewObject<USkeletalMeshComponent>(NativeActor,TEXT("NativeFighter"));
                NativeActor->SetRootComponent(NativeBody);
                NativeBody->SetSkeletalMeshAsset(Asset);
                NativeBody->RegisterComponent();
                NativeActor->SetActorEnableCollision(false);
                NativeBody->SetAnimInstanceClass(UDuelAnimation::StaticClass());
                NativeBody->VisibilityBasedAnimTickOption = EVisibilityBasedAnimTickOption::AlwaysTickPoseAndRefreshBones;
                NativeBody->AddTickPrerequisiteActor(this);
                Rig[Index] = NativeBody;
                EquipNative(Index,NativeBody);
                if (auto* Targeting = GetWorld()->GetSubsystem<UMCS_TargetingSubsystem>())
                {
                    Targeting->RegisterTarget(NativeActor);
                }
                continue;
            }
        }
        const FString Prefix = PreviewMetaHumans ? Name : Name + TEXT("Royal");
        const FString Path = PreviewMetaHumans ?
            FString::Printf(TEXT("/Game/Fighters/%s/%s/SkeletalMeshes/"), *Name, *Name) :
            FString::Printf(TEXT("/Game/Champions/%s/SkeletalMeshes/"), *Prefix);
        const FString RetargetedPath = FString::Printf(TEXT("/Game/MetaHumans/CombatRetarget/%s/Sequences/"), *Name);
        AActor* Actor = nullptr;
        USkeletalMeshComponent* Body = nullptr;
        if (PreviewMetaHumans)
        {
            if (UClass* CharacterClass = LoadClass<AActor>(nullptr, MetaHumanClasses[Hero]))
            {
                Actor = GetWorld()->SpawnActor<AActor>(CharacterClass);
                if (Actor)
                {
                    const FString BodyName = FString::Printf(TEXT("SKM_MH_%s_BodyMesh"), *Name);
                    TInlineComponentArray<USkeletalMeshComponent*> Meshes(Actor);
                    for (USkeletalMeshComponent* Mesh : Meshes)
                    {
                        const USkeletalMesh* Asset = Mesh->GetSkeletalMeshAsset();
                        if (Asset && Asset->GetName() == BodyName)
                        {
                            Body = Mesh;
                            break;
                        }
                    }
                }
            }
        }
        auto& Clips = Index == 0 ? RamaClips : RavanaClips;
        Clips.Reset();
        decltype(RamaClips) Retargeted;
        bool Complete = Body != nullptr;
        const auto Load = [&](const TCHAR* Clip)
        {
            if (Clips.Contains(FName(Clip))) { return; }
            const FString Asset = Prefix + Clip;
            if (UAnimSequence* Sequence = LoadObject<UAnimSequence>(nullptr, *(Path + Asset + TEXT(".") + Asset)))
            {
                Clips.Add(FName(Clip), Sequence);
                if (Body)
                {
                    UAnimSequence* Target = LoadObject<UAnimSequence>(nullptr, *(RetargetedPath + Asset + TEXT(".") + Asset));
                    if (Target && Target->GetSkeleton() == Body->GetSkeletalMeshAsset()->GetSkeleton())
                    {
                        Retargeted.Add(FName(Clip), Target);
                    }
                    else
                    {
                        Complete = false;
                        UE_LOG(LogTemp, Warning, TEXT("DHARMA META missing compatible clip: %s"), *Asset);
                    }
                }
            }
        };
        for (const TCHAR* Clip : OtherClips)
        {
            if (Hero == Ravana || Hero == Kumbhakarna || FCString::Strcmp(Clip, TEXT("Sword_Ready_Preview")) != 0) { Load(Clip); }
        }
        for (int32 Slot = 1; Slot <= static_cast<int32>(Move::Nightfall); ++Slot)
        {
            if (((Hero != Ravana && Hero != Kumbhakarna) && Slot >= static_cast<int32>(Move::Chandrahasa)) ||
                ((Hero == Ravana || Hero == Kumbhakarna) && Slot >= static_cast<int32>(Move::Agneyastra) && Slot <= static_cast<int32>(Move::Brahmastra))) { continue; }
            Load(UTF8_TO_TCHAR(Data(static_cast<Duel::Move>(Slot)).Clip));
        }
        if (!PreviewMetaHumans)
        {
            for (const auto* Label : {TEXT("Protector_Hit_F"), TEXT("Protector_Dodge_R"), TEXT("Protector_Dodge_L"),
                 TEXT("Protector_Defense1_Loop"), TEXT("Protector_Defense1_Hit")}) { Load(Label); }
            Load(GuardClip[Hero]);
            Load(AdvanceClip[Hero]);
            TArray<FString> Extra;
            FString(ExtraClips[Hero]).ParseIntoArrayWS(Extra);
            for (const FString& Label : Extra) { Load(*Label); }
            if (Hero == Ravana)
            {
                for (const auto* Label : {TEXT("GreatSword_Idle"), TEXT("GreatSword_Attack01"), TEXT("GreatSword_Attack02"),
                    TEXT("GreatSword_Attack03"), TEXT("GreatSword_Hit_F"), TEXT("Zweihander_Cleave")}) { Load(Label); }
            }
        }
        if (Complete && Retargeted.Contains(TEXT("Fighting_Idle")))
        {
            Clips = MoveTemp(Retargeted);
        }
        else
        {
            if (Actor) { Actor->Destroy(); }
            Actor = GetWorld()->SpawnActor<AActor>();
            Body = NewObject<USkeletalMeshComponent>(Actor, TEXT("Fighter"));
            Actor->SetRootComponent(Body);
            Body->SetSkeletalMeshAsset(LoadObject<USkeletalMesh>(nullptr, *(Path + Name + TEXT(".") + Name)));
            Body->RegisterComponent();
            Complete = false;
        }
        Actor->SetActorEnableCollision(false);
        Body->SetAnimInstanceClass(UDuelAnimation::StaticClass());
        Body->VisibilityBasedAnimTickOption = EVisibilityBasedAnimTickOption::AlwaysTickPoseAndRefreshBones;
        Body->AddTickPrerequisiteActor(this);
        Rig[Index] = Body;
        Body->SetWorldScale3D(FVector(Roster[Hero].Scale));
        if (auto* Targeting = GetWorld()->GetSubsystem<UMCS_TargetingSubsystem>())
        {
            Targeting->RegisterTarget(Actor);
        }

        // The dressed rig already includes the crown fan and Kodanda. Never
        // attach the static fan a second time or fall back to the actor origin.
        if (Hero == Ravana && !Complete)
        {
            const FName Grip(TEXT("mixamorig_RightHand"));
            UStaticMesh* Blade = LoadObject<UStaticMesh>(nullptr,
                TEXT("/Game/Lanka/Divine/Chandrahasa.Chandrahasa"));
            if (Blade && Body->DoesSocketExist(Grip))
            {
                auto* Weapon = NewObject<UStaticMeshComponent>(Actor, TEXT("RavanaWeapon"));
                Actor->AddInstanceComponent(Weapon);
                Weapon->SetupAttachment(Body, Grip);
                Weapon->SetStaticMesh(Blade);
                Weapon->SetMaterial(0,LoadObject<UMaterialInterface>(nullptr,TEXT("/Game/Lanka/Materials/ShulaSteel.ShulaSteel")));
                const double Length = Blade->GetBoundingBox().GetSize().GetMax();
                Weapon->SetAbsolute(false, false, true);
                Weapon->SetRelativeScale3D(FVector(122.0 / FMath::Max(1.0, Length)));
                // Blade extends from the little finger toward the index finger.
                Weapon->SetRelativeLocation(FVector(0, 1.2, 4.8));
                Weapon->SetRelativeRotation(FRotator(-80, 0, 0));
                Sword = Weapon;
                Weapon->SetCollisionEnabled(ECollisionEnabled::NoCollision);
                Weapon->RegisterComponent();
            }
        }
        if (Complete && Hero == Rama && !FParse::Param(FCommandLine::Get(), TEXT("DharmaRamaNoWardrobe")))
        {
            static const TCHAR* FittedPieces[] = {TEXT("SK_Rama_Dhoti_Fitted"), TEXT("SK_Rama_Belt_Fitted")};
            for (const TCHAR* PieceName : FittedPieces)
            {
                const FString ObjectPath = FString::Printf(
                    TEXT("/Game/MetaHumans/FittedWardrobe/Rama/%s.%s"), PieceName, PieceName);
                USkeletalMesh* PieceMesh = LoadObject<USkeletalMesh>(nullptr, *ObjectPath);
                if (!PieceMesh || PieceMesh->GetSkeleton() != Body->GetSkeletalMeshAsset()->GetSkeleton())
                {
                    UE_LOG(LogTemp, Warning, TEXT("DHARMA WARDROBE skipped %s: incompatible mesh"), PieceName);
                    continue;
                }
                auto* Garment = NewObject<USkeletalMeshComponent>(Actor, FName(PieceName));
                Actor->AddInstanceComponent(Garment);
                Garment->SetupAttachment(Body);
                Garment->SetSkeletalMeshAsset(PieceMesh);
                Garment->SetCollisionEnabled(ECollisionEnabled::NoCollision);
                Garment->RegisterComponent();
                Garment->SetLeaderPoseComponent(Body);
                UE_LOG(LogTemp, Display, TEXT("DHARMA WARDROBE attached %s"), PieceName);
            }
        }
        UE_LOG(LogTemp, Display, TEXT("DHARMA RIG %s mesh=%d bones=%d clips=%d metahuman=%d"), *Name,
               Body->GetSkeletalMeshAsset() != nullptr, Body->GetNumBones(), Clips.Num(), Complete);
    }
}

void ALankaMode::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);
    // Mesh proxies may be deferred during a cold D3D12 pipeline compile.
    // Render the initial pose, but keep Duel and capture clocks stopped.
    if (IsPreparingStage())
    {
        PreparationTime += DeltaSeconds;
        const bool PendingShaders = FShaderPipelineCache::NumPrecompilesRemaining() > 0 ||
                                    PipelineStateCache::NumActivePrecacheRequests() > 0;
        if (PreparationTime < 15.f && (PendingShaders || PreparationTime < 0.6f)) { ReadyFrames = 0; }
        else { ++ReadyFrames; }
        Present(0.f);
        return;
    }
    if (!CaptureAll || Benchmark) { Accumulator += Tour ? 5*FixedStep : FMath::Min(static_cast<double>(DeltaSeconds), 0.15); }
    while ((!CaptureAll || Benchmark) && Accumulator >= FixedStep)
    {
        Accumulator -= FixedStep;
        StepSimulation();
    }
    Present(DeltaSeconds);
#if ENABLE_DRAW_DEBUG && !UE_BUILD_SHIPPING
    static const bool TraceContact = FParse::Param(FCommandLine::Get(), TEXT("DharmaContact"));
    if (TraceContact && Battle.State == Phase::Fight)
    {
        auto WorldPoint = [](const Duel::Point& P) { return FVector(P.X, P.Y, P.Z); };
        auto DrawVolume = [&](const Duel::Box& Volume, FColor Color)
        {
            DrawDebugBox(GetWorld(), WorldPoint(Volume.Center), WorldPoint(Volume.Half), Color);
        };
        static const FName Sockets[] = {
            TEXT("mixamorig_LeftHand"), TEXT("mixamorig_RightHand"),
            TEXT("mixamorig_LeftFoot"), TEXT("mixamorig_RightFoot"),
            TEXT("mixamorig_LeftToeBase"), TEXT("mixamorig_RightToeBase"), TEXT("Kodanda_Bow_Socket")};
        for (int32 Index = 0; Index < 2; ++Index)
        {
            const Fighter& Unit = Battle.Units[Index];
            DrawVolume(HurtBox(Unit), Unit.Invulnerable() ? FColor::Blue : FColor::Green);
            if (Unit.Current != Move::None && Unit.Timing().Reach > 0)
            {
                DrawVolume(StrikeBox(Unit), Unit.Active() ? FColor::Red :
                    Unit.Spent ? FColor::Orange : FColor::Silver);
            }
            if (!Rig[Index]) { continue; }
            for (FName Socket : Sockets)
            {
                if (Rig[Index]->DoesSocketExist(Socket))
                {
                    DrawDebugPoint(GetWorld(), Rig[Index]->GetSocketLocation(Socket), 6.f, FColor::Cyan, false, .12f);
                }
            }
        }
        if (Sword && Sword->GetStaticMesh())
        {
            const double End = Sword->GetStaticMesh()->GetBoundingBox().Max.X;
            const FTransform Transform = Sword->GetComponentTransform();
            DrawDebugLine(GetWorld(), Transform.GetLocation(), Transform.TransformPosition(FVector(End,0,0)),
                FColor::Yellow, false, .12f, 0, 1.5f);
        }
        for (const Shot& Arrow : Battle.Shots)
        {
            DrawDebugPoint(GetWorld(), WorldPoint(Arrow.Tip), 9.f, FColor::Yellow, false, .12f);
        }
    }
#endif
    if (APlayerController* Player = GetWorld()->GetFirstPlayerController())
    {
        Player->bShowMouseCursor = Battle.State != Phase::Fight && Battle.State != Phase::Intro && Battle.State != Phase::RoundEnd;
    }
    if (Battle.State != Phase::Pause)
    {
        UpdateEffects(DeltaSeconds);
        FlashSeconds = FMath::Max(0.f, FlashSeconds - DeltaSeconds);
    }
    if (CaptureAll) { RunCaptureSequence(); if (Benchmark) { RecordFrame(DeltaSeconds); } return; }
    if (Benchmark) { RecordFrame(DeltaSeconds); }
}

void ALankaMode::Sound(int32 Cue, FVector At, float Gain, float Pitch)
{
    if (Foley[Cue] && !CaptureAll) { UGameplayStatics::PlaySoundAtLocation(this,Foley[Cue],At,Gain,Pitch); }
}

void ALankaMode::StepSimulation()
{
    const Phase Previous = Battle.State;
    Input Controls;
    if (Battle.State == Phase::Fight && !Battle.Demo)
    {
        // The fight camera looks along +Y, so screen right is world -X.
        Controls.Walk = int32(ActionHeld(Left)) - int32(ActionHeld(Right));
        Controls.Crouch = ActionHeld(Crouch);
        Controls.Command = Pending;
        Controls.Dodge = PendingDodge;
        Pending = Move::None;
        PendingDodge = false;
    }
    if (Battle.Versus && Battle.State == Phase::Fight)
    {
        if (const auto* Pad = GetWorld()->GetFirstPlayerController())
        {
            PendingSecond.Walk = int32(Pad->IsInputKeyDown(Gamepad[Left])) - int32(Pad->IsInputKeyDown(Gamepad[Right]));
            PendingSecond.Crouch = Pad->IsInputKeyDown(Gamepad[Crouch]);
        }
    }
    if (AbilityTest)
    {
        Controls={};
        if (Battle.Ticks==38 && !Battle.Freeze)
        {
            Battle.Units[0].Meter=100;
            Controls.Command=Move::Special;
        }
    }
    const int Before = Battle.Ticks;
    Battle.Tick(Controls, PendingSecond);
    if (AbilityTest && Battle.Ticks>=167)
    {
        BenchmarkReport += FString::Printf(TEXT("%s cast=%d hits=%d shots=%d hp=%d\n"),
            UTF8_TO_TCHAR(Battle.Units[0].Style().Name),AbilityRun+1,Battle.Hits,Battle.ShotsFired,Battle.Units[1].HP);
        if (++AbilityRun>=7) { FinishBenchmark(); return; }
        Battle.Start(++Seed);
        Battle.State=Phase::Fight;
        return;
    }
    if (Before != Battle.Ticks && Battle.State == Phase::Fight)
    {
        for (const auto& Unit : Battle.Units)
        {
            const FVector At(Unit.Position.X, Unit.Position.Y, Unit.Position.Z);
            const float Pitch = 1.f / float(Unit.Style().Scale);
            if (Unit.Walk && Unit.Current == Move::None && !Unit.Stun && !Unit.Dodge && !Unit.Position.Z &&
                (Battle.Ticks % (Unit.Hero == Kumbhakarna ? 21 : 16)) == 0) { Sound(5,At,.25f,Pitch); }
            if (IsUltimate(Unit.Current) && Unit.Frame == Unit.Timing().Startup)
            { Sound(6+Unit.Hero,At,.88f,1.f); }
            if (Unit.Current != Move::None && Unit.Frame == 1 && Unit.Timing().Reach == 0) { Sound(3,At,.55f,Pitch); }
            if (Unit.Current != Move::None && Unit.Frame == Unit.Timing().Startup - 3)
            {
                if (!IsUltimate(Unit.Current)) { Sound(4,At,.35f,Pitch); }
            }
        }
    }
    PendingSecond = {};
    for (const Contact& Event : Battle.Contacts)
    {
        Impact(Event);
        const bool Metal=Event.Outcome==Result::Parry || Event.Outcome==Result::Guard || Event.Which==Move::Chandrahasa;
        Sound(IsUltimate(Event.Which) ? 2 : Metal ? 1 : 0,
            FVector(Event.Position.X,Event.Position.Y,Event.Position.Z),.82f,
            .91f + .036f * (Battle.Hits % 5));
#if ENABLE_DRAW_DEBUG && !UE_BUILD_SHIPPING
        if (FParse::Param(FCommandLine::Get(), TEXT("DharmaContact")))
        {
            DrawDebugSphere(GetWorld(), FVector(Event.Position.X, Event.Position.Y, Event.Position.Z),
                5.f, 12, FColor::White, false, .25f);
            UE_LOG(LogTemp, Display, TEXT("CONTACT tick=%d owner=%d move=%d frame=%d result=%d"),
                Battle.Ticks, Event.Owner, int32(Event.Which), Battle.Units[Event.Owner].Frame, int32(Event.Outcome));
        }
#endif
    }
    if (Battle.State == Phase::Intro && Previous != Phase::Intro) { Feedback.Reset(); }
    if (!Benchmark || Previous == Battle.State) { return; }
    if (Capture && Previous == Phase::Fight && Battle.State == Phase::RoundEnd && Matches == 0) { Snap(TEXT("RoundEnd")); }
    if (Battle.State == Phase::Finish)
    {
        ++Matches;
        BenchmarkReport += FString::Printf(TEXT("%s vs %s seed=%d P1=%d P2=%d ticks=%d contacts=%d shots=%d\n"),
            UTF8_TO_TCHAR(Battle.Units[0].Style().Name), UTF8_TO_TCHAR(Battle.Units[1].Style().Name),
            Seed, Battle.Units[0].Wins, Battle.Units[1].Wins, Battle.Ticks, Battle.Hits, Battle.ShotsFired);
        UE_LOG(LogTemp, Display, TEXT("DHARMA MATCH %d seed=%d Rama=%d Ravana=%d ticks=%d contacts=%d shots=%d"),
               Matches, Seed, Battle.Units[0].Wins, Battle.Units[1].Wins, Battle.Ticks, Battle.Hits, Battle.ShotsFired);
        if (Tour) { FFileHelper::SaveStringToFile(BenchmarkReport,*FPaths::Combine(FPaths::ProjectSavedDir(),TEXT("TourProgress.txt"))); }
        if (Matches == (Tour ? 15 : 3)) { FinishBenchmark(); }
        else if (Tour)
        {
            int First = Battle.Units[0].Hero;
            int Second = Battle.Units[1].Hero + 1;
            if (Second == HeroCount) { ++First; Second = First + 1; }
            LoadPair(First, Second);
            Battle.Start(++Seed);
        }
        else { Battle.Start(++Seed); }
    }
}

void ALankaMode::Present(float DeltaSeconds)
{
    const bool Menu = Battle.State == Phase::Menu || Battle.State == Phase::Select || Battle.State == Phase::Settings;
    for (int32 Index = 0; Index < 2; ++Index)
    {
        const Fighter& Unit = Battle.Units[Index];
        const FVector Position = Battle.State == Phase::Select ? FVector(Index == 0 ? 135 : -135,0,0) : Menu ? FVector(Index == 0 ? -260 : -135, Index == 0 ? 40 : -20, 0) : FVector(Unit.Position.X, Unit.Position.Y, Unit.Position.Z);
        // Interchange maps the source +Z forward direction to the skeletal mesh's +Y.
        const bool Ready = Unit.Current == Move::None && !Unit.Walk && !Unit.Stun && !Unit.Dodge;
        const float DesiredYaw = Battle.State == Phase::Select ? (Index ? -145.f : 145.f) : -Unit.Facing * (Menu ? 145.f : (Ready && !UseCaptureCamera ? 106.f : 90.f));
        const float Yaw = DeltaSeconds > 0 && !UseCaptureCamera ?
            FMath::FixedTurn(Rig[Index]->GetOwner()->GetActorRotation().Yaw, DesiredYaw, 920.f * DeltaSeconds) : DesiredYaw;
        Rig[Index]->GetOwner()->SetActorLocationAndRotation(Position, FRotator(0, Yaw, 0));
        float Progress;
        bool Loop;
        auto& Clips = Index == 0 ? RamaClips : RavanaClips;
        FName ClipName(*Pose(Battle, Index, Progress, Loop, Clips.Contains(TEXT("Protector_Hit_F"))));
        if (Clips.Contains(TEXT("Ready")))
        {
            ClipName = TEXT("Ready");
            Loop = true;
            Progress = -1.f;
            if (Battle.State == Phase::RoundEnd || Battle.State == Phase::Finish)
            {
                if (Index != Battle.Winner) { ClipName = TEXT("Fall"); Loop = false; }
            }
            else if (!Menu)
            {
                Loop = false;
                if (Unit.Stun || Unit.Block)
                {
                    ClipName = Unit.Down ? TEXT("Fall") : TEXT("Hurt");
                    Progress = Unit.Stun ? FMath::Clamp(1.f - float(Unit.Stun)/FMath::Max(1,Unit.StunDuration),0.f,.96f) : .16f;
                }
                else if (Unit.Current != Move::None)
                {
                    const auto& Data = Unit.Timing();
                    const float Strike = IsUltimate(Unit.Current) ? .6f : .36f;
                    Progress = Unit.Frame <= Data.Startup ? Strike*Unit.Frame/FMath::Max(1,Data.Startup) :
                        Strike+(1-Strike)*(Unit.Frame-Data.Startup)/FMath::Max(1,Data.Active+Data.Recovery);
                    switch (Unit.Current)
                    {
                    case Move::Jab: ClipName = TEXT("Quick"); break;
                    case Move::Cross: case Move::Launch: ClipName = TEXT("Heavy"); break;
                    case Move::Hook: case Move::Kick: ClipName = TEXT("Hook"); break;
                    case Move::Round: case Move::Sweep: ClipName = TEXT("Sweep"); break;
                    default: ClipName = IsUltimate(Unit.Current) ? TEXT("Ultimate") : TEXT("Special"); break;
                    }
                    const float T=Unit.Frame/float(FMath::Max(1,Data.Startup));
                    if (Unit.Style().Archer && Data.Reach==0 && Clips.Contains(TEXT("Draw")))
                    {
                        if (Unit.Current!=Move::Brahmastra || Unit.Hero==Lakshmana)
                        {
                            ClipName=TEXT("Volley");
                            Progress=T<1.f ? .52f*T : .52f+.48f*(Unit.Frame-Data.Startup)/float(Data.Recovery+1);
                        }
                        else if (Unit.Hero==Meghnad && T<.32f)
                        {
                            ClipName=TEXT("Special"); Progress=T*2.5f;
                        }
                        else if (T<.83f)
                        {
                            const float Begin=Unit.Hero==Meghnad ? .32f : 0.f;
                            ClipName=TEXT("Draw"); Progress=(T-Begin)/(.83f-Begin);
                        }
                        else if (T<1.f) { ClipName=TEXT("Aim"); Progress=(T-.83f)/.17f; }
                        else { ClipName=TEXT("Loose"); Progress=(Unit.Frame-Data.Startup)/float(Data.Recovery+1); }
                    }
                    if (Unit.Current==Move::Nightfall)
                    {
                        if (Unit.Hero==Hanuman)
                        {
                            ClipName=T<.56f ? TEXT("Leap") : TEXT("Special");
                            Progress=T<.56f ? T/.56f : .1f+(T-.56f)*.73f;
                        }
                        if (Unit.Hero==Kumbhakarna)
                        {
                            ClipName=T<.65f ? TEXT("Thrust") : TEXT("Ultimate");
                            Progress=T<.65f ? T*1.42f : (T-.65f)*.89f;
                        }
                        if (Unit.Hero==Ravana)
                        {
                            ClipName=T<.34f ? TEXT("Quick") : T<.66f ? TEXT("Heavy") : TEXT("Finisher");
                            Progress=T<.34f ? T*2.55f : T<.66f ? (T-.34f)*2.65f : (T-.66f)*.87f;
                        }
                    }
                }
                else if (Unit.Position.Z > .1) { ClipName = TEXT("Leap"); Progress = .5f; }
                else
                {
                    Loop = true;
                    if (Unit.Dodge || Unit.Walk) { ClipName = Unit.Walk == Unit.Facing ? TEXT("Advance") : TEXT("Retreat"); }
                    else if (Unit.Style().Archer && Clips.Contains(TEXT("Draw")))
                    { ClipName=TEXT("Draw"); Progress=.04f; Loop=false; }
                }
            }
        }
        else if (IsPortrait() && Index == 0 && Unit.Style().Archer)
        {
            ClipName = TEXT("Standing_Draw_Arrow");
            Progress = 0.91f;
            Loop = false;
        }
        if (auto* Clip = Clips.Find(ClipName))
        {
            if (auto* Player = Cast<UDuelAnimation>(Rig[Index]->GetAnimInstance()))
            {
                const bool Run = Progress < 0 && !Battle.Freeze && Battle.State != Phase::Pause;
                const bool Grounded = Unit.Position.Z < 0.1 && !Unit.Down && !Unit.Dodge;
                const float Rate = Unit.Walk && !Unit.Guard ? (Index == 0 ? 1.08f : 0.94f) : 1.0f;
                Player->Drive(Clip->Get(), Progress, Loop, Run, Grounded, Rate, Clips.FindRef(TEXT("Ready")).Get());
            }
        }
    }

    const Point A = Battle.Units[0].Position, B = Battle.Units[1].Position;
    const int32 UltUser = Battle.State == Phase::Fight && IsUltimate(Battle.Units[0].Current) ? 0 :
        (Battle.State == Phase::Fight && IsUltimate(Battle.Units[1].Current) ? 1 : INDEX_NONE);
    const bool Ultimate = UltUser != INDEX_NONE;
    if (Ultimate && !InUltimate && UltimateSequence)
    {
        UltimateSequence->Play();
    }
    InUltimate = Ultimate || (Battle.State == Phase::Pause && InUltimate);
    const bool Cinema = InUltimate || Battle.State == Phase::RoundEnd;
    const double Separation = FMath::Abs(A.X - B.X);
    const double Center = (A.X + B.X) * 0.5;
    const double Time = GetWorld()->GetTimeSeconds();

    // Cinematic camera: wide golden-hour framing during combat, a fast push-in on the
    // ultimate user, a low sweep on the intro and a slow orbit on the victory screen.
    FVector Desired, Focus;
    float Fov = 50.0f;
    float Speed = 8.0f;
    if (Menu)
    {
        Desired = FVector(40, -1000, 156);
        if (Battle.State == Phase::Select) { Desired = FVector(0,-980,150); }
        Focus = Battle.State == Phase::Select ? FVector(0,0,110) : FVector(40, 0, 104);
        Fov = 44.0f;
        Speed = 6.0f;
    }
    else if (Battle.State == Phase::Finish)
    {
        const int32 Winner = Battle.Winner == 1 ? 1 : 0;
        const Point P = Battle.Units[Winner].Position;
        const double Angle = Time * 0.4;
        Desired = FVector(P.X + FMath::Sin(Angle) * 300.0, P.Y - FMath::Cos(Angle) * 300.0, 146.0);
        Focus = FVector(P.X, P.Y, 112.0);
        Fov = 38.0f;
        Speed = 2.5f;
    }
    else if (Battle.State == Phase::RoundEnd)
    {
        const double Distance = FMath::Max(430.0, Separation * 1.05 + 190.0);
        Desired = FVector(Center, -Distance, 132.0);
        Focus = FVector(Center, -10.0, 124.0);
        Fov = 44.0f;
        Speed = 3.0f;
    }
    else if (Ultimate)
    {
        const Fighter& User = Battle.Units[UltUser];
        const double Side = User.Facing;
        const float Charge = FMath::Clamp(User.Frame / float(User.Timing().Startup), 0.f, 1.f);
        const float Release = FMath::SmoothStep(.82f, 1.f, Charge);
        const bool Melee = !User.Style().Archer;
        const float AimHeight = User.Hero == Kumbhakarna ? 178.f : User.Hero == Hanuman ? 126.f : Melee ? 151.f : 139.f;
        FVector Close(User.Position.X + Side * (Melee ? 276. : -158.), User.Position.Y - 345., Melee ? 105. : 163.);
        switch (User.Hero)
        {
        case Hanuman: Close+=FVector(-Side*180,-145,100*Charge); break;
        case Kumbhakarna: Close+=FVector(Side*60,-190,-48); break;
        case Ravana: Close+=FVector(-Side*220*Charge,-110,65*Charge); break;
        case Lakshmana: Close+=FVector(Side*195,-110,-28); break;
        case Meghnad: Close+=FVector(220*Side*Charge,-105,54); break;
        default: break;
        }
        Desired = FMath::Lerp(Close, FVector(Center,-FMath::Max(610., Separation * 1.35 + 240.),141.), Release);
        Focus = FMath::Lerp(FVector(User.Position.X + Side * (Melee ? 0. : 63.),User.Position.Y,AimHeight), FVector(Center,0,119),Release);
        Fov = FMath::Lerp(47.f, 51.f, Release);
        Speed = 7.0f;
    }
    else if (Battle.State == Phase::Intro)
    {
        const float T = FMath::Clamp(Battle.Countdown / 95.0f, 0.0f, 1.0f);
        const float Ease = FMath::SmoothStep(0.0f, 1.0f, T);
        // Present each champion from the opponent's side, then pull back before "Fight".
        const float Reveal = FMath::SmoothStep(.23f, .42f, T);
        const float SwapShot = FMath::SmoothStep(.56f, .67f, T);
        const FVector Portrait = FMath::Lerp(FVector(B.X - 330., -300., 106.), FVector(A.X + 290., -265., 146.), SwapShot);
        const FVector Aim = FMath::Lerp(FVector(B.X,0,164.),FVector(A.X,0,138.),SwapShot);
        Desired = FMath::Lerp(FVector(Center,-710,138), Portrait, Reveal);
        Focus = FMath::Lerp(FVector(Center,0,122), Aim, Reveal);
        Fov = 48.f - 9.f * Ease;
        Speed = 13.f;
    }
    else
    {
        const bool Giant = Battle.Units[0].Hero == Kumbhakarna || Battle.Units[1].Hero == Kumbhakarna;
        const double Distance = FMath::Max(Giant ? 775. : 710., Separation * 1.17 + 310.) + FMath::Max(A.Z,B.Z)*1.32;
        Desired = FVector(Center, -Distance - FMath::Max(0.0, -FMath::Min(A.Y, B.Y)) * 0.6, 138.0);
        Focus = FVector(Center, -10.0, (Giant ? 134. : 123.) + FMath::Max(A.Z, B.Z) * 0.46);
        Fov = 48.0f;
        Speed = 8.0f;
    }
    FVector Position = DeltaSeconds == 0 ? Desired : FMath::VInterpTo(Camera->GetActorLocation(), Desired, DeltaSeconds, Speed);
    if (UseCaptureCamera) { Position = CapturePos; Focus = CaptureFocus; Fov = CaptureFOV; }
    if (Shake > 0)
    {
        Position += FVector(Effects.FRandRange(-Shake, Shake) * 0.5, 0, Effects.FRandRange(-Shake, Shake));
        Shake = FMath::FInterpTo(Shake, 0, DeltaSeconds, 17);
    }
    Camera->SetActorLocationAndRotation(Position, (Focus - Position).Rotation());
    Camera->GetCameraComponent()->SetFieldOfView(Fov);

    UpdateMatte(Fov);
    if (Capture && !CapturedUltimate && Battle.State == Phase::Fight && Cinema)
    {
        CapturedUltimate = true;
        Snap(TEXT("Ultimate"));
    }
}

bool ALankaMode::ActionHeld(int32 Index) const
{
    const APlayerController* Player = GetWorld()->GetFirstPlayerController();
    return Player && (Player->IsInputKeyDown(Keyboard[Index]) || (!Battle.Versus && Player->IsInputKeyDown(Gamepad[Index])));
}

FKey ALankaMode::Binding(int32 Index, bool Pad) const
{
    return (Pad ? Gamepad : Keyboard)[Index];
}

void ALankaMode::SaveControls()
{
    for (int32 Index = 0; Index < 12; ++Index)
    {
        GConfig->SetString(SettingsSection, *FString::Printf(TEXT("Key%d"), Index), *Keyboard[Index].ToString(), GGameUserSettingsIni);
        GConfig->SetString(SettingsSection, *FString::Printf(TEXT("Pad%d"), Index), *Gamepad[Index].ToString(), GGameUserSettingsIni);
    }
    GConfig->SetInt(SettingsSection, TEXT("Quality"), Quality, GGameUserSettingsIni);
    GConfig->Flush(false, GGameUserSettingsIni);
}

void ALankaMode::SetQuality(int32 Level, bool Save)
{
    Quality = FMath::Clamp(Level, 0, 3);
    if (UGameUserSettings* Settings = GEngine->GetGameUserSettings())
    {
        Settings->SetOverallScalabilityLevel(Quality);
        constexpr float Scale[] = {67, 85, 100, 100};
        Settings->SetResolutionScaleValueEx(Scale[Quality]);
        Settings->ApplyNonResolutionSettings();
        if (Save) { Settings->SaveSettings(); }
    }
    if (IConsoleVariable* Pool = IConsoleManager::Get().FindConsoleVariable(TEXT("r.Streaming.PoolSize")))
    {
        constexpr int32 Budget[] = {500, 750, 1000, 1350};
        Pool->Set(Budget[Quality], ECVF_SetByGameOverride);
    }
    if (Save) { SaveControls(); }
}

void ALankaMode::Navigate(Phase NewPhase)
{
    if (NewPhase == Phase::Menu) { Battle.Menu(); }
    else { Battle.State = NewPhase; }
    Cursor = 0;
    Pending = Move::None;
    PendingSecond = {};
    PendingDodge = false;
    Rebinding = INDEX_NONE;
    if (APlayerController* Player = GetWorld()->GetFirstPlayerController())
    {
        Player->bShowMouseCursor = NewPhase != Phase::Fight && NewPhase != Phase::Intro && NewPhase != Phase::RoundEnd;
    }
}

void ALankaMode::ApplyFullscreen()
{
    if (UGameUserSettings* Settings = GEngine->GetGameUserSettings())
    {
        Settings->SetFullscreenMode(Settings->GetFullscreenMode() == EWindowMode::Windowed ?
            EWindowMode::WindowedFullscreen : EWindowMode::Windowed);
        Settings->ApplySettings(false);
    }
}

void ALankaMode::Confirm()
{
    switch (Battle.State)
    {
    case Phase::Menu:
        if (Cursor == 3) { FPlatformMisc::RequestExit(false); }
        else if (Cursor == 2) { Navigate(Phase::Settings); }
        else { Battle.Human = 0; PickSlot = 0; Battle.Versus = false; Battle.Training = Cursor == 1; Navigate(Phase::Select); }
        break;
    case Phase::Select:
        Navigate(Phase::Intro);
        Battle.Start(Seed++);
        break;
    case Phase::Settings:
        if (Cursor == 13) { Navigate(Phase::Menu); }
        else if (Cursor == 0) { SetQuality((Quality + 1) % 4, true); }
        else { Rebinding = Cursor - 1; }
        break;
    case Phase::Pause: Navigate(Cursor == 0 ? Phase::Fight : Phase::Menu); break;
    case Phase::Finish:
        if (Cursor == 0) { Navigate(Phase::Intro); Battle.Start(Seed++); }
        else { Navigate(Phase::Menu); }
        break;
    default: break;
    }
}

void ALankaMode::Click(int32 Row)
{
    if (Row == INDEX_NONE || Rebinding != INDEX_NONE) { return; }
    if (Battle.State == Phase::Select && Row>=3 && Row<3+HeroCount) { SelectHero(PickSlot,Row-3); return; }
    if (Battle.State == Phase::Select && Row < 2) { PickSlot = Row; return; }
    Cursor = Row;
    Confirm();
}

bool ALankaMode::OnPress(FKey Key)
{
    if (IsPreparingStage()) { return true; }
    if (Benchmark) { return false; }
    if (Rebinding != INDEX_NONE && !Key.IsMouseButton() && !Key.IsAxis1D() && !Key.IsAxis2D())
    {
        FKey* Keys = Key.IsGamepadKey() ? Gamepad : Keyboard;
        for (int32 Index = 0; Index < 12; ++Index)
        {
            if (Index != Rebinding && Keys[Index] == Key) { Swap(Keys[Index], Keys[Rebinding]); break; }
        }
        Keys[Rebinding] = Key;
        Rebinding = INDEX_NONE;
        SaveControls();
        return true;
    }
    if (Key == EKeys::F11) { ApplyFullscreen(); return true; }
    if (Battle.State == Phase::Select && !Battle.Training && (Key == EKeys::V || Key == EKeys::Gamepad_Special_Left))
    {
        Battle.Versus = !Battle.Versus;
        return true;
    }
    if (Battle.State == Phase::Select && !Battle.Training &&
        (Key == EKeys::Tab || Key == EKeys::Gamepad_FaceButton_Top))
    {
        Battle.Difficulty = (Battle.Difficulty + 1) % 3;
        GConfig->SetInt(SettingsSection, TEXT("Difficulty"), Battle.Difficulty, GGameUserSettingsIni);
        GConfig->Flush(false, GGameUserSettingsIni);
        return true;
    }
    const auto Bound = [&](int32 Index) { return Key == Keyboard[Index] || Key == Gamepad[Index]; };
    const Phase Current = Battle.State;
    if (Bound(Pause) || (Current != Phase::Fight && (Key == EKeys::Escape || Key == EKeys::Gamepad_FaceButton_Right)))
    {
        if (Current == Phase::Fight) { Navigate(Phase::Pause); }
        else if (Current == Phase::Pause) { Navigate(Phase::Fight); }
        else if (Current == Phase::Select || Current == Phase::Settings || Current == Phase::Finish) { Navigate(Phase::Menu); }
        return true;
    }
    if (Current == Phase::Fight)
    {
        const bool Second = Battle.Versus && Key.IsGamepadKey();
        if (Bound(Step)) { (Second ? PendingSecond.Dodge : PendingDodge) = true; }
        constexpr int32 Actions[] = {Jab, Cross, Kick, Roundhouse, Special, Jump, Throw};
        constexpr Duel::Move Commands[] = {Move::Jab, Move::Cross, Move::Kick, Move::Round, Move::Special, Move::Jump, Move::Throw};
        for (int32 Index = 0; Index < UE_ARRAY_COUNT(Actions); ++Index)
        {
            if (Bound(Actions[Index])) { (Second ? PendingSecond.Command : Pending) = Commands[Index]; }
        }
        if (!Second && ((Bound(Jab) && ActionHeld(Kick)) || (Bound(Kick) && ActionHeld(Jab)))) { Pending = Move::Throw; }
        return false;
    }
    if (Current == Phase::Intro || Current == Phase::RoundEnd) { return false; }
    const int32 Vertical = int32(Key == EKeys::Down || Bound(Crouch)) - int32(Key == EKeys::Up || Bound(Step));
    const int32 Side = int32(Key == EKeys::Right || Bound(Right)) - int32(Key == EKeys::Left || Bound(Left));
    if (Current == Phase::Select && (Side || Vertical))
    {
        if (Vertical) { PickSlot = 1-PickSlot; }
        if (Side) { SelectHero(PickSlot, (Battle.Units[PickSlot].Hero + HeroCount + Side) % HeroCount); }
        return true;
    }
    else if (Vertical)
    {
        const int32 Count = Current == Phase::Menu ? 4 : (Current == Phase::Settings ? 14 : 2);
        Cursor = (Cursor + Count + Vertical) % Count;
    }
    if (Current == Phase::Settings && Cursor == 0 && Side) { SetQuality((Quality + 4 + Side) % 4, true); }
    if (Key == EKeys::Enter || Key == EKeys::Gamepad_FaceButton_Bottom) { Confirm(); }
    if (Key == EKeys::LeftMouseButton)
    {
        APlayerController* Player = GetWorld()->GetFirstPlayerController();
        float X, Y;
        if (Player && Player->GetMousePosition(X, Y))
        {
            if (const ALankaHUD* HUD = Cast<ALankaHUD>(Player->GetHUD())) { Click(HUD->ClickedRow(X, Y)); }
        }
    }
    return false;
}

bool ALankaController::InputKey(const FInputKeyEventArgs& Params)
{
    const bool BaseHandled = Super::InputKey(Params);
    if (Params.Event == IE_Pressed)
    {
        if (ALankaMode* Mode = GetWorld()->GetAuthGameMode<ALankaMode>()) { return Mode->OnPress(Params.Key) || BaseHandled; }
    }
    return BaseHandled;
}

void ALankaMode::CreateUltimateSequence()
{
    auto* Sequence = NewObject<ULevelSequence>(this);
    Sequence->Initialize();
    UMovieScene* Timeline = Sequence->GetMovieScene();
    Timeline->SetTickResolutionDirectly(FFrameRate(60, 1));
    Timeline->SetDisplayRate(FFrameRate(60, 1));
    Timeline->SetPlaybackRange(FFrameNumber(0), 51);
    auto* Track = Timeline->AddTrack<UMovieSceneFadeTrack>();
    auto* Gate = CastChecked<UMovieSceneFadeSection>(Track->CreateNewSection());
    Gate->SetRange(TRange<FFrameNumber>(FFrameNumber(0), FFrameNumber(51)));
    Gate->FadeColor = FLinearColor(0.09f, 0.024f, 0.014f);
    Gate->FloatCurve.AddCubicKey(FFrameNumber(0), 0.f);
    Gate->FloatCurve.AddCubicKey(FFrameNumber(16), 0.18f);
    Gate->FloatCurve.AddCubicKey(FFrameNumber(37), 0.13f);
    Gate->FloatCurve.AddCubicKey(FFrameNumber(44), 0.02f);
    Gate->FloatCurve.AddCubicKey(FFrameNumber(50), 0.f);
    Track->AddSection(*Gate);
    ALevelSequenceActor* SequenceActor = nullptr;
    UltimateSequence = ULevelSequencePlayer::CreateLevelSequencePlayer(
        this, Sequence, FMovieSceneSequencePlaybackSettings{}, SequenceActor);
}

void ALankaMode::Snap(const TCHAR* Label) const
{
    const FString Directory = FPaths::Combine(FPaths::ProjectSavedDir(), TEXT("Screenshots"));
    IFileManager::Get().MakeDirectory(*Directory, true);
    const FString Filename = FPaths::ConvertRelativePathToFull(FPaths::Combine(Directory, FString(Label) + TEXT(".png")));
    FScreenshotRequest::RequestScreenshot(Filename, false, false);
}

void ALankaMode::SetCaptureCamera(const FVector& Pos, const FVector& Focus, float FOV)
{
    CapturePos = Pos;
    CaptureFocus = Focus;
    CaptureFOV = FOV;
    UseCaptureCamera = true;
    Camera->GetCameraComponent()->SetFieldOfView(FOV);
}

void ALankaMode::RunCaptureSequence()
{
    if (CaptureHold > 0) { --CaptureHold; return; }
    if (!PendingCapture.IsEmpty())
    {
        UE_LOG(LogTemp, Display, TEXT("DHARMA CAPTURE %s sparks=%d core=%d fire=%d orbs=%d ring=%d particles=%d camera=%s fov=%.0f"), *PendingCapture,
               Sparks ? Sparks->GetInstanceCount() : -1, Core ? Core->GetInstanceCount() : -1, Fire ? Fire->GetInstanceCount() : -1,
               Orbs ? Orbs->GetInstanceCount() : -1,
               Ring ? Ring->GetInstanceCount() : -1, Particles.Num(), *Camera->GetActorLocation().ToString(), Camera->GetCameraComponent()->FieldOfView);
        Snap(*PendingCapture);
        PendingCapture.Reset();
        return;
    }
    auto Reset = [](Duel::Fighter& Unit, const FVector& Position)
    {
        Unit.Position = Point{Position.X, Position.Y, Position.Z};
        Unit.Facing = Position.X < 0 ? 1 : -1;
        Unit.Current = Duel::Move::None;
        Unit.Frame = 0;
        Unit.Stun = 0;
        Unit.Down = false;
        Unit.Guard = false;
        Unit.HP = 100;
        Unit.Meter = 0;
    };
    auto Shoot = [&](const TCHAR* Label)
    {
        PendingCapture = Label;
        CaptureHold = 4;
        ++CaptureStep;
    };
    const FVector MenuCamera(40, -1000, 156), MenuFocus(40, 0, 104);
    switch (CaptureStep)
    {
    case 0:
        SetCaptureCamera(MenuCamera, MenuFocus, 44);
        Navigate(Phase::Menu);
        Shoot(TEXT("MainMenu"));
        break;
    case 1:
        SetCaptureCamera(FVector(0,-980,150),FVector(0,0,110),44);
        Navigate(Phase::Select);
        Shoot(TEXT("CharacterSelect"));
        break;
    case 2:
        Battle.Start(118);
        Battle.State = Phase::Fight;
        Battle.Shots.clear();
        Reset(Battle.Units[0], FVector(110, 0, 0));
        Reset(Battle.Units[1], FVector(-110, 0, 0));
        SetCaptureCamera(FVector(0, -700, 144), FVector(0, 0, 126), 48);
        Shoot(TEXT("WideLanka"));
        break;
    case 3:
        // Solo shots park the other fighter far outside the lens.
        Reset(Battle.Units[0], FVector(-120, 30, 0));
        Reset(Battle.Units[1], FVector(560, 620, 0));
        SetCaptureCamera(FVector(295,-615,144),FVector(-95,30,126),42);
        Shoot(TEXT("RamaFullBody"));
        break;
    case 4:
        {
            const float HeadHeight = Battle.Units[0].Hero == Kumbhakarna ? 236.f : Battle.Units[0].Hero == Hanuman ? 169.f : 165.f;
            SetCaptureCamera(FVector(120,-180,HeadHeight+6),FVector(-120,30,HeadHeight),31);
        }
        Shoot(TEXT("RamaFace"));
        break;
    case 5:
        Reset(Battle.Units[1], FVector(120, -30, 0));
        Reset(Battle.Units[0], FVector(-560, 620, 0));
        SetCaptureCamera(FVector(-660, -345, 148), FVector(120, -30, 132), 38);
        Shoot(TEXT("RavanaFullBody"));
        break;
    case 6:
        SetCaptureCamera(FVector(-190, -110, 190), FVector(120, -30, 195), 44);
        Shoot(TEXT("RavanaFace"));
        break;
    case 7:
        // Low-angle boss entrance framing Ravana's crown and ten heads.
        SetCaptureCamera(FVector(-300, -520, 92), FVector(120, -30, 135), 38);
        Shoot(TEXT("BossEntrance"));
        break;
    case 8:
        Reset(Battle.Units[0], FVector(-80, 0, 0));
        Reset(Battle.Units[1], FVector(80, 0, 0));
        Battle.Units[0].Current = Duel::Move::Cross;
        Battle.Units[0].Frame = 12;
        SetCaptureCamera(FVector(0, -600, 180), FVector(0, 0, 112), 46);
        Shoot(TEXT("PunchImpact"));
        break;
    case 9:
        Battle.Units[0].Current = Duel::Move::Kick;
        Battle.Units[0].Frame = 18;
        Shoot(TEXT("KickImpact"));
        break;
    case 10:
        Battle.Units[1].Guard = true;
        Battle.Units[0].Current = Duel::Move::Cross;
        Battle.Units[0].Frame = 12;
        Shoot(TEXT("Blocking"));
        break;
    case 11:
        Battle.Units[1].Guard = false;
        Battle.Units[1].HP = 10;
        Battle.Units[1].Stun = 40;
        Battle.Units[1].Down = true;
        Battle.Units[0].Current = Duel::Move::Cross;
        Battle.Units[0].Frame = 12;
        Shoot(TEXT("HitReaction"));
        break;
    case 12:
        Reset(Battle.Units[0], FVector(-125, 10, 0));
        Reset(Battle.Units[1], FVector(150, -10, 0));
        Battle.Units[0].Meter = 100;
        Battle.Units[0].Current = Battle.Units[0].Style().Archer ? Duel::Move::Brahmastra : Duel::Move::Nightfall;
        Battle.Units[0].Frame = FMath::RoundToInt(Battle.Units[0].Timing().Startup*.78f);
        if (Battle.Units[0].Hero==Hanuman) { Battle.Units[0].Position.Z=92; }
        SetCaptureCamera(FVector(0, -560, 150), FVector(10, 0, 128), 56);
        Shoot(TEXT("RamaBrahmastra"));
        break;
    case 13:
        Reset(Battle.Units[0], FVector(-125, 10, 0));
        Reset(Battle.Units[1], FVector(150, -10, 0));
        Battle.Units[0].Current = Battle.Units[0].Style().Archer ? Duel::Move::Brahmastra : Duel::Move::Nightfall;
        Battle.Units[0].Frame = Battle.Units[0].Timing().Startup+2;
        Battle.Shots.clear();
        if (Battle.Units[0].Style().Archer) { Battle.Shots.push_back({Point{20, 0, 147}, 0, 1, 7, Duel::Move::Brahmastra}); }
        SetCaptureCamera(FVector(0, -370, 154), FVector(15, 0, 132), 58);
        Shoot(TEXT("BrahmastraRelease"));
        break;
    case 14:
        Battle.Shots.clear();
        Reset(Battle.Units[0], FVector(-95, 0, 0));
        Reset(Battle.Units[1], FVector(95, 0, 0));
        Battle.Units[1].Meter = 100;
        Battle.Units[1].Current = Duel::Move::Nightfall;
        Battle.Units[1].Frame = 36;
        SetCaptureCamera(FVector(0, -360, 150), FVector(0, 0, 132), 56);
        Shoot(TEXT("RavanaUltimate"));
        break;
    case 15:
        Reset(Battle.Units[0], FVector(150, 10, 0));
        Reset(Battle.Units[1], FVector(-40, -10, 0));
        Battle.Units[1].Meter = 100;
        Battle.Units[1].Current = Duel::Move::Nightfall;
        Battle.Units[1].Frame = 47;
        SetCaptureCamera(FVector(0, -380, 152), FVector(35, 0, 124), 56);
        Shoot(TEXT("NightfallSlash"));
        break;
    case 16:
        Reset(Battle.Units[0], FVector(-80, 0, 0));
        Reset(Battle.Units[1], FVector(80, 0, 0));
        Battle.Units[1].HP = 1;
        Battle.Units[1].Stun = 40;
        Battle.Units[1].Down = true;
        Battle.Units[0].Current = Duel::Move::Cross;
        Battle.Units[0].Frame = 12;
        SetCaptureCamera(FVector(0, -520, 170), FVector(0, 0, 100), 42);
        Shoot(TEXT("Knockout"));
        break;
    case 17:
        // Winner stands centred in the arena; the defeated fighter is parked outside the lens.
        Reset(Battle.Units[0], FVector(0, 0, 0));
        Reset(Battle.Units[1], FVector(560, 620, 0));
        Battle.Units[0].Wins = 2;
        Battle.Units[1].Wins = 0;
        Battle.State = Phase::Finish;
        Battle.Winner = 0;
        SetCaptureCamera(FVector(20, -430, 150), FVector(0, 0, 116), 42);
        Shoot(TEXT("Victory"));
        break;
    default:
        FPlatformMisc::RequestExit(false);
        break;
    }
}

void ALankaMode::RecordFrame(float DeltaSeconds)
{
    if (Battle.State == Phase::Fight)
    {
        const float Ms = DeltaSeconds * 1000.0f;
        ++FrameIndex;
        if (Ms > 250.0f)
        {
            ++SpikeCount;
            MaxSpikeMs = FMath::Max(MaxSpikeMs, Ms);
            UE_LOG(LogTemp, Warning, TEXT("DHARMA SPIKE frame=%d ms=%.1f"), FrameIndex, Ms);
        }
        if (!Tour && Ms > 20.f)
        {
            SlowFrames.Add({FrameIndex, Matches+1, static_cast<int32>(Battle.Ticks),
                static_cast<int32>(Battle.Hits), static_cast<int32>(Battle.Shots.size()),
                Particles.Num(), Rings.Num(), Ms, InUltimate});
        }
        FrameTimes.Add(Ms);
        if (FrameTimes.Num() % 60 == 1)
        {
            PeakRAM = FMath::Max(PeakRAM, FPlatformMemory::GetStats().UsedPhysical);
            FTextureMemoryStats Stats;
            if (GDynamicRHI)
            {
                RHIGetTextureMemoryStats(Stats);
                PeakVRAM = FMath::Max(PeakVRAM, Stats.StreamingMemorySize + Stats.NonStreamingMemorySize);
            }
        }
    }
}

void ALankaMode::FinishBenchmark()
{
    if (FrameTimes.Num())
    {
        // Defer formatting and disk access until the last match has ended.
        if (!Tour)
        {
            FString Delays(TEXT("Frame,Match,Tick,Contacts,Shots,Particles,Rings,Ms,Ultimate\n"));
            for (const FSlowFrame& Row : SlowFrames)
            {
                Delays += FString::Printf(TEXT("%d,%d,%d,%d,%d,%d,%d,%.3f,%d\n"),Row.Number,
                    Row.MatchNumber,Row.Tick,Row.Contacts,Row.Shots,Row.Particles,Row.Rings,
                    Row.Milliseconds,int32(Row.Ultimate));
            }
            FFileHelper::SaveStringToFile(Delays,*FPaths::Combine(FPaths::ProjectSavedDir(),TEXT("DuelSlowFrames.csv")));
        }
        FrameTimes.Sort();
        const int32 Count = FrameTimes.Num();
        const int32 Tail = (Count + 99) / 100;
        double Sum = 0, TailSum = 0;
        int32 Slow = 0, VerySlow = 0;
        for (int32 I = 0; I < Count; ++I)
        {
            const float Time = FrameTimes[I];
            Sum += Time;
            Slow += Time > 16.67f;
            VerySlow += Time > 33.33f;
            if (I >= Count - Tail) { TailSum += Time; }
        }
        const double Median = (FrameTimes[(Count-1)/2] + FrameTimes[Count/2]) * .5;
        BenchmarkReport += FString::Printf(TEXT("frames=%d mean_fps=%.2f p95_ms=%.2f p99_ms=%.2f max_ms=%.2f over_16_67_ms=%d median_ms=%.2f over_33_33_ms=%d low_1pct_fps=%.2f peak_rhi_texture_MiB=%.1f\n"),
            Count, Count * 1000.0 / Sum,
            FrameTimes[FMath::FloorToInt((Count-1)*0.95)],
            FrameTimes[FMath::FloorToInt((Count-1)*0.99)], FrameTimes.Last(),
            Slow, Median, VerySlow, Tail * 1000.0 / TailSum, PeakVRAM / 1048576.0);
        FFileHelper::SaveStringToFile(BenchmarkReport, *FPaths::Combine(FPaths::ProjectSavedDir(), TEXT("DuelBenchmark.txt")));
        UE_LOG(LogTemp, Display, TEXT("DHARMA PERF frames=%d mean_fps=%.2f mean_ms=%.2f p1_ms=%.2f p95_ms=%.2f p99_ms=%.2f max_ms=%.2f peak_working_set_MiB=%.1f peak_rhi_texture_MiB=%.1f"),
           FrameTimes.Num(), FrameTimes.Num() * 1000.0 / Sum, Sum / FrameTimes.Num(),
           FrameTimes[FMath::FloorToInt((FrameTimes.Num() - 1) * 0.01)],
           FrameTimes[FMath::FloorToInt((FrameTimes.Num() - 1) * 0.95)],
           FrameTimes[FMath::FloorToInt((FrameTimes.Num() - 1) * 0.99)], FrameTimes.Last(),
           PeakRAM / 1048576.0, PeakVRAM / 1048576.0);
        UE_LOG(LogTemp, Display, TEXT("DHARMA SPIKES count=%d max_ms=%.1f"), SpikeCount, MaxSpikeMs);
        if (GEngine && GEngine->GetGameUserSettings())
        {
            const FIntPoint Resolution = GEngine->GetGameUserSettings()->GetScreenResolution();
            UE_LOG(LogTemp, Display, TEXT("DHARMA OUTPUT resolution=%dx%d scalability=%d"),
               Resolution.X, Resolution.Y, GEngine->GetGameUserSettings()->GetOverallScalabilityLevel());
        }
    }
    FPlatformMisc::RequestExit(false);
}
