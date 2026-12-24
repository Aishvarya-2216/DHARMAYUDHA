#include "LankaMode.h"

#include "CanvasItem.h"
#include "Engine/Canvas.h"
#include "Engine/Engine.h"

using namespace Duel;

namespace
{
const FLinearColor Gold(0.96, 0.68, 0.29, 1);
const FLinearColor Paper(1, 0.92, 0.77, 1);
const FLinearColor Dark(0.021, 0.012, 0.021, 0.94);
const FLinearColor Scarlet(0.38, 0.047, 0.052, 0.97);
const FLinearColor Ruby(0.66, 0.064, 0.033, 1);
const TCHAR* Names[] = {TEXT("RAMA"), TEXT("RAVANA")};
const TCHAR* Qualities[] = {TEXT("Low"), TEXT("Medium"), TEXT("High"), TEXT("Ultra")};

struct Designer
{
    UCanvas* Canvas;
    float Scale;
    FVector2D Origin;

    Designer(UCanvas* InCanvas) : Canvas(InCanvas),
        Scale(FMath::Min(Canvas->ClipX / 1920.f, Canvas->ClipY / 1080.f)),
        Origin((Canvas->ClipX - 1920 * Scale) * 0.5f, (Canvas->ClipY - 1080 * Scale) * 0.5f) {}

    void Rect(float X, float Y, float W, float H, FLinearColor Color) const
    {
        FCanvasTileItem Tile(Origin + FVector2D(X, Y) * Scale, FVector2D(W, H) * Scale, Color);
        Tile.BlendMode = SE_BLEND_Translucent;
        Canvas->DrawItem(Tile);
    }

    void Text(const FString& Content, float X, float Y, float Size, FLinearColor Color = Paper,
              bool Center = false, bool Display = false) const
    {
        UFont* Font = Display ? GEngine->GetLargeFont() : GEngine->GetMediumFont();
        FCanvasTextItem Item(Origin + FVector2D(X, Y) * Scale, FText::FromString(Content), Font, Color);
        Item.Scale = FVector2D(Size * Scale);
        Item.bCentreX = Center;
        Item.EnableShadow(FLinearColor(0, 0, 0, 0.82));
        Canvas->DrawItem(Item);
    }

    void Rule(float X, float Y, float W) const
    {
        Rect(X, Y, W, 2, Gold);
        Rect(X + W / 2 - 17, Y - 2, 34, 6, Gold);
    }

    void Option(const FString& Label, int32 Index, int32 Selected, float X, float Y, float Width = 450) const
    {
        if (Index == Selected)
        {
            Rect(X, Y, Width, 56, Scarlet);
            Rect(X, Y, 3, 56, Gold);
        }
        Text(Label, X + 22, Y + 11, 1.1f, Index == Selected ? Gold : Paper);
    }
};
}

void ALankaHUD::DrawHUD()
{
    Super::DrawHUD();
    const ALankaMode* Mode = GetWorld()->GetAuthGameMode<ALankaMode>();
    if (!Canvas || !Mode) { return; }
    const Match& MatchState = Mode->Battle;
    const Designer Draw(Canvas);
    const Phase State = MatchState.State;
    if (State == Phase::Menu || State == Phase::Select)
    {
        for (int32 Index = 0; Index < 74; ++Index)
        {
            const float Alpha = 0.93f * FMath::SmoothStep(1.0f, 0.0f, Index / 73.0f);
            Draw.Rect(Index * 13, 0, 14, 1080, FLinearColor(Dark.R, Dark.G, Dark.B, Alpha));
        }
        Draw.Text(TEXT("T H E   L A N K A   W A R"), 100, 215, 0.9f, Gold);
        Draw.Text(TEXT("DHARMAYUDHA"), 91, 258, 2.95f, Paper, false, true);
        Draw.Rule(100, 365, 580);
        if (State == Phase::Menu)
        {
            const TCHAR* Options[] = {TEXT("Fight vs CPU"), TEXT("Training"), TEXT("Settings"), TEXT("Exit")};
            for (int32 Index = 0; Index < 4; ++Index)
            {
                Draw.Option(Options[Index], Index, Mode->Cursor, 100, 441 + Index * 66);
            }
        }
        else
        {
            Draw.Text(TEXT("CHOOSE YOUR WARRIOR"), 100, 412, 0.78f, Gold);
            Draw.Option(TEXT("Rama   /   Kodanda"), 0, MatchState.Human, 100, 464);
            Draw.Option(TEXT("Ravana   /   Chandrahasa"), 1, MatchState.Human, 100, 530);
            Draw.Option(TEXT("Enter the arena"), 2, 2, 100, 619);
        }
        Draw.Text(TEXT("ARROWS / D-PAD   Navigate       ENTER / A   Select"), 100, 995, 0.75f, Paper);
        return;
    }

    if (State == Phase::Settings)
    {
        Draw.Rect(0, 0, 1920, 1080, Dark);
        Draw.Text(TEXT("SETTINGS"), 960, 65, 1.73f, Paper, true, true);
        Draw.Rule(510, 145, 900);
        const TCHAR* Actions[] = {TEXT("Move left"), TEXT("Move right"), TEXT("Sidestep"), TEXT("Crouch"),
            TEXT("Jab"), TEXT("Cross"), TEXT("Kick"), TEXT("Roundhouse"), TEXT("Special"),
            TEXT("Jump"), TEXT("Throw / break"), TEXT("Pause")};
        for (int32 Index = 0; Index < 14; ++Index)
        {
            const float Y = 176 + Index * 53;
            const TCHAR* Label = Index == 0 ? TEXT("Graphics") : (Index == 13 ? TEXT("Back") : Actions[Index - 1]);
            if (Mode->Cursor == Index) { Draw.Rect(505, Y, 910, 48, Scarlet); }
            Draw.Text(Label, 535, Y + 11, 0.95f);
            if (Index == 0) { Draw.Text(Qualities[Mode->Quality], 950, Y + 11, 0.95f, Gold); }
            else if (Index < 13)
            {
                Draw.Text(Mode->Binding(Index - 1, false).GetDisplayName().ToString(), 950, Y + 11, 0.87f, Gold);
                Draw.Text(Mode->Binding(Index - 1, true).GetDisplayName().ToString(), 1130, Y + 11, 0.76f, Gold);
            }
        }
        Draw.Text(Mode->Rebinding != INDEX_NONE ? TEXT("Press a key or gamepad button") :
                  TEXT("ENTER / A   Change       ESC / B   Back       F11   Full screen"), 960, 994, 0.85f, Paper, true);
        return;
    }

    for (int32 Index = 0; Index < 2; ++Index)
    {
        const Fighter& Unit = MatchState.Units[Index];
        const float X = Index ? 1048 : 100;
        constexpr float Width = 772;
        const float Health = Width * Unit.HP / 100.f;
        Draw.Rect(X - 3, 76, Width + 6, 31, Gold);
        Draw.Rect(X, 79, Width, 25, Dark);
        Draw.Rect(Index ? X + Width - Health : X, 79, Health, 25, Ruby);
        Draw.Rect(Index ? X + Width - Health : X, 79, Health, 3, FLinearColor(1.0, 0.43, 0.21));
        const float MeterX = Index ? X + 462 : X;
        Draw.Rect(MeterX, 118, 310, 8, Dark);
        Draw.Rect(MeterX, 118, 3.1f * Unit.Meter, 8, Unit.Meter == 100 ? FLinearColor::White : Gold);
        const FString FighterRole = MatchState.Demo || MatchState.Human != Index ?
            (MatchState.Training ? TEXT("  /  PRACTICE") : TEXT("  /  CPU")) : TEXT("  /  P1");
        Draw.Text(FString(Names[Index]) + FighterRole, X, 36, 1.05f, Paper);
        for (int32 Slot = 0; Slot < 2; ++Slot)
        {
            const float Marker = Index ? X + 14 + Slot * 23 : X + Width - 25 - Slot * 23;
            Draw.Rect(Marker, 119, 12, 12, Gold);
            Draw.Rect(Marker + 2, 121, 8, 8, Unit.Wins > Slot ? Gold : Dark);
        }
    }
    Draw.Rect(900, 52, 120, 76, Dark);
    Draw.Rule(900, 52, 120);
    Draw.Text(MatchState.Training ? TEXT("TRAIN") : FString::FromInt((MatchState.Timer + 59) / 60),
              960, 61, MatchState.Training ? 0.72f : 1.48f, Gold, true, true);

    if (State == Phase::Intro || State == Phase::RoundEnd)
    {
        const FString Message = State == Phase::RoundEnd ? (MatchState.Timer ? TEXT("K.O.") : TEXT("TIME")) :
            (MatchState.Countdown > 30 ? FString::Printf(TEXT("ROUND %d"), 1 + MatchState.Units[0].Wins + MatchState.Units[1].Wins)
                                      : TEXT("FIGHT"));
        Draw.Text(Message, 960, 434, 3.4f, Gold, true, true);
    }
    if (Mode->FlashSeconds > 0 && !Mode->Feedback.IsEmpty()) { Draw.Text(Mode->Feedback, 960, 174, 1.18f, Gold, true); }
    for (int32 Index = 0; Index < 2; ++Index)
    {
        const Duel::Move Attack = MatchState.Units[Index].Current;
        if (Attack >= Duel::Move::Agneyastra)
        {
            Draw.Text(UTF8_TO_TCHAR(Data(Attack).Name), Index == 0 ? 510 : 1410, 927, 1.52f, Gold, true, true);
        }
    }
    if (MatchState.Training && State == Phase::Fight)
    {
        Draw.Text(TEXT("U / I  Punch     J / K  Kick     H  Throw     L  Special     SPACE  Jump     ESC  Pause"),
                  960, 1010, 0.82f, Paper, true);
    }
    if (State == Phase::Pause || State == Phase::Finish)
    {
        Draw.Rect(0, 0, 1920, 1080, FLinearColor(Dark.R, Dark.G, Dark.B, 0.8));
        const FString Title = State == Phase::Pause ? TEXT("PAUSED") :
            FString(Names[MatchState.Winner == 1 ? 1 : 0]) + TEXT(" WINS");
        Draw.Text(Title, 960, 325, 2.5f, Paper, true, true);
        Draw.Rule(735, 445, 450);
        Draw.Option(State == Phase::Pause ? TEXT("Resume") : TEXT("Rematch"), 0, Mode->Cursor, 735, 500);
        Draw.Option(TEXT("Main menu"), 1, Mode->Cursor, 735, 566);
    }
}

int32 ALankaHUD::ClickedRow(float X, float Y) const
{
    const auto* Mode = GetWorld()->GetAuthGameMode<ALankaMode>();
    if (!Mode || !PlayerOwner) { return INDEX_NONE; }
    int32 W, H;
    PlayerOwner->GetViewportSize(W, H);
    const float Scale = FMath::Min(W / 1920.f, H / 1080.f);
    if (Scale <= 0) { return INDEX_NONE; }
    X = (X - (W - 1920 * Scale) * 0.5f) / Scale;
    Y = (Y - (H - 1080 * Scale) * 0.5f) / Scale;
    const auto InRow = [&](float Left, float Top, float Width, float Height)
    {
        return X >= Left && X <= Left + Width && Y >= Top && Y <= Top + Height;
    };
    switch (Mode->Battle.State)
    {
    case Phase::Menu:
        for (int32 Index = 0; Index < 4; ++Index) { if (InRow(100, 441 + Index * 66, 450, 56)) { return Index; } }
        break;
    case Phase::Select:
        for (int32 Index = 0; Index < 2; ++Index) { if (InRow(100, 464 + Index * 66, 450, 56)) { return Index; } }
        if (InRow(100, 619, 450, 56)) { return 2; }
        break;
    case Phase::Settings:
        for (int32 Index = 0; Index < 14; ++Index) { if (InRow(505, 176 + Index * 53, 910, 48)) { return Index; } }
        break;
    case Phase::Pause:
    case Phase::Finish:
        for (int32 Index = 0; Index < 2; ++Index) { if (InRow(735, 500 + Index * 66, 450, 56)) { return Index; } }
        break;
    default: break;
    }
    return INDEX_NONE;
}
