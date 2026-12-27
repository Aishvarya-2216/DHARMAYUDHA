#pragma once

#include "CoreMinimal.h"
#include "Duel.h"
#include "GameFramework/GameModeBase.h"
#include "GameFramework/HUD.h"
#include "GameFramework/PlayerController.h"
#include "LankaMode.generated.h"

class ACameraActor;
class ADirectionalLight;
class APointLight;
class USkeletalMeshComponent;
class UAnimSequence;
class UInstancedStaticMeshComponent;
class UStaticMeshComponent;
class UMaterialInterface;
class UNiagaraSystem;
class USoundBase;
class ULevelSequencePlayer;
class UFont;
class UFontFace;

UCLASS()
class ALankaMode : public AGameModeBase
{
    GENERATED_BODY()

public:
    ALankaMode();
    virtual void BeginPlay() override;
    virtual void Tick(float DeltaSeconds) override;

    bool IsPreparingStage() const { return ReadyFrames < 5; }
    bool IsPortrait() const { return CaptureAll && CaptureStep >= 4 && CaptureStep <= 8; }
    Duel::Match Battle;
    int32 PickSlot = 0;
    int32 Cursor = 0, Quality = 1, Seed = 118, Rebinding = INDEX_NONE;
    FString Feedback;
    float FlashSeconds = 0;
    FKey Binding(int32 Index, bool Gamepad) const;
    bool ActionHeld(int32 Index) const;
    bool OnPress(FKey Key);
    void Click(int32 Row);
    void SetQuality(int32 Level, bool Save);

private:
    void Confirm();
    void Navigate(Duel::Phase Phase);
    void CreateStage();
    UPROPERTY()
    TObjectPtr<USoundBase> Foley[12];
    void Sound(int32 Cue, FVector At, float Gain, float Pitch = 1.f);
    void CreateFighters();
    void SelectHero(int32 Slot, int32 Hero);
    void LoadPair(int32 First, int32 Second);
    Duel::Input PendingSecond;
    int32 Loaded[2] = {-1,-1};
    bool Tour = false, AbilityTest = false;
    int32 AbilityRun = 0;
    UPROPERTY()
    TArray<TObjectPtr<UNiagaraSystem>> DivineHits;
    int32 Showcase = -1;
    void Present(float DeltaSeconds);
    void StepSimulation();
    void Impact(const Duel::Contact& Event);
    void UpdateEffects(float DeltaSeconds);
    void EquipNative(int32 Slot, USkeletalMeshComponent* Body);
    void DrawDivineGear(float Time);
    UPROPERTY()
    TArray<TObjectPtr<UInstancedStaticMeshComponent>> Relics;
    UPROPERTY()
    TArray<TObjectPtr<UInstancedStaticMeshComponent>> Elements;
    FVector LastEdge[2] = {};
    bool HasEdge[2] = {};
    void UpdateMatte(float Fov);
    void SaveControls();
    void ApplyFullscreen();
    void CreateUltimateSequence();
    void RunCaptureSequence();
    void RecordFrame(float DeltaSeconds);
    void FinishBenchmark();
    void Snap(const TCHAR* Label) const;
    void SetCaptureCamera(const FVector& Pos, const FVector& Focus, float FOV);

    UPROPERTY()
    TObjectPtr<ACameraActor> Camera;
    UPROPERTY()
    TObjectPtr<USkeletalMeshComponent> Rig[2];
    UPROPERTY()
    TMap<FName, TObjectPtr<UAnimSequence>> RamaClips;
    UPROPERTY()
    TMap<FName, TObjectPtr<UAnimSequence>> RavanaClips;
    UPROPERTY()
    TObjectPtr<UInstancedStaticMeshComponent> Fire;
    UPROPERTY()
    TObjectPtr<UInstancedStaticMeshComponent> Water;
    UPROPERTY()
    TObjectPtr<UInstancedStaticMeshComponent> Sparks;
    UPROPERTY()
    TObjectPtr<UInstancedStaticMeshComponent> Core;
    UPROPERTY()
    TObjectPtr<UInstancedStaticMeshComponent> Ring;
    UPROPERTY()
    TObjectPtr<UInstancedStaticMeshComponent> Orbs;
    UPROPERTY()
    TObjectPtr<UInstancedStaticMeshComponent> CoreOrbs;
    UPROPERTY()
    TObjectPtr<UInstancedStaticMeshComponent> Veils[3];
    UPROPERTY()
    TObjectPtr<UInstancedStaticMeshComponent> Seals[3];
    UPROPERTY()
    TObjectPtr<UInstancedStaticMeshComponent> Wakes[3];
    UPROPERTY()
    TObjectPtr<UInstancedStaticMeshComponent> Bursts[3];
    UPROPERTY()
    TObjectPtr<UInstancedStaticMeshComponent> CinderFan;
    struct HitFlare { FVector At; float Age, Radius; int32 Tint; };
    TArray<HitFlare> HitFlares;
    UPROPERTY()
    TObjectPtr<APointLight> FlashLight;
    UPROPERTY()
    TObjectPtr<APointLight> LampLights[2];
    int32 ReadyFrames = 0;
    float PreparationTime = 0.f;
    FString BenchmarkReport;
    UPROPERTY()
    TObjectPtr<UStaticMeshComponent> Matte;
    UPROPERTY()
    TObjectPtr<UNiagaraSystem> Dust;
    UPROPERTY()
    TObjectPtr<UNiagaraSystem> BladeImpact;
    UPROPERTY()
    TObjectPtr<UNiagaraSystem> CourtImpact;
    UPROPERTY()
    TObjectPtr<UNiagaraSystem> AstraImpact;
    UPROPERTY()
    TObjectPtr<ULevelSequencePlayer> UltimateSequence;
    struct Particle { FVector Position, Velocity; float Age, Life, Size; int32 Kind; };
    struct Shockwave { FVector Position; float Age, Life, Radius; int32 Kind; };
    TArray<Particle> Particles;
    TArray<Shockwave> Rings;
    float FlashPower = 0.0f;
    float CinemaBlend = 0.0f;
    float IntroBlend = 1.0f;
    FRandomStream Effects{1776};
    TArray<float> FrameTimes;
    struct FSlowFrame
    {
        int32 Number, MatchNumber, Tick, Contacts, Shots, Particles, Rings;
        float Milliseconds;
        bool Ultimate;
    };
    TArray<FSlowFrame> SlowFrames;
    FKey Keyboard[12], Gamepad[12];
    UPROPERTY()
    TObjectPtr<UStaticMeshComponent> Sword;
    struct BladeSample { FVector Base, Tip; float Age; };
    TArray<BladeSample> BladeHistory;
    bool PendingDodge = false;
    Duel::Move Pending = Duel::Move::None;
    double Accumulator = 0;
    float Shake = 0;
    uint64 PeakRAM = 0, PeakVRAM = 0;
    int32 Matches = 0, FrameIndex = 0, SpikeCount = 0;
    float MaxSpikeMs = 0.0f;
    bool InUltimate = false;
    bool Benchmark = false, Capture = false, CaptureAll = false;
    int32 CaptureStep = 0, CaptureHold = 0;
    FString PendingCapture;
    FVector CapturePos, CaptureFocus;
    float CaptureFOV = 52.0f;
    bool UseCaptureCamera = false;
    bool CapturedAction = false, CapturedUltimate = false;
};

UCLASS()
class ALankaController : public APlayerController
{
    GENERATED_BODY()
    virtual bool InputKey(const FInputKeyEventArgs& Params) override;
};

UCLASS()
class ALankaHUD : public AHUD
{
    GENERATED_BODY()

public:
    virtual void DrawHUD() override;
    int32 ClickedRow(float X, float Y) const;

private:
    UPROPERTY()
    TObjectPtr<UFont> DisplayFont;
    UPROPERTY()
    TObjectPtr<UFontFace> DisplayFace;
    float GhostHP[2] = {100.0f, 100.0f};
    float AnnounceAge = 0.0f;
    float LastHudTime = 0.0f;
    FString LastAnnounce;
    void EnsureFont();
};
