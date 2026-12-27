#include "LankaMode.h"

#include "Camera/CameraActor.h"
#include "Components/DirectionalLightComponent.h"
#include "Components/ExponentialHeightFogComponent.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Components/PointLightComponent.h"
#include "Components/SkyAtmosphereComponent.h"
#include "Components/SkyLightComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Components/SkeletalMeshComponent.h"
#include "Engine/DirectionalLight.h"
#include "Engine/ExponentialHeightFog.h"
#include "Engine/PointLight.h"
#include "Engine/PostProcessVolume.h"
#include "Engine/SkyLight.h"
#include "Engine/StaticMesh.h"
#include "Engine/World.h"
#include "Materials/MaterialInterface.h"
#include "Misc/Paths.h"
#include "NiagaraFunctionLibrary.h"
#include "NiagaraSystem.h"

using namespace Duel;

namespace
{
constexpr int32 Aura[] = {0,2,0,2,1,1};
const FLinearColor Radiance[] = {FLinearColor(1.f,.43f,.085f), FLinearColor(.055f,.51f,1.f), FLinearColor(1.f,.095f,.025f)};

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
    Mesh->SetMobility(EComponentMobility::Movable);
    Mesh->RegisterComponent();
    return Mesh;
}

void Place(UInstancedStaticMeshComponent* Mesh, const FVector& Position, const FVector& Scale, float Yaw = 0, float Roll = 0)
{
    Mesh->AddInstance(FTransform(FRotator(0, Yaw, Roll), Position, Scale), true);
}

void Ball(UInstancedStaticMeshComponent* Mesh, double X, double Y, double Z, double Diameter)
{
    Place(Mesh, FVector(X, Y, Z), FVector(Diameter / 100.0));
}

void Beam(UInstancedStaticMeshComponent* Mesh, const FVector& A, const FVector& B, float Width)
{
    const FVector Direction = B - A;
    Mesh->AddInstance(FTransform(Direction.Rotation(), (A + B) * 0.5, FVector(Direction.Size() / 100.0, Width, Width)), true);
}

// A broken, tapered perimeter keeps feet and impact poses visible.
void ShockFront(UInstancedStaticMeshComponent* Mesh, const FVector& Centre, double Radius, float Width, double Phase)
{
    TArray<FTransform> Segments;
    Segments.Reserve(56);
    for (int32 I = 0; I < 64; ++I)
    {
        if (I % 16 >= 14) { continue; }
        const double A = Phase + I * PI / 32.0;
        const double B = A + PI / 32.0;
        const FVector Start = Centre + FVector(FMath::Cos(A), FMath::Sin(A), 0) * Radius;
        const FVector End = Centre + FVector(FMath::Cos(B), FMath::Sin(B), 0) * Radius;
        const FVector Delta = End-Start;
        const float Thickness = Width*(1.f-(I%16)/16.f);
        Segments.Emplace(Delta.Rotation(),(Start+End)*.5,FVector(Delta.Size()/100.,Thickness,Thickness));
    }
    Mesh->AddInstances(Segments,false,true,false);
}

// Artist-authored modules use centimetres and retain their common Blender origin.
UInstancedStaticMeshComponent* TerraceModule(AActor* Owner, const TCHAR* Name, const TCHAR* Finish)
{
    const FString Path = FString::Printf(TEXT("/Game/Lanka/Terrace/%s.%s"), Name, Name);
    auto* Mesh = NewObject<UInstancedStaticMeshComponent>(Owner, FName(Name));
    Mesh->SetStaticMesh(LoadObject<UStaticMesh>(nullptr, *Path));
    Mesh->SetMaterial(0, StageMaterial(Finish));
    Mesh->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    Mesh->SetMobility(EComponentMobility::Static);
    Mesh->RegisterComponent();
    return Mesh;
}
}

void ALankaMode::EquipNative(int32 Slot, USkeletalMeshComponent* Body)
{
    HasEdge[Slot]=false;
    const int32 Hero=Battle.Units[Slot].Hero;
    // Override only the local component. Shared Fab materials and source meshes stay intact.
    const auto Names=Body->GetMaterialSlotNames();
    for (int32 I=0; I<Names.Num(); ++I)
    {
        const FString Label=Names[I].ToString();
        if (Label.Contains(TEXT("_Weapon")) || Label.Contains(TEXT("SwordShield")) ||
            (Hero==Kumbhakarna && Label.Contains(TEXT("Steel_Shield"))))
        {
            Body->SetMaterial(I,StageMaterial(TEXT("HiddenGear")));
        }
    }
    if (Hero==Rama)
    {
        for (FName Bone : {FName(TEXT("sword_bottom")), FName(TEXT("shield_inner")), FName(TEXT("shield_outer"))})
        {
            Body->HideBoneByName(Bone,EPhysBodyOp::PBO_None);
        }
    }
}

void ALankaMode::DrawDivineGear(float Time)
{
    for (auto& Mesh : Relics) { Mesh->ClearInstances(); }
    for (auto& Mesh : Elements) { Mesh->ClearInstances(); }
    for (int32 I=0; I<2; ++I)
    {
        auto* Body=Rig[I].Get();
        if (!Body) { continue; }
        const Fighter& U=Battle.Units[I];
        const FVector Center=Body->GetComponentLocation();
        const double Side=U.Facing;
        const FVector Aim(Side,0,0);
        const bool Attacking=U.Current!=Move::None;
        const bool Ultimate=IsUltimate(U.Current);
        const float T=Attacking ? U.Frame/float(FMath::Max(1,U.Timing().Startup)) : 0.f;
        if (U.BindFrames)
        {
            for (int32 Strand=0; Strand<2; ++Strand)
            {
                FVector Last=Center;
                for (int32 J=0; J<=84; ++J)
                {
                    const double A=Time*4.+J*.23+Strand*PI;
                    const FVector P=Center+FVector(51.*FMath::Cos(A),38.*FMath::Sin(A),18.+J*1.67);
                    if (J) { Beam(Elements[1],Last,P,.024f+.009f*FMath::Sin(A)); }
                    Last=P;
                }
                Ball(Elements[1],Last.X,Last.Y,Last.Z,7.);
            }
        }
        if (U.Hero==Ravana && Ultimate && T>.6f && T<1.45f)
                {
                    for (int32 K=0; K<3; ++K)
                    {
                        FVector Last;
                        for (int32 J=0; J<=38; ++J)
                        {
                            const double A=(J-19)*.067;
                            const double R=100+K*8+126*(T-.6);
                            const FVector P=Center+FVector(Side*R*FMath::Cos(A),-16+K*7,113+93*FMath::Sin(A));
                            if (J) { Beam(Elements[K==1 ? 4 : 3],Last,P,.036f*(1.f-FMath::Abs(J-19)/20.f)); }
                            Last=P;
                        }
                    }
                }
        if (Body->GetFName()!=TEXT("NativeFighter")) { continue; }
        const auto Palm=[&](bool Left)
        {
            const FName HandBone(Left ? TEXT("hand_l") : TEXT("hand_r"));
            const FName Finger(Left ? TEXT("middle_01_l") : TEXT("middle_01_r"));
            return Body->DoesSocketExist(Finger) ? FMath::Lerp(Body->GetSocketLocation(HandBone),Body->GetSocketLocation(Finger),.76) :
                Body->GetSocketLocation(HandBone);
        };
        const FVector Grip=Palm(U.Style().Archer);
        const FVector Right=Palm(false);
        if (U.Style().Archer)
        {
            const bool Drawing=Attacking && U.Timing().Reach==0;
            const float Size=U.Hero==Lakshmana ? .77f : U.Hero==Meghnad ? .84f : .92f;
            const float Tilt=Drawing ? 0.f : 22.f;
            const FRotator Angle(Tilt,Side>0 ? 0.f : 180.f,0);
            const FTransform Bow(Angle,Grip,FVector(Size));
            Relics[0]->AddInstance(Bow,true);
            const FVector Brace=Bow.TransformPosition(FVector(-18.2,0,0));
            const float Draw=Drawing ? T<1.f ? FMath::SmoothStep(.04f,.78f,T) :
                .07f*FMath::Sin((T-1.f)*74.f)*FMath::Exp(-14.f*(T-1.f)) : 0.f;
            const FVector Nock=FMath::Lerp(Brace,Right,Draw);
            for (double Z : {-87.5,87.5})
            {
                Beam(Elements[0],Bow.TransformPosition(FVector(-18.2,0,Z)),Nock,.0038f);
            }
            if (Drawing && T<1.f)
            {
                const FVector Dir=(Grip-Nock).GetSafeNormal();
                const FVector Head=Nock+Dir*94;
                Relics[1]->AddInstance(FTransform(Dir.Rotation(),Head),true);
                if (Ultimate) { Beam(Elements[U.Hero==Meghnad ? 1 : U.Hero==Lakshmana ? 2 : 5],Nock,Head,.009f); }
            }
            if (U.Hero==Meghnad && Ultimate && T<1.)
            {
                for (int32 J=0; J<2; ++J)
                {
                    FVector Last=Center;
                    for (int32 K=0; K<=48; ++K)
                    {
                        const double A=Time*6+K*.24+J*PI;
                        const FVector P=Center+FVector(62*FMath::Cos(A),46*FMath::Sin(A),K*4.);
                        if (K) { Beam(Elements[J ? 1 : 4],Last,P,.017f); }
                        Last=P;
                    }
                }
            }
        }
        else
        {
            const bool Giant=U.Hero==Kumbhakarna;
            const bool King=U.Hero==Ravana;
            const int32 Tool=Giant ? 3 : King ? 4 : 2;
            const double Size=Giant ? 1.18 : King ? 1.08 : 1.;
            const FVector Finger=Body->GetSocketLocation(TEXT("index_01_r"))-Body->GetSocketLocation(TEXT("pinky_01_r"));
            FVector Axis=Finger.SizeSquared()>1. ? Finger.GetSafeNormal() : FVector::UpVector;
            if (!Attacking && !U.Stun) { Axis=(FVector::UpVector*.86+Aim*.45).GetSafeNormal(); }
            if (Ultimate)
            {
                const double Stroke=King && T<.66 ? FMath::Fmod(T*3.,1.) : FMath::SmoothStep(.62,1.06,double(T));
                const double Angle=Giant ? FMath::Lerp(.65,-.34,Stroke) : 1.32-Stroke*1.94;
                Axis=FVector(Side*FMath::Cos(Angle),.06,FMath::Sin(Angle)).GetSafeNormal();
            }
            if (Giant && !Attacking) { Axis=FVector(.88*Side,0,.48); }
            const FTransform Pose(FRotationMatrix::MakeFromZY(Axis,FVector(0,Side,0)).ToQuat(),Right,FVector(Size));
            Relics[Tool]->AddInstance(Pose,true);
            const FVector Tip=Pose.TransformPosition(FVector(King ? 31 : 0,0,Giant ? 179 : King ? 125 : 96));
            if (HasEdge[I] && Attacking && FVector::DistSquared(LastEdge[I],Tip)<220.*220.)
            {
                for (int32 N=0; N<4; ++N)
                {
                    const double F=1.-N*.087;
                    Beam(King ? Elements[3].Get() : Elements[5].Get(),FMath::Lerp(Right,LastEdge[I],F),FMath::Lerp(Right,Tip,F),.014f-N*.002f);
                }
            }
            LastEdge[I]=Tip;
            HasEdge[I]=Attacking;
            if (Giant && Ultimate && T>.87 && T<1.65)
            {
                const FVector Strike(Center.X+Side*128,Center.Y,3.);
                for(int32 J=0; J<9; ++J)
                {
                    FVector Last=Strike;
                    const double A=J*2.4;
                    for(int32 K=1; K<6; ++K)
                    {
                        const double Radius=K*34.*FMath::Clamp((T-.87)*4.,0.,1.);
                        const double B=A+.09*FMath::Sin(J*8.+K*5.);
                        const FVector P=Strike+FVector(Radius*FMath::Cos(B),Radius*FMath::Sin(B),0);
                        Beam(Elements[3],Last,P,.018f*(6-K)/5.f);
                        Last=P;
                    }
                }
            }
            if (King)
            {
                const FVector Head=Body->GetSocketLocation(TEXT("head"));
                const FRotator Face(0,-Side*148.,0);
                for (int32 J=0; J<9; ++J)
                {
                    const float Reaction=Ultimate ? FMath::Sin(T*8.f-J*.55f)*7.f : 0.f;
                    Relics[5+J]->AddInstance(FTransform(FRotator(Reaction,Face.Yaw+Reaction,0),
                        Head+FVector(0,8,4+Reaction*.47),FVector(1.18)),true);
                }

            }
            else if (Ultimate && !Giant)
            {
                for (int32 K=0; K<3; ++K)
                {
                    FVector Last;
                    for (int32 J=0; J<=42; ++J)
                    {
                        const double A=Time*9.+K*2.094+J*.168;
                        const double R=52.+J*1.42;
                        const FVector P=FVector(Center.X,Center.Y,0)+FVector(R*FMath::Cos(A),R*FMath::Sin(A),6.+J*(Center.Z+118.)/42.);
                        if (J) { Beam(Elements[5],Last,P,.012f); }
                        Last=P;
                    }
                }
            }
        }

    }
}

void ALankaMode::CreateStage()
{
    AActor* Architecture = GetWorld()->SpawnActor<AActor>();
    auto* Floor = TerraceModule(Architecture, TEXT("TerraceSlab"), TEXT("RainSlate"));
    auto* Railing = TerraceModule(Architecture, TEXT("LionCourtRail"), TEXT("CarvedBasalt"));
    auto* Jali = TerraceModule(Architecture, TEXT("LotusJali"), TEXT("BurnishedBrass"));
    auto* Inlay = TerraceModule(Architecture, TEXT("SuryaInlay"), TEXT("BurnishedBrass"));
    Inlay->SetCastShadow(false);
    Jali->SetCastShadow(false);
    // Keep the near edge clear of the match camera and the playable lane.
    for (int32 Row = -7; Row <= 2; ++Row)
    {
        for (int32 Tile = -9; Tile <= 9; ++Tile)
        {
            const int32 Turn = (Tile * 17 + Row * 7 + Tile * Row) & 3;
            Place(Floor, FVector(Tile * 150, Row * 150, 0), FVector::OneVector, 90.f * Turn);
        }
    }
    Place(Inlay, FVector::ZeroVector, FVector::OneVector);
    // A recessed colonnade frames the original processional stair and keeps the
    // centre of the terrace unobstructed at the widest fighting camera angle.
    auto Colonnade = [&](const TCHAR* Name, int32 Bays, double Offset, double Step, double Depth, double Height)
    {
        const FString Path = FString::Printf(TEXT("/Game/Lanka/Production/%s/StaticMeshes/%s.%s"), Name, Name, Name);
        UStaticMesh* Asset = LoadObject<UStaticMesh>(nullptr, *Path);
        if (!Asset) { return; }
        auto* Module = NewObject<UInstancedStaticMeshComponent>(Architecture, FName(Name));
        Module->SetStaticMesh(Asset);
        Module->SetCollisionEnabled(ECollisionEnabled::NoCollision);
        Module->SetMobility(EComponentMobility::Static);
        Module->SetCastShadow(false);
        Module->RegisterComponent();
        const FBox Bounds = Asset->GetBoundingBox();
        const double Scale = Height / FMath::Max(1., Bounds.GetSize().Z);
        for (int32 Side : {-1, 1})
        {
            for (int32 Bay = 0; Bay < Bays; ++Bay)
            {
                Place(Module, FVector(Side * (Offset + Step * Bay), Depth, -Bounds.Min.Z * Scale), FVector(Scale), 180);
            }
        }
    };
    Colonnade(TEXT("Gaja"), 2, 520, 510, 486, 455);
    Colonnade(TEXT("Vimana"), 2, 775, 510, 560, 412);
    Colonnade(TEXT("Jali"), 4, 641, 255, 466, 136);
    for (int32 Bay = -11; Bay <= 11; ++Bay)
    {
        if (FMath::Abs(Bay) < 4) { continue; }
        const FVector Base(Bay * 120, 350, 0);
        Place(Railing, Base, FVector::OneVector);
        Place(Jali, Base, FVector::OneVector);
    }

    for (int32 Side : {-1, 1})
    {
        for (int32 Bay = 0; Bay < 11; ++Bay)
        {
            const FVector Base(Side * 1360, 290 - Bay * 120, 0);
            Place(Railing, Base, FVector::OneVector, -90.f * Side);
            Place(Jali, Base, FVector::OneVector, -90.f * Side);
        }
    }

    // --- Painted Lanka cyclorama attached to the camera (engine module updates its size per FOV). ---
    if (Camera)
    {
        Matte = NewObject<UStaticMeshComponent>(Camera, TEXT("LankaMatte"));
        Matte->SetupAttachment(Camera->GetRootComponent());
        Matte->SetStaticMesh(LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Plane.Plane")));
        Matte->SetMaterial(0, StageMaterial(TEXT("RoyalCourtSkyline")));
        Matte->SetRelativeLocation(FVector(6000, 0, 0));
        // The engine plane's UVs run top-to-bottom along local -Y, so local Y maps to world down
        // for the painting to stand upright in front of the camera.
        Matte->SetRelativeRotation(FRotationMatrix::MakeFromXY(FVector(0, 1, 0), FVector(0, 0, -1)).Rotator());
        Matte->SetCastShadow(false);
        Matte->SetCollisionEnabled(ECollisionEnabled::NoCollision);
        Matte->bReceivesDecals = false;
        Matte->RegisterComponent();
        UpdateMatte(52.0f);
    }

    // --- Golden-hour lighting: warm low sun from camera-right, cool sky fill, lantern glow. ---
    auto* Sun = GetWorld()->SpawnActor<ADirectionalLight>(FVector::ZeroVector, FRotator(-32, 62, 0));
    auto* SunLight = CastChecked<UDirectionalLightComponent>(Sun->GetLightComponent());
    SunLight->SetMobility(EComponentMobility::Movable);
    SunLight->SetAtmosphereSunLight(true);
    SunLight->SetLightColor(FLinearColor(1.0f, 0.64f, 0.36f));
    SunLight->SetIntensity(6.3f);
    SunLight->SetCastShadows(true);
    SunLight->SetDynamicShadowDistanceMovableLight(5000.0f);
    GetWorld()->SpawnActor<ASkyAtmosphere>();
    auto* Sky = GetWorld()->SpawnActor<ASkyLight>();
    Sky->GetLightComponent()->SetMobility(EComponentMobility::Movable);
    Sky->GetLightComponent()->SetIntensity(0.9f);
    Sky->GetLightComponent()->SetRealTimeCaptureEnabled(false);


    auto* Fog = GetWorld()->SpawnActor<AExponentialHeightFog>(FVector(0, 0, 40), FRotator::ZeroRotator);
    Fog->GetComponent()->SetFogDensity(0.008f);
    Fog->GetComponent()->SetFogHeightFalloff(0.25f);
    Fog->GetComponent()->SetFogInscatteringColor(FLinearColor(0.19f, 0.27f, 0.44f));
    Fog->GetComponent()->SetFogMaxOpacity(0.24f);
    Fog->GetComponent()->SetStartDistance(720.0f);

    auto* Grade = GetWorld()->SpawnActor<APostProcessVolume>();
    Grade->bUnbound = true;
    Grade->Settings.bOverride_AutoExposureMethod = true;
    Grade->Settings.AutoExposureMethod = EAutoExposureMethod::AEM_Manual;
    Grade->Settings.bOverride_AutoExposureBias = true;
    Grade->Settings.AutoExposureBias = -0.15f;
    Grade->Settings.bOverride_AutoExposureApplyPhysicalCameraExposure = true;
    Grade->Settings.AutoExposureApplyPhysicalCameraExposure = false;
    Grade->Settings.bOverride_ReflectionMethod = true;
    Grade->Settings.ReflectionMethod = EReflectionMethod::ScreenSpace;
    Grade->Settings.bOverride_ScreenSpaceReflectionIntensity = true;
    Grade->Settings.ScreenSpaceReflectionIntensity = 72.f;
    Grade->Settings.bOverride_ScreenSpaceReflectionQuality = true;
    Grade->Settings.ScreenSpaceReflectionQuality = 52.f;
    Grade->Settings.bOverride_ScreenSpaceReflectionMaxRoughness = true;
    Grade->Settings.ScreenSpaceReflectionMaxRoughness = .42f;
    Grade->Settings.bOverride_BloomIntensity = true;
    Grade->Settings.BloomIntensity = 0.39f;
    Grade->Settings.bOverride_VignetteIntensity = true;
    Grade->Settings.VignetteIntensity = 0.23f;
    Grade->Settings.bOverride_FilmGrainIntensity = true;
    Grade->Settings.FilmGrainIntensity = 0.012f;
    Grade->Settings.bOverride_ColorSaturation = true;
    Grade->Settings.ColorSaturation = FVector4(1.0, 0.98, 1.0, 1.0);
    Grade->Settings.bOverride_ColorContrast = true;
    Grade->Settings.ColorContrast = FVector4(1.06, 1.06, 1.06, 1.0);
    Grade->Settings.bOverride_ColorGain = true;
    Grade->Settings.ColorGain = FVector4(1.02, 1.0, 1.04, 1.0);
    Grade->Settings.bOverride_WhiteTemp = true;
    Grade->Settings.WhiteTemp = 6200.0f;
    Grade->Settings.bOverride_AmbientOcclusionIntensity = true;
    Grade->Settings.AmbientOcclusionIntensity = 0.6f;

    // Broad cool bounce across the fighting lane, independent of camera cuts.
    for (int32 Side : {-1, 1})
    {
        auto* Bounce = GetWorld()->SpawnActor<APointLight>(FVector(Side * 235, -230, 235), FRotator::ZeroRotator);
        auto* Fill = CastChecked<UPointLightComponent>(Bounce->GetLightComponent());
        Fill->SetMobility(EComponentMobility::Movable);
        Fill->SetLightColor(FLinearColor(0.73f, 0.83f, 1.0f));
        Fill->SetIntensity(16600.f);
        Fill->SetSpecularScale(.36f);
        Fill->SetSourceRadius(95.f);
        Fill->SetAttenuationRadius(855.f);
        Fill->SetCastShadows(false);
    }

    // The lower flight extends the painted palace into the world behind the duel.
    // Each tread is a reused bevelled terrace slab with a shallow, shadowed riser.
    for (int32 Step=0; Step<6; ++Step)
    {
        for (int32 Column=-2; Column<=2; ++Column)
        {
            Place(Floor,FVector(Column*120,395+Step*39,8+Step*9),FVector(.8,.265,1.16));
        }
    }
    auto* Mist=Instances(Architecture,TEXT("StairMist"),TEXT("Plane"),TEXT("StairMist"));
    auto* Smoke=Instances(Architecture,TEXT("AmberSmoke"),TEXT("Plane"),TEXT("AmberSmoke"));
    auto* Shafts=Instances(Architecture,TEXT("SunShaft"),TEXT("Plane"),TEXT("SunShaft"));
    for (auto* Layer : {Mist,Smoke,Shafts}) { Layer->SetCastShadow(false); Layer->SetReceivesDecals(false); }
    Place(Mist,FVector(0,348,49),FVector(11.,1.48,1),0,90);
    Place(Mist,FVector(0,645,159),FVector(15.,3.6,1),0,90);
    Place(Shafts,FVector(185,562,256),FVector(5.,6.,1),0,90);
    Place(Shafts,FVector(-166,523,290),FVector(2.1,5.,1),0,90);
    auto* Lamps = TerraceModule(Architecture, TEXT("Deepam"), TEXT("TempleBronze"));
    auto* Flames = Instances(Architecture, TEXT("LampFlames"), TEXT("Plane"), TEXT("LivingFlame"));
    Flames->SetCastShadow(false);
    Flames->SetReceivesDecals(false);
    for (int32 Side : {-1, 1})
    {
        for (int32 Bay = 0; Bay < 3; ++Bay)
        {
            const FVector Base(Side * (354 + 365 * Bay), 286, 0);
            Place(Lamps, Base, FVector::OneVector);
            for (int32 Layer = 0; Layer < 3; ++Layer)
            {
                const FVector Scale(0.82 - 0.08 * Layer, 0.94 - 0.11 * Layer, 1);
                Place(Flames, Base + FVector(0, 0, 109 + Scale.Y * 50), Scale, 60.f * Layer, 90.f);
            }
        }
        Place(Smoke,FVector(Side*353,300,254),FVector(1.95,3.05,1),0,90);
        // Smaller lamps along the landing read at a second depth behind the fighters.
        for (int32 Step : {1,5})
        {
            const FVector At(Side*258,395+Step*39,8+Step*9);
            Place(Lamps,At,FVector(.52));
            Place(Flames,At+FVector(0,0,79),FVector(.42,.48,1),0,90);
            Place(Smoke,At+FVector(0,0,139),FVector(1.06,1.67,1),0,90);
        }
        auto* Lamp = GetWorld()->SpawnActor<APointLight>(FVector(Side * 354, 286, 149), FRotator::ZeroRotator);
        LampLights[Side > 0] = Lamp;
        auto* Glow = CastChecked<UPointLightComponent>(Lamp->GetLightComponent());
        Glow->SetMobility(EComponentMobility::Movable);
        Glow->SetLightColor(FLinearColor(1.f, 0.31f, 0.055f));
        Glow->SetIntensity(4800.f);
        Glow->SetAttenuationRadius(400.f);
        Glow->SetSourceRadius(23.f);
        Glow->SetCastShadows(false);
    }

    // Warm reflected light from the stair landing separates silhouettes from stone.
    for (int32 Side : {-1, 1})
    {
        auto* Rim = GetWorld()->SpawnActor<APointLight>(FVector(Side * 170, 260, 215), FRotator::ZeroRotator);
        auto* Light = CastChecked<UPointLightComponent>(Rim->GetLightComponent());
        Light->SetMobility(EComponentMobility::Movable);
        Light->SetLightColor(Side < 0 ? FLinearColor(.28f,.56f,1.f) : FLinearColor(1.f,.52f,.22f));
        Light->SetIntensity(17500.f);
        Light->SetSpecularScale(.52f);
        Light->SetSourceRadius(36.f);
        Light->SetAttenuationRadius(575.f);
        Light->SetCastShadows(false);
    }

    // A single shadowless flash light drives ultimate release and impact bursts.
    FlashLight = GetWorld()->SpawnActor<APointLight>(FVector(0, 0, 200), FRotator::ZeroRotator);
    auto* FlashComponent = CastChecked<UPointLightComponent>(FlashLight->GetLightComponent());
    FlashComponent->SetMobility(EComponentMobility::Movable);
    FlashComponent->SetLightColor(FLinearColor(1.0f, 0.72f, 0.34f));
    FlashComponent->SetIntensity(0.0f);
    FlashComponent->SetAttenuationRadius(420.0f);
    FlashComponent->SetCastShadows(false);

    AActor* VFX = GetWorld()->SpawnActor<AActor>();
    const TCHAR* GearNames[]={TEXT("Kodanda"),TEXT("DivineArrow"),TEXT("Gada"),TEXT("Shula"),TEXT("Chandrahasa"),
        TEXT("Crest0"),TEXT("Crest1"),TEXT("Crest2"),TEXT("Crest3"),TEXT("Crest4"),TEXT("Crest5"),TEXT("Crest6"),TEXT("Crest7"),TEXT("Crest8")};
    auto* CrownFinish=StageMaterial(TEXT("CrownFinish"));
    for (const TCHAR* Label : {TEXT("SolarImpact"),TEXT("BladeImpact"),TEXT("GadaImpact"),
        TEXT("ShulaImpact"),TEXT("ThunderImpact"),TEXT("BindImpact")})
    {
        const FString Path=FString::Printf(TEXT("/Game/Lanka/Production/%s.%s"),Label,Label);
        DivineHits.Add(LoadObject<UNiagaraSystem>(nullptr,*Path));
    }
    for (const TCHAR* Name : GearNames)
    {
        auto* Part=NewObject<UInstancedStaticMeshComponent>(VFX,FName(Name));
        const FString Path=FString::Printf(TEXT("/Game/Lanka/Divine/%s.%s"),Name,Name);
        Part->SetStaticMesh(LoadObject<UStaticMesh>(nullptr,*Path));
        const int32 K=Relics.Num();
        Part->SetMaterial(0,K>=5 && CrownFinish ? CrownFinish : StageMaterial(K==3 || K==4 ? TEXT("ShulaSteel") : TEXT("BladeBronze")));
        Part->SetCollisionEnabled(ECollisionEnabled::NoCollision);
        Part->SetMobility(EComponentMobility::Movable);
        Part->SetCastShadow(K<5);
        Part->RegisterComponent();
        Relics.Add(Part);
    }
    for (const TCHAR* Finish : {TEXT("BowCord"),TEXT("SerpentEnergy"),TEXT("StormEnergy"),TEXT("WrathEnergy"),TEXT("ShadowEnergy"),TEXT("SpiritWind")})
    {
        auto* Part=Instances(VFX,Finish,TEXT("Cube"),Finish);
        Part->SetCastShadow(false);
        Elements.Add(Part);
    }
    const TCHAR* Tints[] = {TEXT("Solar"), TEXT("Moon"), TEXT("Crimson")};
    for (int32 I = 0; I < 3; ++I)
    {
        const FString GlowName = FString(Tints[I]) + TEXT("Veil");
        const FString SealName = FString(Tints[I]) + TEXT("Seal");
        Veils[I] = Instances(VFX,*GlowName,TEXT("Plane"),*GlowName);
        Seals[I] = Instances(VFX,*SealName,TEXT("Plane"),*SealName);
        const FString WakeName = FString(Tints[I]) + TEXT("Wake");
        const FString BurstName = FString(Tints[I]) + TEXT("Burst");
        Wakes[I] = Instances(VFX,*WakeName,TEXT("Plane"),*WakeName);
        Bursts[I] = Instances(VFX,*BurstName,TEXT("Plane"),*BurstName);
        Wakes[I]->SetCastShadow(false);
        Bursts[I]->SetCastShadow(false);
        Veils[I]->SetCastShadow(false);
        Seals[I]->SetCastShadow(false);
    }
    CinderFan=Instances(VFX,TEXT("CinderFan"),TEXT("Plane"),TEXT("CinderFan"));
    CinderFan->SetCastShadow(false);
    Fire = Instances(VFX, TEXT("FireFX"), TEXT("Cube"), TEXT("Ember"));
    Water = Instances(VFX, TEXT("WaterFX"), TEXT("Cube"), TEXT("Water"));
    // Gold streaks, motes and sparks use stretched spheres; the deep-orange "Flame"
    // material is reserved for fire so the two palettes do not wash into each other.
    Sparks = Instances(VFX, TEXT("GoldFX"), TEXT("Sphere"), TEXT("GoldFlare"));
    Core = Instances(VFX, TEXT("CoreFX"), TEXT("Sphere"), TEXT("FlameCore"));
    Ring = Instances(VFX, TEXT("RingFX"), TEXT("Cube"), TEXT("GoldFlare"));
    Orbs = Instances(VFX, TEXT("FlameOrbs"), TEXT("Sphere"), TEXT("Flame"));
    CoreOrbs = Instances(VFX, TEXT("CoreOrbs"), TEXT("Sphere"), TEXT("FlameCore"));
    for (auto* Effect : {Fire.Get(), Water.Get(), Sparks.Get(), Core.Get(), Ring.Get(), Orbs.Get(), CoreOrbs.Get()})
    {
        Effect->SetCastShadow(false);
        Effect->SetReceivesDecals(false);
    }
    Dust = LoadObject<UNiagaraSystem>(nullptr, TEXT("/Game/Lanka/Effects/ImpactDust.ImpactDust"));
    BladeImpact = LoadObject<UNiagaraSystem>(nullptr, TEXT("/Game/Lanka/Production/BladeImpact.BladeImpact"));
    CourtImpact = LoadObject<UNiagaraSystem>(nullptr, TEXT("/Game/Lanka/Production/CourtImpact.CourtImpact"));
    AstraImpact = LoadObject<UNiagaraSystem>(nullptr, TEXT("/Game/Lanka/Production/AstraImpact.AstraImpact"));
}

void ALankaMode::UpdateMatte(float Fov)
{
    if (!Matte) { return; }
    constexpr float Distance = 6000.0f;
    const float Width = 2.0f * Distance * FMath::Tan(FMath::DegreesToRadians(Fov * 0.5f));
    const float Height = Width * 9.0f / 16.0f;
    // The skyline tracks more slowly than the foreground. Overscan covers the
    // exposed edges even at the ends of the playable lane and in a close-up.
    const double Travel = FMath::Clamp(Camera->GetActorLocation().X / 750., -1., 1.);
    const double Push = FMath::Clamp((50. - Fov) / 25., 0., 1.);
    const double Scale = 1.065 + 0.09 * Push;
    Matte->SetRelativeLocation(FVector(Distance, Width * Travel * .029, Height * (.016 + Push * .024)));
    Matte->SetRelativeScale3D(FVector(Width * Scale / 100., Height * Scale / 100., 1.));
}

void ALankaMode::Impact(const Contact& Event)
{
    const bool Guarded = Event.Outcome == Result::Guard || Event.Outcome == Result::Escape;
    const bool Parried = Event.Outcome == Result::Parry;
    const bool Heavy = Data(Event.Which).Damage >= 18 && !Guarded && !Parried;
    const bool Ultimate = IsUltimate(Event.Which);
    Shake = Ultimate ? 9.0f : (Parried ? 4.5f : (Heavy ? 5.0f : 1.75f));
    FlashSeconds = 0.5f;
    switch (Event.Outcome)
    {
    case Result::Guard: Feedback = TEXT("GUARD"); break;
    case Result::Parry: Feedback = TEXT("PARRY!"); break;
    case Result::Escape: Feedback = TEXT("THROW BREAK"); break;
    case Result::Counter: Feedback = TEXT("COUNTER"); break;
    case Result::Wall: Feedback = TEXT("WALL HIT"); break;
    default:
        const int32 Chain = Battle.Units[Event.Owner].Chain;
        Feedback = Chain > 1 ? FString::Printf(TEXT("%d HITS"), Chain) : FString();
        break;
    }
    const FVector At(Event.Position.X, Event.Position.Y, Event.Position.Z);
    if (Quality >= 2)
    {
        auto Burst = [&](UNiagaraSystem* FX, FVector Location, double Size)
        {
            if (FX) { UNiagaraFunctionLibrary::SpawnSystemAtLocation(this, FX, Location,
                FRotator::ZeroRotator, FVector(Size), true, true, ENCPoolMethod::AutoRelease); }
        };
        if (Parried || Event.Which == Move::Chandrahasa) { Burst(BladeImpact, At, .38); }
        if (!Guarded && !Parried && (Ultimate || Event.Which == Move::Quake || Event.Outcome == Result::Wall))
        {
            Burst(CourtImpact, FVector(At.X, At.Y + 18., 3.), Ultimate ? .50 : .28);
        }
        if (Ultimate && !Guarded && !Parried)
        {
            const int32 Hero=Battle.Units[Event.Owner].Hero;
            const bool Ground=Hero==Hanuman || Hero==Kumbhakarna;
            const double Scale[]={.23,.45,.44,.66,.43,.52};
            Burst(DivineHits[Hero],Ground ? FVector(At.X,At.Y,4.) : At,Scale[Hero]);
            if (Hero==Rama) { Burst(AstraImpact, At, .38); }
        }
    }
    if (Dust && Quality > 0 && (Heavy || Data(Event.Which).Level == Height::Low))
    {
        UNiagaraFunctionLibrary::SpawnSystemAtLocation(this, Dust,
            FVector(Event.Position.X, Event.Position.Y + 22, 16), FRotator::ZeroRotator, FVector(0.8f),
            true, true, ENCPoolMethod::AutoRelease);
    }
    const int32 Hue = Guarded || Parried ? 1 : Aura[Battle.Units[Event.Owner].Hero];
    if (HitFlares.Num() < 8)
    {
        HitFlares.Add({At,0.f,Ultimate ? 2.8f : Heavy ? 1.9f : 1.15f,Hue});
    }
    FlashLight->SetActorLocation(At + FVector(0,-55,0));
    CastChecked<UPointLightComponent>(FlashLight->GetLightComponent())->SetLightColor(Radiance[Hue]);
    FlashPower = FMath::Max(FlashPower,11000.f);
    const int32 Kind = Parried ? 3 : (Guarded ? 1 : (Ultimate || Heavy ? 3 : 2));
    const int32 Count = (Parried ? 24 : (Ultimate ? 56 : (Heavy ? 26 : 14))) + Quality * 6;
    for (int32 Index = 0; Index < Count && Particles.Num() < 320; ++Index)
    {
        const FVector Velocity(Effects.FRandRange(-460, 460), Effects.FRandRange(-160, 160), Effects.FRandRange(-160, 420));
        Particles.Add({At, Velocity, 0, static_cast<float>(Effects.FRandRange(0.16, 0.42)),
                       static_cast<float>(Effects.FRandRange(0.006, 0.021)), Kind});
    }
    if (Ultimate || Heavy)
    {
        Rings.Add({FVector(Event.Position.X, Event.Position.Y, 6.0), 0.0f, Ultimate ? 0.55f : 0.34f, Ultimate ? 380.0f : 210.0f, Ultimate ? 3 : 2});
        if (Ultimate)
        {
            Rings.Add({FVector(Event.Position.X, Event.Position.Y, 8.0), 0.0f, 0.75f, 620.0f, 2});
            FlashPower = 90000.0f;
            FlashLight->SetActorLocation(FVector(Event.Position.X, Event.Position.Y, 170.0));
        }
        else
        {
            FlashPower = FMath::Max(FlashPower, 18000.0f);
            FlashLight->SetActorLocation(FVector(Event.Position.X, Event.Position.Y, 150.0));
        }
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
    Core->ClearInstances();
    Ring->ClearInstances();
    Orbs->ClearInstances();
    CoreOrbs->ClearInstances();
    CinderFan->ClearInstances();
    const float Dt = FMath::Min(DeltaSeconds, 0.05f);
    const float Time = GetWorld()->GetTimeSeconds();

    for (int32 I = 0; I < 3; ++I)
    {
        Veils[I]->ClearInstances();
        Seals[I]->ClearInstances();
        Wakes[I]->ClearInstances();
        Bursts[I]->ClearInstances();
    }
    for (int32 Side : {-1,1})
    {
        for (int32 Step : {1,5})
        {
            Place(Veils[0],FVector(Side*258,383+Step*39,86+Step*9),FVector(1.35),0,90);
        }
        const double Pulse = 1.65 + .09*FMath::Sin(Time*8 + Side);
        Place(Veils[0], FVector(Side*354,260,154), FVector(Pulse,Pulse*1.18,1),0,90);
    }

    for (int32 I=HitFlares.Num()-1; I>=0; --I)
    {
        HitFlare& Hit=HitFlares[I];
        const float Scale=Hit.Radius*FMath::Square(1.f-Hit.Age/.18f);
        Place(Bursts[Hit.Tint],Hit.At+FVector(0,-35,0),FVector(Scale),0,90);
        Hit.Age+=Dt;
        if (Hit.Age>=.18f) { HitFlares.RemoveAtSwap(I); }
    }

    DrawDivineGear(Time);

    // Free-flying sparks and embers.
    for (int32 Index = Particles.Num() - 1; Index >= 0; --Index)
    {
        Particle& P = Particles[Index];
        P.Age += Dt;
        if (P.Age >= P.Life) { Particles.RemoveAtSwap(Index); continue; }
        P.Position += P.Velocity * Dt;
        P.Velocity.Z -= 190 * Dt;
        P.Velocity *= FMath::Max(0.0f, 1.0f - 1.6f * Dt);
        const float Fade = 1 - P.Age / P.Life;
        const float Size = P.Size * Fade;
        UInstancedStaticMeshComponent* Mesh = P.Kind == 1 ? Water.Get() : (P.Kind == 3 ? Core.Get() : (P.Kind == 2 ? Sparks.Get() : Fire.Get()));
        Beam(Mesh, P.Position, P.Position + P.Velocity * (0.03f + Size * 0.6f), Size);
    }

    // Expanding shockwave rings.
    for (int32 Index = Rings.Num() - 1; Index >= 0; --Index)
    {
        Shockwave& Wave = Rings[Index];
        Wave.Age += Dt;
        if (Wave.Age >= Wave.Life) { Rings.RemoveAtSwap(Index); continue; }
        const float T = Wave.Age / Wave.Life;
        const float Diameter = Wave.Radius * (0.25f + 0.75f * FMath::Sqrt(T));
        const float Thickness = 1.0f - T * 0.75f;
        ShockFront(Ring.Get(), Wave.Position, Diameter * 0.5, 0.018f * Thickness, T * 0.4);
    }

    // Projectile trails: bright core, golden sheath and trailing sparks.
    for (const Shot& Projectile : Battle.Shots)
    {
        const bool Blue = Projectile.Which == Move::Varunastra;
        const bool Ultimate = Projectile.Which == Move::Brahmastra;
        const FVector Tip(Projectile.Tip.X, Projectile.Tip.Y, Projectile.Tip.Z);
        const int32 Hue = Blue ? 1 : Ultimate ? Aura[Battle.Units[Projectile.Owner].Hero] : 0;
        const int32 Archer=Battle.Units[Projectile.Owner].Hero;
        Relics[1]->AddInstance(FTransform(FRotator(0,Projectile.Direction<0 ? 180.f : 0.f,0),Tip),true);
        if (Ultimate && Archer!=Rama)
        {
            const bool Snare=Archer==Meghnad;
            auto* FX=Elements[Snare ? 1 : 2].Get();
            for (int32 Branch=0; Branch<3; ++Branch)
            {
                FVector Last=Tip;
                for (int32 K=1; K<=22; ++K)
                {
                    const double A=Time*11.+Branch*2.094+K*.52;
                    const double Jitter=Snare ? 1. : FMath::Sin(K*37.+Time*46.);
                    const FVector P=Tip+FVector(-K*Projectile.Direction*6.,K*FMath::Sin(A)*.83,K*FMath::Cos(A)*Jitter);
                    Beam(FX,Last,P,.018f);
                    if (!Snare && K%6==4) { Beam(FX,P,P+FVector(-12*Projectile.Direction,7,29*Jitter),.011f); }
                    Last=P;
                }
            }
            FlashLight->SetActorLocation(Tip);
            CastChecked<UPointLightComponent>(FlashLight->GetLightComponent())->SetLightColor(Snare ? FLinearColor(.02f,1.f,.35f) : Radiance[1]);
            FlashPower=FMath::Max(FlashPower,36000.f);
            continue;
        }
        Place(Veils[Hue],Tip,FVector(Ultimate ? 1.5 : .8),0,90);
        const float TrailLength = Ultimate ? 186.f : 115.f;
        Place(Wakes[Hue], Tip-FVector(Projectile.Direction*TrailLength*.5,0,0),
            FVector(TrailLength*.01,Ultimate ? .79 : .5,1),Projectile.Direction<0 ? 180.f : 0.f,90);
        Place(Bursts[Hue],Tip,FVector(Ultimate ? .95 : .65),0,90);
        CastChecked<UPointLightComponent>(FlashLight->GetLightComponent())->SetLightColor(Radiance[Hue]);
        const FVector Tail = Tip - FVector(Projectile.Direction * (Ultimate ? 135.0 : 95.0), 0, 0);
        Beam(Blue ? Water.Get() : Sparks.Get(), Tail, Tip, Ultimate ? 0.024f : 0.013f);
        Beam(Core.Get(), Tail + FVector(Projectile.Direction * 30.0, 0, 0), Tip, Ultimate ? 0.012f : 0.007f);
        Ball(CoreOrbs.Get(), Tip.X, Tip.Y, Tip.Z, Ultimate ? 5.0 : 3.0);
        if (Ultimate)
        {
            // The wake spirals around the shot in world space. Keep it thin at the point.
            for (int32 Strand=0; Strand<5; ++Strand)
            {
                FVector Last=Tip;
                for (int32 J=1; J<=24; ++J)
                {
                    const double T=J/24.;
                    const double A=T*(8.+Strand*.62)+Time*7.+Strand*1.2566;
                    const double Radius=T*(14.+Strand*4.);
                    const FVector P=Tip+FVector(-Projectile.Direction*155.*T,Radius*FMath::Cos(A),Radius*FMath::Sin(A));
                    Beam(Hue==1 ? Water.Get() : Hue==2 ? Fire.Get() : Ring.Get(),Last,P,.013f*(1.f-.84f*T));
                    Last=P;
                }
            }
            // Arrowhead and two counterposed strands follow the simulated projectile.
            for (int32 Side : {-1, 1})
            {
                const FVector Wing = Tip + FVector(-Projectile.Direction * 16, 0, Side * 6);
                Beam(Ring.Get(), Wing, Tip, 0.016f);
                Beam(Ring.Get(), Wing, Tip - FVector(Projectile.Direction * 11, 0, 0), 0.009f);
                FVector Last = Tip;
                for (int32 Step = 1; Step <= 32; ++Step)
                {
                    const double T = Step / 32.0;
                    const double Angle = T * PI * 3 + Time * 14;
                    const FVector Strand = Tip + (Tail - Tip) * T +
                        FVector(0, FMath::Cos(Angle), FMath::Sin(Angle)) * (Side * 11 * FMath::Sin(T * PI));
                    Beam(Ring.Get(), Last, Strand, 0.009f * (1.0f - 0.8f * T));
                    Last = Strand;
                }
            }
            for (int32 Trail = 0; Trail < 3; ++Trail)
            {
                const FVector P = Tip - FVector(Projectile.Direction * Effects.FRandRange(20, 150), Effects.FRandRange(-18, 18), Effects.FRandRange(-18, 18));
                Particles.Add({P, FVector(-Projectile.Direction * Effects.FRandRange(60, 220), Effects.FRandRange(-90, 90), Effects.FRandRange(-40, 140)),
                               0, static_cast<float>(Effects.FRandRange(0.2, 0.5)), static_cast<float>(Effects.FRandRange(0.004, 0.012)), 2});
            }
            FlashLight->SetActorLocation(Tip);
            FlashPower = FMath::Max(FlashPower, 42000.0f);
        }
    }

    // Ultimate charge-up: golden motes spiral into Rama's bow; dark embers rise around Ravana.
    for (int32 Index = 0; Index < 2; ++Index)
    {
        const Fighter& Unit = Battle.Units[Index];
        const Attack& AttackData = Unit.Timing();
        const int32 Tint = Aura[Unit.Hero];
        const FVector Origin(Unit.Position.X,Unit.Position.Y,Unit.Position.Z);
        if (Unit.Current == Move::Brahmastra || Unit.Current == Move::Nightfall)
        {
            const float Power = FMath::Clamp(Unit.Frame / float(FMath::Max(1,AttackData.Startup)),0.f,1.f)
                * FMath::Clamp(1.f - (Unit.Frame-AttackData.Startup)/14.f,0.f,1.f);
            if (Power > .01f)
            {
                CastChecked<UPointLightComponent>(FlashLight->GetLightComponent())->SetLightColor(Radiance[Tint]);
                if (Unit.Hero==Rama)
                {
                    Place(CinderFan,Origin+FVector(0,74,127),FVector(3.18*Power),0,90);
                }
                if (Unit.Hero==Rama || Unit.Hero==Lakshmana) { Place(Seals[Tint], Origin + FVector(0,65,128), FVector(2.72*Power),0,90); }
                if (Unit.Hero==Ravana || Unit.Hero==Rama) { Place(Seals[Tint], Origin + FVector(0,0,2), FVector(3.5*Power),Time*21); }
                if (Unit.Hero!=Meghnad) { Place(Veils[Tint], Origin + FVector(0,52,120), FVector(2.4*Power),0,90); }
            }
        }
        if (Unit.Current == Move::Brahmastra && Unit.Frame <= AttackData.Startup)
        {
            const float Charge = FMath::Clamp(Unit.Frame / static_cast<float>(AttackData.Startup), 0.0f, 1.0f);
            const FName Bow(Rig[Index]->DoesSocketExist(TEXT("hand_l")) ? TEXT("hand_l") : TEXT("Kodanda_Bow_Socket"));
            const FVector Hand = Rig[Index]->DoesSocketExist(Bow) ? Rig[Index]->GetSocketLocation(Bow) :
                FVector(Unit.Position.X + Unit.Facing * 93.0, Unit.Position.Y, Unit.Position.Z + 147.0);
            if (Unit.Hero == Meghnad || Unit.Hero == Lakshmana)
            {
                const bool Serpent = Unit.Hero == Meghnad;
                for (int S = -1; S <= 1; S+=2)
                {
                    FVector Last = Hand;
                    for (int T=1; T<=32; ++T)
                    {
                        const float U=T/32.f;
                        const float Theta=U*12.f+Time*7.f;
                        const FVector P=Hand+FVector(-U*Unit.Facing*130, S*FMath::Sin(Theta)*U*36., S*FMath::Cos(Theta)*U*60.);
                        Beam(Elements[Serpent ? 1 : 2],Last,P,.016f*Charge);
                        if (!Serpent && T%5==1)
                        {
                            const FVector Branch=P+FVector(13*S,6,22*FMath::Sin(Theta*9.));
                            Beam(Elements[2],P,Branch,.012f);
                            Beam(Elements[2],Branch,Branch+FVector(14*S,0,9*S),.008f);
                        }
                        Last=P;
                    }
                }
            }
            if (Unit.Hero!=Rama)
            {
                FlashLight->SetActorLocation(Hand);
                CastChecked<UPointLightComponent>(FlashLight->GetLightComponent())->SetLightColor(Unit.Hero==Meghnad ? FLinearColor(.015f,1.f,.23f) : Radiance[1]);
                FlashPower=FMath::Max(FlashPower,Charge*26000.f);
                continue;
            }
            // Tapered solar arcs sit behind the archer, clear of the bowstring.
            const FVector Halo(Unit.Position.X - Unit.Facing * 12, Unit.Position.Y + 42, Unit.Position.Z + 137);
            for (int32 Layer = 0; Layer < 3; ++Layer)
            {
                const double R = (48 + Layer * 14) * (.7 + .3 * Charge);
                const double Start = Time * (Layer == 1 ? -.9 : .75) + Layer * 2.1;
                for (int32 I = 0; I < 70; ++I)
                {
                    const double Angle = Start + I * PI / 44.;
                    const FVector A = Halo + FVector(FMath::Cos(Angle) * R, 0, FMath::Sin(Angle) * R);
                    const FVector B = Halo + FVector(FMath::Cos(Angle + PI / 44.) * R, 0, FMath::Sin(Angle + PI / 44.) * R);
                    Beam(Ring.Get(), A, B, (.005f + .01f * Charge) * FMath::Sin(PI * (I + .5f) / 70.f));
                    if (I % 2 == 0 && Quality > 0)
                    {
                        const FVector P = A + (A - Halo) * (.24 * FMath::Sin(Angle * 13. + Time * 4.));
                        Beam(Sparks.Get(), P, P + (B - A) * .45, .012f);
                    }
                }
            }
            for (int32 Mote = 0; Mote < 30; ++Mote)
            {
                const float Angle = Time * 7.0f + Mote * (2.0f * PI / 30.0f);
                const double Radius = 18.0 + 170.0 * (1.0 - Charge) * (0.55 + 0.45 * FMath::Sin(Mote * 1.7f));
                const FVector P = Hand + FVector(FMath::Cos(Angle) * Radius, FMath::Sin(Angle) * Radius * 0.55, FMath::Sin(Angle * 1.6f + Mote) * Radius * 0.6);
                Beam(Mote % 3 == 0 ? Core.Get() : Sparks.Get(), P, P + FVector(-FMath::Sin(Angle), FMath::Cos(Angle), 0.4) * (3.0 + 6.0 * Charge), 0.006f + 0.006f * Charge);
            }
            Ball(CoreOrbs.Get(), Hand.X, Hand.Y, Hand.Z, 3.0 + 5.0 * Charge);
            Ball(Orbs.Get(), Hand.X, Hand.Y, Hand.Z, 4.0 + 6.0 * Charge);
            ShockFront(Ring.Get(), FVector(Unit.Position.X, Unit.Position.Y, 2), 75 + 28 * Charge, 0.012f, Time * Unit.Facing);
            FlashLight->SetActorLocation(Hand);
            FlashPower = FMath::Max(FlashPower, 9000.0f + 30000.0f * Charge);
        }
        if (Unit.Current == Move::Nightfall && Unit.Frame <= AttackData.Startup)
        {
            const float Charge = FMath::Clamp(Unit.Frame / static_cast<float>(AttackData.Startup), 0.0f, 1.0f);
            const FVector Hand = Sword && Unit.Hero == Ravana ? Sword->GetComponentLocation() : Rig[Index]->GetSocketLocation(Rig[Index]->DoesSocketExist(TEXT("hand_r")) ? TEXT("hand_r") : TEXT("mixamorig_RightHand"));
            // One set per charge frame, independent of the ember count.
            if (Unit.Hero == Hanuman || Unit.Hero == Kumbhakarna)
            {
                for (int32 I=0; I<3; ++I)
                {
                    ShockFront(Unit.Hero == Hanuman ? Ring.Get() : Fire.Get(),
                        FVector(Unit.Position.X,Unit.Position.Y,5+I*8),55+I*42+Charge*60,.018f,Time);
                }
            }
            for (int32 Mote = 0; Mote < 26; ++Mote)
            {
                const float Angle = -Time * 5.0f + Mote * (2.0f * PI / 26.0f);
                const double Radius = 60.0 + 40.0 * FMath::Sin(Mote * 2.1f);
                const double Rise = FMath::Fmod(Time * 90.0 + Mote * 17.0, 200.0);
                const FVector P(Unit.Position.X + FMath::Cos(Angle) * Radius, Unit.Position.Y + FMath::Sin(Angle) * Radius * 0.7, 8.0 + Rise);
                const float Width = (0.005f + 0.007f * Charge) * (Mote % 3 == 0 ? 1.0f : 0.7f);
                Beam(Mote % 4 == 0 ? Core.Get() : Sparks.Get(), P, P + FVector(0, 0, 9.0 + 16.0 * Charge), Width);
            }
            Ball(Orbs.Get(), Hand.X, Hand.Y, Hand.Z, 4.0 + 5.0 * Charge);
            Ball(CoreOrbs.Get(), Hand.X, Hand.Y, Hand.Z, 3.0 + 4.0 * Charge);
            ShockFront(Ring.Get(), FVector(Unit.Position.X, Unit.Position.Y, 2), 75 + 28 * Charge, 0.012f, Time * Unit.Facing);
            FlashLight->SetActorLocation(Hand);
            FlashPower = FMath::Max(FlashPower, 7000.0f + 26000.0f * Charge);
        }
    }

    // Use the socket component's evaluated edge, not a screen-space parabola.
    // Distance sampling keeps trail length independent of the render rate.
    const Fighter& Boss = Battle.Units[Battle.Units[0].Hero == Ravana ? 0 : 1];
    const Attack& Swing = Boss.Timing();
    if (Battle.State != Phase::Fight || Boss.Current < Move::Chandrahasa || !Sword)
    {
        BladeHistory.Reset();
    }
    else
    {
        for (auto& Sample : BladeHistory) { Sample.Age += Battle.Freeze ? 0.f : Dt; }
        BladeHistory.RemoveAll([](const BladeSample& V){ return V.Age > .13f; });
        if (Boss.Frame >= Swing.Startup - 7 && Boss.Frame <= Swing.Startup + Swing.Active + 4)
        {
            const FBox Bounds = Sword->GetStaticMesh()->GetBoundingBox();
            const FTransform Edge = Sword->GetComponentTransform();
            const FVector Tip = Edge.TransformPosition(FVector(Bounds.Max.X,0,Bounds.Max.Z));
            const FVector Base = Edge.TransformPosition(FVector(0,0,Bounds.Max.Z*.36));
            if (!BladeHistory.IsEmpty() && FVector::DistSquared(Tip, BladeHistory.Last().Tip) > 180. * 180.) { BladeHistory.Reset(); }
            if (BladeHistory.IsEmpty() || FVector::DistSquared(Tip, BladeHistory.Last().Tip) > 4.)
            {
                BladeHistory.Add({Base, Tip, 0});
            }
        }
        for (int32 I = 1; I < BladeHistory.Num(); ++I)
        {
            const auto& A = BladeHistory[I-1];
            const auto& B = BladeHistory[I];
            for (int32 K = 0; K < 4; ++K)
            {
                const float Alpha = 1.f - K * .17f;
                const float Thickness = (Boss.Current == Move::Nightfall ? .028f : .015f) * Alpha * (1.f - A.Age / .13f);
                Beam(Ring.Get(), FMath::Lerp(A.Base,A.Tip,Alpha), FMath::Lerp(B.Base,B.Tip,Alpha), Thickness);
            }
        }
    }

    for (int32 Side = 0; Side < 2; ++Side)
    {
        const float T = Time + Side * 3.57f;
        const float Power = 4350.f + 350.f * FMath::Sin(T * 11.f) + 320.f * FMath::Sin(T * 17.3f);
        CastChecked<UPointLightComponent>(LampLights[Side]->GetLightComponent())->SetIntensity(Power);
        if (Quality == 0) { continue; }
        for (int32 Ember = 0; Ember < 16; ++Ember)
        {
            const double Age = FMath::Fmod(T * (0.56 + .04 * (Ember % 6)) + .618 * Ember, 1.);
            const double X = (Side ? 354 : -354) + 14 * FMath::Sin(Ember * 5.) + Age * 23 * FMath::Sin(T * 2. + Ember);
            const FVector P(X, 276 + Ember, 135 + Age * 119);
            Beam(Sparks.Get(), P, P + FVector(1., 0., 3.), .012f * (1 - Age));
        }
    }

    // Ambient embers drifting across the courtyard.
    if (Quality > 0)
    {
        for (int32 Index = 0; Index < 22 + Quality * 12; ++Index)
        {
            const double T = Time * (18 + Index % 7) + Index * 67;
            const double Z = FMath::Fmod(T, 340.0);
            const double X = (Index * 79 % 1500) - 750 + FMath::Sin(T * 0.028) * 26;
            Place(Sparks.Get(), FVector(X, -40 + Index % 5 * 110, 20 + Z), FVector(0.014, 0.014, 0.022));
        }
    }

    // Decay the flash light.
    if (FlashLight)
    {
        FlashPower = FMath::FInterpTo(FlashPower, 0.0f, Dt, 7.0f);
        CastChecked<UPointLightComponent>(FlashLight->GetLightComponent())->SetIntensity(FlashPower * 0.31f);
    }
}
