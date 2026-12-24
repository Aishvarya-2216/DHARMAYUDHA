#include "LankaMode.h"

#include "Animation/AnimSequence.h"
#include "DuelAnimation.h"
#include "Camera/CameraActor.h"
#include "Camera/CameraComponent.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Components/SkeletalMeshComponent.h"
#include "DynamicRHI.h"
#include "RHIStats.h"
#include "Misc/CommandLine.h"
#include "Engine/Engine.h"
#include "GameFramework/GameUserSettings.h"
#include "Engine/SkeletalMesh.h"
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
const TCHAR* FighterNames[] = {TEXT("Rama"), TEXT("Ravana")};
constexpr double FixedStep = 1.0 / 60.0;

FString Pose(const Match& Battle, int32 Index, float& Progress, bool& Loop)
{
    const Fighter& Unit = Battle.Units[Index];
    Progress = -1;
    Loop = false;
    if (Battle.State == Phase::Menu || Battle.State == Phase::Select || Battle.State == Phase::Settings)
    {
        if (Index == 0) { Progress = 0.91f; return TEXT("Standing_Draw_Arrow"); }
        Loop = true;
        return TEXT("Sword_Ready_Preview");
    }
    if (Battle.State == Phase::RoundEnd || Battle.State == Phase::Finish)
    {
        return Index == Battle.Winner ? TEXT("Golf_Putt_Victory") : TEXT("Defeat");
    }
    if (Unit.Stun)
    {
        Progress = Unit.Down ? 0.68f - Unit.Stun * 0.01f : 0.32f;
        return Unit.Down ? TEXT("Livershot_Knockdown") : TEXT("Standing_Block_Start");
    }
    if (Unit.Guard || Unit.Block)
    {
        Progress = 0.55f;
        return Unit.Low ? TEXT("Crouch_Idle") : TEXT("Standing_Block_Start");
    }
    if (Unit.Current != Move::None)
    {
        const Attack& AttackData = Data(Unit.Current);
        const float Strike = AttackData.Reach == 0 ? 0.99f : (Unit.Current >= Move::Chandrahasa ? 0.48f : 0.42f);
        Progress = Unit.Frame <= AttackData.Startup ? Strike * Unit.Frame / AttackData.Startup :
            Strike + (1 - Strike) * (Unit.Frame - AttackData.Startup) / (AttackData.Active + AttackData.Recovery);
        return UTF8_TO_TCHAR(AttackData.Clip);
    }
    if (Unit.Position.Z > 0) { Progress = 0.45f; return TEXT("Jumping"); }
    Loop = true;
    if (Unit.Low) { return TEXT("Crouch_Idle"); }
    if (Unit.Walk) { return Unit.Walk == Unit.Facing ? TEXT("Standing_Walk_Forward") : TEXT("Standing_Walk_Back"); }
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
    FParse::Value(FCommandLine::Get(), TEXT("-DharmaQuality="), Quality);
    SetQuality(Quality, false);
    CreateStage();
    CreateFighters();
    Camera = GetWorld()->SpawnActor<ACameraActor>();
    Camera->GetCameraComponent()->SetFieldOfView(52);
    CreateUltimateSequence();
    if (APlayerController* Player = GetWorld()->GetFirstPlayerController()) { Player->SetViewTarget(Camera); }

    Benchmark = FParse::Param(FCommandLine::Get(), TEXT("DharmaBenchmark"));
    Capture = FParse::Param(FCommandLine::Get(), TEXT("DharmaCapture"));
    CaptureAll = FParse::Param(FCommandLine::Get(), TEXT("DharmaCaptureAll"));
    if (CaptureAll) { Battle.Menu(); CaptureStep = 0; }
    if (Benchmark)
    {
        Battle.Demo = true;
        Battle.Start(Seed);
        if (UGameUserSettings* Settings = GEngine->GetGameUserSettings())
        {
            Settings->SetVSyncEnabled(false);
            Settings->SetFrameRateLimit(0);
            Settings->ApplyNonResolutionSettings();
        }
        UE_LOG(LogTemp, Display, TEXT("DHARMA GPU: %s"), *GRHIAdapterName);
    }
    else { Navigate(Phase::Menu); }
    Present(0);
}

void ALankaMode::CreateFighters()
{
    static const TCHAR* OtherClips[] = {TEXT("Crouch_Idle"), TEXT("Fighting_Idle"), TEXT("Standing_Walk_Forward"),
        TEXT("Standing_Walk_Back"), TEXT("Jumping"), TEXT("Standing_Block_Start"), TEXT("Defeat"),
        TEXT("Golf_Putt_Victory"), TEXT("Sword_Ready_Preview")};
    for (int32 Index = 0; Index < 2; ++Index)
    {
        const FString Name = FighterNames[Index];
        const FString Path = FString::Printf(TEXT("/Game/Fighters/%s/%s/SkeletalMeshes/"), *Name, *Name);
        AActor* Actor = GetWorld()->SpawnActor<AActor>();
        Rig[Index] = NewObject<USkeletalMeshComponent>(Actor, TEXT("Fighter"));
        Actor->SetRootComponent(Rig[Index]);
        Rig[Index]->SetSkeletalMeshAsset(LoadObject<USkeletalMesh>(nullptr, *(Path + Name + TEXT(".") + Name)));
        Rig[Index]->SetCollisionEnabled(ECollisionEnabled::NoCollision);
        Rig[Index]->SetAnimInstanceClass(UDuelAnimation::StaticClass());
        Rig[Index]->VisibilityBasedAnimTickOption = EVisibilityBasedAnimTickOption::AlwaysTickPoseAndRefreshBones;
        Rig[Index]->RegisterComponent();
        Rig[Index]->AddTickPrerequisiteActor(this);
        auto& Clips = Index == 0 ? RamaClips : RavanaClips;
        const auto Load = [&](const TCHAR* Clip)
        {
            if (Clips.Contains(FName(Clip))) { return; }
            const FString Asset = Name + Clip;
            if (UAnimSequence* Sequence = LoadObject<UAnimSequence>(nullptr, *(Path + Asset + TEXT(".") + Asset)))
            {
                Clips.Add(FName(Clip), Sequence);
            }
        };
        for (const TCHAR* Clip : OtherClips)
        {
            if (Index == 1 || FCString::Strcmp(Clip, TEXT("Sword_Ready_Preview")) != 0) { Load(Clip); }
        }
        for (int32 Slot = 1; Slot <= static_cast<int32>(Move::Nightfall); ++Slot)
        {
            if ((Index == 0 && Slot >= static_cast<int32>(Move::Chandrahasa)) ||
                (Index == 1 && Slot >= static_cast<int32>(Move::Agneyastra) && Slot <= static_cast<int32>(Move::Brahmastra))) { continue; }
            Load(UTF8_TO_TCHAR(Data(static_cast<Duel::Move>(Slot)).Clip));
        }
        UE_LOG(LogTemp, Display, TEXT("DHARMA RIG %s mesh=%d bones=%d clips=%d"), *Name,
               Rig[Index]->GetSkeletalMeshAsset() != nullptr, Rig[Index]->GetNumBones(), Clips.Num());
    }
}

void ALankaMode::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);
    Accumulator += FMath::Min(static_cast<double>(DeltaSeconds), 0.15);
    while (Accumulator >= FixedStep)
    {
        Accumulator -= FixedStep;
        StepSimulation();
    }
    Present(DeltaSeconds);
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

void ALankaMode::StepSimulation()
{
    const Phase Previous = Battle.State;
    Input Controls;
    if (Battle.State == Phase::Fight && !Battle.Demo)
    {
        Controls.Walk = int32(ActionHeld(Right)) - int32(ActionHeld(Left));
        Controls.Crouch = ActionHeld(Crouch);
        Controls.Command = Pending;
        if (!Battle.Freeze) { Pending = Move::None; }
    }
    Battle.Tick(Controls);
    for (const Contact& Event : Battle.Contacts) { Impact(Event); }
    if (Battle.State == Phase::Intro && Previous != Phase::Intro) { Feedback.Reset(); }
    if (!Benchmark || Previous == Battle.State) { return; }
    if (Capture && Previous == Phase::Fight && Battle.State == Phase::RoundEnd && Matches == 0) { Snap(TEXT("RoundEnd")); }
    if (Battle.State == Phase::Finish)
    {
        ++Matches;
        UE_LOG(LogTemp, Display, TEXT("DHARMA MATCH %d seed=%d Rama=%d Ravana=%d ticks=%d contacts=%d shots=%d"),
               Matches, Seed, Battle.Units[0].Wins, Battle.Units[1].Wins, Battle.Ticks, Battle.Hits, Battle.ShotsFired);
        if (Matches == 3) { FinishBenchmark(); }
        else { Battle.Start(++Seed); }
    }
}

void ALankaMode::Present(float DeltaSeconds)
{
    const bool Menu = Battle.State == Phase::Menu || Battle.State == Phase::Select || Battle.State == Phase::Settings;
    for (int32 Index = 0; Index < 2; ++Index)
    {
        const Fighter& Unit = Battle.Units[Index];
        const FVector Position = Menu ? FVector(Index == 0 ? -35 : 182, 0, 0) : FVector(Unit.Position.X, Unit.Position.Y, Unit.Position.Z);
        // Interchange maps the source +Z forward direction to the skeletal mesh's +Y.
        const float Yaw = -Unit.Facing * (Menu ? 110.0f : 90.0f);
        Rig[Index]->SetWorldLocationAndRotation(Position, FRotator(0, Yaw, 0));
        float Progress;
        bool Loop;
        const FName ClipName(*Pose(Battle, Index, Progress, Loop));
        auto& Clips = Index == 0 ? RamaClips : RavanaClips;
        if (auto* Clip = Clips.Find(ClipName))
        {
            if (auto* Player = Cast<UDuelAnimation>(Rig[Index]->GetAnimInstance()))
            {
                const bool Run = Progress < 0 && !Battle.Freeze && Battle.State != Phase::Pause;
                const bool Grounded = !Menu && Unit.Position.Z < 0.1 && Unit.Current == Move::None && !Unit.Down;
                const float Rate = Unit.Walk && !Unit.Guard ? (Index == 0 ? 1.08f : 0.94f) : 1.0f;
                Player->Drive(Clip->Get(), Progress, Loop, Run, Grounded, Rate);
            }
        }
    }

    const Point A = Battle.Units[0].Position, B = Battle.Units[1].Position;
    const bool Ultimate = Battle.State == Phase::Fight &&
        (IsUltimate(Battle.Units[0].Current) || IsUltimate(Battle.Units[1].Current));
    if (Ultimate && !InUltimate && UltimateSequence)
    {
        UltimateSequence->Play();
    }
    InUltimate = Ultimate || (Battle.State == Phase::Pause && InUltimate);
    const bool Cinema = InUltimate || Battle.State == Phase::RoundEnd;
    const double Separation = FMath::Abs(A.X - B.X);
    const double Center = (A.X + B.X) * 0.5;
    const double Distance = FMath::Max(Cinema ? 420.0 : 510.0, Separation * 1.15 + 210.0);
    FVector Focus(Menu ? -83.0 : Center, -10, 111 + FMath::Max(A.Z, B.Z) * 0.30);
    const FVector Desired = Menu ? FVector(-83, -590, 149) :
        FVector(Center + (Cinema ? 44 : 0), -Distance - FMath::Max(0.0, -FMath::Min(A.Y, B.Y)), Cinema ? 146 : 163);
    FVector Position = DeltaSeconds == 0 ? Desired : FMath::VInterpTo(Camera->GetActorLocation(), Desired, DeltaSeconds, 8);
    if (UseCaptureCamera) { Position = CapturePos; Focus = CaptureFocus; }
    if (Shake > 0)
    {
        Position.Z += Effects.FRandRange(-Shake, Shake);
        Shake = FMath::FInterpTo(Shake, 0, DeltaSeconds, 17);
    }
    Camera->SetActorLocationAndRotation(Position, (Focus - Position).Rotation());
    if (Capture && !CapturedUltimate && Battle.State == Phase::Fight && Cinema)
    {
        CapturedUltimate = true;
        Snap(TEXT("Ultimate"));
    }
}

bool ALankaMode::ActionHeld(int32 Index) const
{
    const APlayerController* Player = GetWorld()->GetFirstPlayerController();
    return Player && (Player->IsInputKeyDown(Keyboard[Index]) || Player->IsInputKeyDown(Gamepad[Index]));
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
        else { Battle.Training = Cursor == 1; Navigate(Phase::Select); }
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
    if (Battle.State == Phase::Select && Row < 2) { Battle.Human = Row; return; }
    Cursor = Row;
    Confirm();
}

bool ALankaMode::OnPress(FKey Key)
{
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
        if (Bound(Step)) { Battle.Sidestep(); }
        constexpr int32 Actions[] = {Jab, Cross, Kick, Roundhouse, Special, Jump, Throw};
        constexpr Duel::Move Commands[] = {Move::Jab, Move::Cross, Move::Kick, Move::Round, Move::Special, Move::Jump, Move::Throw};
        for (int32 Index = 0; Index < UE_ARRAY_COUNT(Actions); ++Index)
        {
            if (Bound(Actions[Index])) { Pending = Commands[Index]; }
        }
        if ((Bound(Jab) && ActionHeld(Kick)) || (Bound(Kick) && ActionHeld(Jab))) { Pending = Move::Throw; }
        return false;
    }
    if (Current == Phase::Intro || Current == Phase::RoundEnd) { return false; }
    const int32 Vertical = int32(Key == EKeys::Down || Bound(Crouch)) - int32(Key == EKeys::Up || Bound(Step));
    const int32 Side = int32(Key == EKeys::Right || Bound(Right)) - int32(Key == EKeys::Left || Bound(Left));
    if (Current == Phase::Select && (Side || Vertical)) { Battle.Human = 1 - Battle.Human; }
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
        Snap(Label);
        CaptureHold = 4;
        ++CaptureStep;
    };
    switch (CaptureStep)
    {
    case 0: Navigate(Phase::Menu); Shoot(TEXT("MainMenu")); break;
    case 1: Navigate(Phase::Select); Shoot(TEXT("CharacterSelect")); break;
    case 2:
        Battle.Start(118);
        Battle.State = Phase::Fight;
        Reset(Battle.Units[0], FVector(-110, 0, 0));
        Reset(Battle.Units[1], FVector(110, 0, 0));
        SetCaptureCamera(FVector(-330, -720, 280), FVector(0, 0, 110), 42);
        Shoot(TEXT("WideLanka"));
        break;
    case 3:
        Reset(Battle.Units[0], FVector(-120, 30, 0));
        Reset(Battle.Units[1], FVector(120, -30, 0));
        SetCaptureCamera(FVector(-310, -460, 190), FVector(-120, 30, 105), 38);
        Shoot(TEXT("RamaFullBody"));
        break;
    case 4:
        SetCaptureCamera(FVector(-120, -180, 134), FVector(-120, 30, 132), 22);
        Shoot(TEXT("RamaFace"));
        break;
    case 5:
        Reset(Battle.Units[1], FVector(120, -30, 0));
        Reset(Battle.Units[0], FVector(-120, 30, 0));
        SetCaptureCamera(FVector(310, 460, 190), FVector(120, -30, 105), 38);
        Shoot(TEXT("RavanaFullBody"));
        break;
    case 6:
        SetCaptureCamera(FVector(120, 180, 134), FVector(120, -30, 132), 22);
        Shoot(TEXT("RavanaFace"));
        break;
    case 7:
        Reset(Battle.Units[0], FVector(-80, 0, 0));
        Reset(Battle.Units[1], FVector(80, 0, 0));
        Battle.Units[0].Current = Duel::Move::Cross;
        Battle.Units[0].Frame = 12;
        SetCaptureCamera(FVector(0, -560, 210), FVector(0, 0, 110), 40);
        Shoot(TEXT("PunchImpact"));
        break;
    case 8:
        Battle.Units[0].Current = Duel::Move::Kick;
        Battle.Units[0].Frame = 18;
        Snap(TEXT("KickImpact"));
        CaptureHold = 4;
        ++CaptureStep;
        break;
    case 9:
        Battle.Units[1].Guard = true;
        Battle.Units[0].Current = Duel::Move::Cross;
        Battle.Units[0].Frame = 12;
        Snap(TEXT("Blocking"));
        CaptureHold = 4;
        ++CaptureStep;
        break;
    case 10:
        Battle.Units[1].HP = 10;
        Battle.Units[1].Stun = 40;
        Battle.Units[1].Down = true;
        Battle.Units[0].Current = Duel::Move::Cross;
        Battle.Units[0].Frame = 12;
        Snap(TEXT("HitReaction"));
        CaptureHold = 4;
        ++CaptureStep;
        break;
    case 11:
        Battle.Units[0].Meter = 100;
        Battle.Units[0].Current = Duel::Move::Brahmastra;
        Battle.Units[0].Frame = 0;
        Snap(TEXT("RamaBrahmastra"));
        CaptureHold = 4;
        ++CaptureStep;
        break;
    case 12:
        Battle.Units[1].Meter = 100;
        Battle.Units[1].Current = Duel::Move::Nightfall;
        Battle.Units[1].Frame = 0;
        Snap(TEXT("RavanaUltimate"));
        CaptureHold = 4;
        ++CaptureStep;
        break;
    case 13:
        Battle.Units[1].HP = 1;
        Battle.Units[1].Stun = 40;
        Battle.Units[1].Down = true;
        Snap(TEXT("Knockout"));
        CaptureHold = 4;
        ++CaptureStep;
        break;
    case 14:
        Battle.State = Phase::Finish;
        Battle.Winner = 0;
        Battle.Units[0].Wins = 2;
        Battle.Units[1].Wins = 0;
        SetCaptureCamera(FVector(0, -680, 260), FVector(0, 0, 120), 50);
        Snap(TEXT("Victory"));
        CaptureDone = true;
        break;
    default:
        CaptureDone = true;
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
        FrameTimes.Sort();
        double Sum = 0;
        for (float Time : FrameTimes) { Sum += Time; }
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
