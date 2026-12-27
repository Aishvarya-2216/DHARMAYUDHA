#pragma once

#include "Animation/AnimInstance.h"
#include "DuelAnimation.generated.h"

class UAnimSequence;

UCLASS(Transient)
class UDuelAnimation : public UAnimInstance
{
    GENERATED_BODY()

public:
    void Drive(UAnimSequence* Clip, float Progress, bool Looping, bool Advance, bool Grounded, float Rate = 1, UAnimSequence* Base = nullptr);

protected:
    virtual FAnimInstanceProxy* CreateAnimInstanceProxy() override;
    virtual void DestroyAnimInstanceProxy(FAnimInstanceProxy* Proxy) override;

private:
    friend struct FDuelAnimationProxy;
    UPROPERTY(Transient)
    TObjectPtr<UAnimSequence> Current;
    UPROPERTY(Transient)
    TObjectPtr<UAnimSequence> Previous;
    UPROPERTY(Transient)
    TObjectPtr<UAnimSequence> BasePose;
    float ExplicitTime = -1, Rate = 1;
    bool Loop = false, Running = true, PlantFeet = false;
};
