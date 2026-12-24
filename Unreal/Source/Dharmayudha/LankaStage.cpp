#include "LankaMode.h"

#include "Components/DirectionalLightComponent.h"
#include "Components/ExponentialHeightFogComponent.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Components/PointLightComponent.h"
#include "Components/SkyLightComponent.h"
#include "Engine/DirectionalLight.h"
#include "Engine/ExponentialHeightFog.h"
#include "Engine/PointLight.h"
#include "Engine/PostProcessVolume.h"
#include "Engine/SkyLight.h"
#include "Components/SkyAtmosphereComponent.h"
#include "Engine/StaticMesh.h"
#include "Misc/Paths.h"
#include "NiagaraFunctionLibrary.h"
#include "NiagaraSystem.h"

using namespace Duel;

namespace
{
UMaterialInterface* StageMaterial(const TCHAR* Name)
{
    const FString Path = FString::Printf(TEXT("/Game/Lanka/Materials/%s.%s"), Name, Name);
    return LoadObject<UMaterialInterface>(nullptr, *Path);
}

UInstancedStaticMeshComponent* Instances(AActor* Owner, const TCHAR* ObjectName, const TCHAR* Shape, const TCHAR* Material)
{
    auto* Mesh = NewObject<UInstancedStaticMeshComponent>(Owner, FName(ObjectName));
    const FString Path = FString::Printf(TEXT("/Engine/BasicShapes/%s.%s"), Shape, Shape);
    Mesh->SetStaticMesh(LoadObject<UStaticMesh>(nullptr, *Path));
    Mesh->SetMaterial(0, StageMaterial(Material));
    Mesh->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    Mesh->RegisterComponent();
    return Mesh;
}

void Place(UInstancedStaticMeshComponent* Mesh, const FVector& Position, const FVector& Scale, float Yaw = 0, float Roll = 0)
{
    Mesh->AddInstance(FTransform(FRotator(0, Yaw, Roll), Position, Scale), true);
}

void Beam(UInstancedStaticMeshComponent* Mesh, const FVector& A, const FVector& B, float Width)
{
    const FVector Direction = B - A;
    Mesh->AddInstance(FTransform(Direction.Rotation(), (A + B) * 0.5, FVector(Direction.Size() / 100.0, Width, Width)), true);
}
}

void ALankaMode::CreateStage()
{
    AActor* Architecture = GetWorld()->SpawnActor<AActor>();
    auto* Floor = Instances(Architecture, TEXT("Courtyard"), TEXT("Plane"), TEXT("Courtyard"));
    auto* Stone = Instances(Architecture, TEXT("Masonry"), TEXT("Cube"), TEXT("Basalt"));
    auto* Trim = Instances(Architecture, TEXT("CarvedStone"), TEXT("Cube"), TEXT("Sandstone"));
    auto* Brass = Instances(Architecture, TEXT("Gilding"), TEXT("Cube"), TEXT("Gold"));
    auto* Dark = Instances(Architecture, TEXT("ShadowedRecesses"), TEXT("Cube"), TEXT("Obsidian"));
    auto* Columns = Instances(Architecture, TEXT("Columns"), TEXT("Cylinder"), TEXT("Sandstone"));
    auto* Rubble = Instances(Architecture, TEXT("Rubble"), TEXT("Cube"), TEXT("Basalt"));
    auto* Peaks = Instances(Architecture, TEXT("Mountains"), TEXT("Cone"), TEXT("Basalt"));
    auto* Braziers = Instances(Architecture, TEXT("Braziers"), TEXT("Cone"), TEXT("Gold"));
    auto* Coals = Instances(Architecture, TEXT("Coals"), TEXT("Sphere"), TEXT("Ember"));
    Place(Floor, FVector(0, 0, -0.8), FVector(30, 16, 1));
    Place(Stone, FVector(0, 535, 30), FVector(27, 1.8, 0.58));
    Place(Trim, FVector(0, 515, 66), FVector(27, 1.55, 0.16));
    Place(Brass, FVector(0, 450, 64), FVector(26, 0.04, 0.05));

    FRandomStream Shape(14621);
    // Recessed gate and stepped tower at the far end of the palace courtyard.
    Place(Dark, FVector(0, 1060, 210), FVector(5.4, 1.6, 4.2));
    for (int32 Side : {-1, 1})
    {
        Place(Stone, FVector(Side * 392, 1030, 230), FVector(2.3, 2.5, 4.65));
        Place(Trim, FVector(Side * 284, 905, 230), FVector(0.2, 0.26, 4.5));
        Place(Brass, FVector(Side * 244, 911, 215), FVector(0.08, 0.1, 4.18));
        for (int32 Panel = 1; Panel <= 8; ++Panel)
        {
            Place(Trim, FVector(Side * (40 + Panel * 25), 948, 195), FVector(0.1, 0.1, 3.75));
        }
        for (int32 Bay = 0; Bay < 6; ++Bay)
        {
            const double X = Side * (520 + Bay * 215);
            Place(Stone, FVector(X + Side * 105, 1080, 112), FVector(2.18, 1.4, 2.2));
            Place(Stone, FVector(X + Side * 105, 1080, 357), FVector(2.18, 1.4, 0.75));
            Place(Dark, FVector(X + Side * 107, 1090, 264), FVector(2.08, 0.24, 1.2));
            Place(Columns, FVector(X, 905, 209), FVector(0.48, 0.48, 3.52));
            Place(Trim, FVector(X, 905, 48), FVector(0.85, 0.85, 0.31));
            Place(Trim, FVector(X, 905, 374), FVector(0.82, 0.74, 0.32));
            for (int32 Course = 0; Course < 5; ++Course)
            {
                Place(Trim, FVector(X + Side * 105, 1007, 26 + Course * 42), FVector(2.1, 0.08, 0.055));
            }
        }
    }
    for (int32 Tier = 0; Tier < 8; ++Tier)
    {
        const double Z = 428 + Tier * 65;
        const double Width = 10.4 - Tier * 1.11;
        Place(Stone, FVector(0, 1020, Z), FVector(Width, 3.1 - Tier * 0.28, 0.62));
        Place(Trim, FVector(0, 990, Z + 36), FVector(Width + 0.34, 3.24 - Tier * 0.28, 0.18));
        Place(Brass, FVector(0, 827 + Tier * 14, Z + 45), FVector(Width + 0.41, 0.1, 0.05));
        for (int32 Cap = -3; Cap <= 3; ++Cap)
        {
            Place(Dark, FVector(Cap * Width * 11, 846 + Tier * 14, Z + 15), FVector(0.27, 0.1, 0.28), 0, 0);
            Place(Columns, FVector(Cap * Width * 12, 836 + Tier * 14, Z + 15), FVector(0.11, 0.11, 0.5));
        }
    }
    for (int32 Index = 0; Index < 31; ++Index)
    {
        const float X = -4700 + Index * 330 + Shape.FRandRange(-140, 140);
        const float Y = Shape.FRandRange(1900, 4500);
        Place(Peaks, FVector(X, Y, -105), FVector(7 + Shape.FRandRange(0, 7), 7, Shape.FRandRange(7, 20)),
              Shape.FRandRange(0, 360), Shape.FRandRange(-20, 20));
    }
    for (int32 Index = 0; Index < 94; ++Index)
    {
        const FVector P(Shape.FRandRange(-1550, 1550), Shape.FRandRange(345, 675), Shape.FRandRange(2, 27));
        const float Size = Shape.FRandRange(0.11, 0.47);
        Place(Rubble, P, FVector(Size, Size * 0.6, Size * 0.62), Shape.FRandRange(0, 360), Shape.FRandRange(-35, 35));
    }
    for (int32 Edge : {-1, 1})
    {
        Place(Trim, FVector(Edge * 715, 0, 4), FVector(0.44, 6.6, 0.09));
        Place(Brass, FVector(Edge * 692, 0, 10), FVector(0.04, 5.5, 0.035));
        for (int32 Offset : {520, 995})
        {
            const FVector P(Edge * Offset, 348, 0);
            Place(Columns, P + FVector(0, 0, 48), FVector(0.45, 0.45, 0.96));
            Place(Trim, P + FVector(0, 0, 9), FVector(0.72, 0.72, 0.18));
            Place(Braziers, P + FVector(0, 0, 105), FVector(0.67, 0.67, 0.46), 0, 180);
            Place(Coals, P + FVector(0, 0, 116), FVector(0.38, 0.38, 0.16));
            auto* Light = GetWorld()->SpawnActor<APointLight>(P + FVector(0, 0, 154), FRotator::ZeroRotator);
            auto* Component = CastChecked<UPointLightComponent>(Light->GetLightComponent());
            Component->SetMobility(EComponentMobility::Movable);
            Component->SetLightColor(FLinearColor(1.0, 0.24, 0.043));
            Component->SetIntensity(4300);
            Component->SetAttenuationRadius(420);
            Component->SetCastShadows(false);
        }
    }

    auto* Sun = GetWorld()->SpawnActor<ADirectionalLight>(FVector::ZeroVector, FRotator(-21, -119, 0));
    auto* SunLight = CastChecked<UDirectionalLightComponent>(Sun->GetLightComponent());
    SunLight->SetMobility(EComponentMobility::Movable);
    SunLight->SetAtmosphereSunLight(true);
    SunLight->SetLightColor(FLinearColor(1, 0.68, 0.46));
    SunLight->SetIntensity(6.8f);
    SunLight->SetCastShadows(true);
    auto* Fill = GetWorld()->SpawnActor<ADirectionalLight>(FVector::ZeroVector, FRotator(-33, 68, 0));
    Fill->GetLightComponent()->SetMobility(EComponentMobility::Movable);
    Fill->GetLightComponent()->SetLightColor(FLinearColor(0.48, 0.66, 1));
    Fill->GetLightComponent()->SetIntensity(3.6f);
    Fill->GetLightComponent()->SetCastShadows(false);
    GetWorld()->SpawnActor<ASkyAtmosphere>();
    auto* Sky = GetWorld()->SpawnActor<ASkyLight>();
    Sky->GetLightComponent()->SetMobility(EComponentMobility::Movable);
    Sky->GetLightComponent()->SetIntensity(0.35f);
    Sky->GetLightComponent()->SetRealTimeCaptureEnabled(true);
    auto* Fog = GetWorld()->SpawnActor<AExponentialHeightFog>(FVector(0, 0, 40), FRotator::ZeroRotator);
    Fog->GetComponent()->SetFogDensity(0.034f);
    Fog->GetComponent()->SetFogHeightFalloff(0.42f);
    Fog->GetComponent()->SetFogInscatteringColor(FLinearColor(0.23, 0.106, 0.089));
    auto* Grade = GetWorld()->SpawnActor<APostProcessVolume>();
    Grade->bUnbound = true;
    Grade->Settings.bOverride_AutoExposureMethod = true;
    Grade->Settings.AutoExposureMethod = EAutoExposureMethod::AEM_Manual;
    Grade->Settings.bOverride_AutoExposureBias = true;
    Grade->Settings.AutoExposureBias = 0.15f;
    Grade->Settings.bOverride_AutoExposureApplyPhysicalCameraExposure = true;
    Grade->Settings.AutoExposureApplyPhysicalCameraExposure = false;
    Grade->Settings.bOverride_BloomIntensity = true;
    Grade->Settings.BloomIntensity = 0.38f;
    Grade->Settings.bOverride_VignetteIntensity = true;
    Grade->Settings.VignetteIntensity = 0.33f;
    Grade->Settings.bOverride_FilmGrainIntensity = true;
    Grade->Settings.FilmGrainIntensity = 0.11f;

    AActor* VFX = GetWorld()->SpawnActor<AActor>();
    Fire = Instances(VFX, TEXT("FireFX"), TEXT("Cube"), TEXT("Ember"));
    Water = Instances(VFX, TEXT("WaterFX"), TEXT("Cube"), TEXT("Water"));
    Sparks = Instances(VFX, TEXT("HeatFX"), TEXT("Sphere"), TEXT("Ember"));
    for (auto* Effect : {Fire.Get(), Water.Get(), Sparks.Get()})
    {
        Effect->SetCastShadow(false);
        Effect->SetReceivesDecals(false);
    }
    Dust = LoadObject<UNiagaraSystem>(nullptr, TEXT("/Game/Lanka/Effects/ImpactDust.ImpactDust"));
}

void ALankaMode::Impact(const Contact& Event)
{
    const bool Guarded = Event.Outcome == Result::Guard || Event.Outcome == Result::Escape;
    const bool Heavy = Data(Event.Which).Damage >= 18 && !Guarded;
    Shake = Heavy ? 10.0f : 3.5f;
    FlashSeconds = 0.5f;
    switch (Event.Outcome)
    {
    case Result::Guard: Feedback = TEXT("GUARD"); break;
    case Result::Escape: Feedback = TEXT("THROW BREAK"); break;
    case Result::Counter: Feedback = TEXT("COUNTER"); break;
    case Result::Wall: Feedback = TEXT("WALL HIT"); break;
    default:
        const int32 Chain = Battle.Units[Event.Owner].Chain;
        Feedback = Chain > 1 ? FString::Printf(TEXT("%d HITS"), Chain) : FString();
        break;
    }
    if (Dust && Quality > 0 && (Heavy || Data(Event.Which).Level == Height::Low))
    {
        UNiagaraFunctionLibrary::SpawnSystemAtLocation(this, Dust,
            FVector(Event.Position.X, Event.Position.Y + 22, 16), FRotator::ZeroRotator, FVector(0.8f),
            true, true, ENCPoolMethod::AutoRelease);
    }
    const int32 Count = (Heavy ? 20 : 11) + Quality * 5;
    const bool Blue = Guarded || Event.Which == Move::Varunastra;
    for (int32 Index = 0; Index < Count && Particles.Num() < 180; ++Index)
    {
        const FVector Velocity(Effects.FRandRange(-390, 390), Effects.FRandRange(-115, 115), Effects.FRandRange(-220, 310));
        Particles.Add({FVector(Event.Position.X, Event.Position.Y, Event.Position.Z), Velocity, 0, static_cast<float>(Effects.FRandRange(0.11, 0.29)),
                       static_cast<float>(Effects.FRandRange(0.012, 0.037)), Blue});
    }
    if (Capture && !CapturedAction && Battle.State == Phase::Fight && Heavy)
    {
        CapturedAction = true;
        Snap(TEXT("Combat"));
    }
}

void ALankaMode::UpdateEffects(float DeltaSeconds)
{
    Fire->ClearInstances();
    Water->ClearInstances();
    Sparks->ClearInstances();
    const float Dt = FMath::Min(DeltaSeconds, 0.05f);
    for (int32 Index = Particles.Num() - 1; Index >= 0; --Index)
    {
        Particle& P = Particles[Index];
        P.Age += Dt;
        if (P.Age >= P.Life) { Particles.RemoveAtSwap(Index); continue; }
        P.Position += P.Velocity * Dt;
        P.Velocity.Z -= 130 * Dt;
        const float Size = P.Size * (1 - P.Age / P.Life);
        Beam(P.Blue ? Water.Get() : Fire.Get(), P.Position, P.Position + P.Velocity * (0.035f + Size), Size);
    }
    for (const Shot& Projectile : Battle.Shots)
    {
        auto* Trail = Projectile.Which == Move::Varunastra ? Water.Get() : Fire.Get();
        const float Size = Projectile.Which == Move::Brahmastra ? 0.055f : 0.022f;
        const FVector Tip(Projectile.Tip.X, Projectile.Tip.Y, Projectile.Tip.Z);
        Beam(Trail, Tip - FVector(Projectile.Direction * 102, 0, 0), Tip, Size);
        Place(Sparks, Tip, FVector(Size * 2.8f));
    }
    // The telegraph remains visible on all quality tiers so that the startup can be read.
    for (int32 Index = 0; Index < 2; ++Index)
    {
        const Fighter& Unit = Battle.Units[Index];
        if (Unit.Current < Move::Chandrahasa || Unit.Frame < Data(Unit.Current).Startup - 2 ||
            Unit.Frame > Data(Unit.Current).Startup + Data(Unit.Current).Active + 6) { continue; }
        const bool Ultimate = Unit.Current == Move::Nightfall;
        const float Reach = FMath::Min(330.0f, Data(Unit.Current).Reach);
        const FVector Origin(Unit.Position.X, Unit.Position.Y, Unit.Position.Z);
        FVector Previous = Origin + FVector(0, -13, 259);
        for (int32 Segment = 1; Segment <= 14; ++Segment)
        {
            const double T = Segment / 14.0;
            const FVector ArcPoint = Origin + FVector(Unit.Facing * Reach * T, -13, 259 - 233 * T * T);
            Beam(Fire, Previous, ArcPoint, (Ultimate ? 0.082f : 0.043f) * static_cast<float>(T));
            Previous = ArcPoint;
        }
    }
    if (Quality > 0)
    {
        for (int32 Index = 0; Index < 16 + Quality * 12; ++Index)
        {
            const double T = GetWorld()->GetTimeSeconds() * (22 + Index % 7) + Index * 67;
            const double Z = FMath::Fmod(T, 285.0);
            const double X = (Index * 79 % 1550) - 775 + FMath::Sin(T * 0.028) * 22;
            Place(Sparks, FVector(X, 285 + Index % 4 * 31, 36 + Z), FVector(0.012, 0.012, 0.019));
        }
    }
}
