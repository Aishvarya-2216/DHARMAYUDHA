#include "DuelAnimation.h"

#include "Animation/AnimInstanceProxy.h"
#include "Animation/AnimationPoseData.h"
#include "Animation/AnimNodeBase.h"
#include "Animation/AnimSequence.h"
#include "AnimationRuntime.h"
#include "BonePose.h"
#include "Components/SkeletalMeshComponent.h"
#include "TwoBoneIK.h"

namespace
{
constexpr float BlendDuration = 0.065f;

void CorrectLeg(FCompactPose& Pose, int32 FootMeshIndex, int32 ToeMeshIndex)
{
    if (FootMeshIndex == INDEX_NONE || ToeMeshIndex == INDEX_NONE) { return; }
    const FBoneContainer& Bones = Pose.GetBoneContainer();
    const auto Foot = Bones.MakeCompactPoseIndex(FMeshPoseBoneIndex(FootMeshIndex));
    const auto Toe = Bones.MakeCompactPoseIndex(FMeshPoseBoneIndex(ToeMeshIndex));
    if (Foot.GetInt() == INDEX_NONE || Toe.GetInt() == INDEX_NONE) { return; }
    const auto Shin = Bones.GetParentBoneIndex(Foot);
    const auto Thigh = Bones.GetParentBoneIndex(Shin);
    const auto Hips = Bones.GetParentBoneIndex(Thigh);
    if (Hips.GetInt() == INDEX_NONE) { return; }

    FCSPose<FCompactPose> World;
    World.InitPose(Pose);
    FTransform Upper = World.GetComponentSpaceTransform(Thigh);
    FTransform Lower = World.GetComponentSpaceTransform(Shin);
    FTransform Ankle = World.GetComponentSpaceTransform(Foot);
    const double ToeHeight = World.GetComponentSpaceTransform(Toe).GetTranslation().Z;
    // Lift the sole when a grounded clip penetrates the courtyard. Preserve authored
    // steps and ankle rotation, and limit the reach adjustment around planted feet.
    const double Correction = FMath::Clamp(2.0 - ToeHeight, 0.0, 9.0);
    if (Correction < 0.1) { return; }
    const FVector Target = Ankle.GetTranslation() + FVector(0, 0, Correction);
    const FVector Pole = Lower.GetTranslation() + FVector(0, 55, 0);
    const FQuat AnkleRotation = Ankle.GetRotation();
    AnimationCore::SolveTwoBoneIK(Upper, Lower, Ankle, Pole, Target, false, 1.0, 1.0);
    Ankle.SetRotation(AnkleRotation);
    Pose[Thigh] = Upper.GetRelativeTransform(World.GetComponentSpaceTransform(Hips));
    Pose[Shin] = Lower.GetRelativeTransform(Upper);
    Pose[Foot] = Ankle.GetRelativeTransform(Lower);
}
}

struct FDuelAnimationProxy final : FAnimInstanceProxy
{
    explicit FDuelAnimationProxy(UAnimInstance* Instance) : FAnimInstanceProxy(Instance) {}

    virtual void PreUpdate(UAnimInstance* Instance, float DeltaSeconds) override
    {
        FAnimInstanceProxy::PreUpdate(Instance, DeltaSeconds);
        const auto* State = CastChecked<UDuelAnimation>(Instance);
        Old = State->Previous;
        Base = State->BasePose;
        if (Current != State->Current)
        {
            OldTime = Time;
            Current = State->Current;
            Time = 0;
            Elapsed = Old ? 0 : BlendDuration;
        }
        if (!Current) { return; }
        Elapsed += DeltaSeconds;
        if (State->ExplicitTime >= 0) { Time = State->ExplicitTime; }
        else if (State->Running)
        {
            const float Length = Current->GetPlayLength();
            const float Next = Time + DeltaSeconds * State->Rate;
            Time = State->Loop && Length > 0 ? FMath::Fmod(Next, Length) : FMath::Min(Next, Length);
        }
        PlantFeet = State->PlantFeet;
        if (!BonesFound)
        {
            const auto* Mesh = GetSkelMeshComponent();
            for (int32 Index = 0; Index < Mesh->GetNumBones(); ++Index)
            {
                const FString Name = Mesh->GetBoneName(Index).ToString();
                if (Name == TEXT("foot_l") || Name.EndsWith(TEXT("LeftFoot"))) { Foot[0] = Index; }
                if (Name == TEXT("foot_r") || Name.EndsWith(TEXT("RightFoot"))) { Foot[1] = Index; }
                if (Name == TEXT("ball_l") || Name.EndsWith(TEXT("LeftToeBase"))) { Toe[0] = Index; }
                if (Name == TEXT("ball_r") || Name.EndsWith(TEXT("RightToeBase"))) { Toe[1] = Index; }
            }
            BonesFound = true;
        }
    }

    virtual bool Evaluate(FPoseContext& Output) override
    {
        if (!Current) { return false; }
        FAnimationPoseData CurrentPose(Output);
        // Paragon reactions may store deltas, including zero scale deltas.
        // Resolve both sides of a transition to full poses before blending.
        auto Sample = [&](UAnimSequence* Sequence, FAnimationPoseData& Pose, float At)
        {
            const FAnimExtractContext Context(static_cast<double>(At));
            if (!Sequence->IsValidAdditive())
            {
                Sequence->GetAnimationPose(Pose, Context);
                return;
            }
            if (!Base || Base->IsValidAdditive())
            {
                Pose.GetPose().ResetToRefPose();
                return;
            }
            Base->GetAnimationPose(Pose, FAnimExtractContext(0.0));
            FPoseContext Delta(Output);
            FAnimationPoseData Additive(Delta);
            Sequence->GetAnimationPose(Additive, Context);
            FAnimationRuntime::AccumulateAdditivePose(Pose, Additive, 1.f, Sequence->GetAdditiveAnimType());
            Pose.GetPose().NormalizeRotations();
        };
        Sample(Current, CurrentPose, Time);
        if (Old && Elapsed < BlendDuration)
        {
            FPoseContext Outgoing(Output);
            FAnimationPoseData OutgoingPose(Outgoing);
            Sample(Old, OutgoingPose, OldTime);
            const float Weight = FMath::SmoothStep(0.0f, BlendDuration, Elapsed);
            FAnimationRuntime::BlendTwoPosesTogetherInPlace(CurrentPose, OutgoingPose, Weight);
        }
        if (PlantFeet)
        {
            CorrectLeg(Output.Pose, Foot[0], Toe[0]);
            CorrectLeg(Output.Pose, Foot[1], Toe[1]);
        }
        return true;
    }

private:
    UAnimSequence* Current = nullptr;
    UAnimSequence* Old = nullptr;
    UAnimSequence* Base = nullptr;
    float Time = 0, OldTime = 0, Elapsed = 0;
    int32 Foot[2] = {INDEX_NONE, INDEX_NONE};
    int32 Toe[2] = {INDEX_NONE, INDEX_NONE};
    bool PlantFeet = false, BonesFound = false;
};

void UDuelAnimation::Drive(UAnimSequence* Clip, float Progress, bool Looping, bool Advance, bool Grounded, float PlaybackRate, UAnimSequence* Base)
{
    BasePose = Base;
    if (Current != Clip)
    {
        GetSkelMeshComponent()->HandleExistingParallelEvaluationTask(true, true);
        Previous = Current;
        Current = Clip;
    }
    ExplicitTime = Progress < 0 ? -1 : FMath::Clamp(Progress, 0.f, 0.999f) * Clip->GetPlayLength();
    Loop = Looping;
    Running = Advance;
    PlantFeet = Grounded;
    Rate = PlaybackRate;
}

FAnimInstanceProxy* UDuelAnimation::CreateAnimInstanceProxy()
{
    return new FDuelAnimationProxy(this);
}

void UDuelAnimation::DestroyAnimInstanceProxy(FAnimInstanceProxy* Proxy)
{
    delete Proxy;
}
