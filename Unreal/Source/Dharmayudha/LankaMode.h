#pragma once

#include "CoreMinimal.h"
#include "Duel.h"
#include "GameFramework/GameModeBase.h"
#include "GameFramework/HUD.h"
#include "GameFramework/PlayerController.h"
#include "LankaMode.generated.h"

class ACameraActor;
class USkeletalMeshComponent;
class UAnimSequence;
class UInstancedStaticMeshComponent;
class UMaterialInterface;
class UNiagaraSystem;
class ULevelSequencePlayer;

UCLASS()
class ALankaMode : public AGameModeBase
{
    GENERATED_BODY()

public:
    ALankaMode();
    virtual void BeginPlay() override;
    virtual void Tick(float DeltaSeconds) override;

    Duel::Match Battle;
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
    void CreateFighters();
    void Present(float DeltaSeconds);
    void StepSimulation();
    void Impact(const Duel::Contact& Event);
    void UpdateEffects(float DeltaSeconds);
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
    TObjectPtr<UNiagaraSystem> Dust;
    UPROPERTY()
    TObjectPtr<ULevelSequencePlayer> UltimateSequence;
    struct Particle { FVector Position, Velocity; float Age, Life, Size; bool Blue; };
    TArray<Particle> Particles;
    FRandomStream Effects{1776};
    TArray<float> FrameTimes;
    FKey Keyboard[12], Gamepad[12];
    Duel::Move Pending = Duel::Move::None;
    double Accumulator = 0;
    float Shake = 0;
    uint64 PeakRAM = 0, PeakVRAM = 0;
    int32 Matches = 0, FrameIndex = 0, SpikeCount = 0;
    float MaxSpikeMs = 0.0f;
    bool InUltimate = false;
    bool Benchmark = false, Capture = false, CaptureAll = false, CaptureDone = false;
    int32 CaptureStep = 0, CaptureHold = 0;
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
};