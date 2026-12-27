#include "LankaMode.h"

#include "CanvasItem.h"
#include "Engine/Canvas.h"
#include "Engine/Engine.h"
#include "Engine/Font.h"
#include "Engine/FontFace.h"
#include "Fonts/CompositeFont.h"
#include "GlobalRenderResources.h"

using namespace Duel;

namespace
{
const FLinearColor Gold(0.86, 0.64, 0.28, 1);
const FLinearColor BrightGold(1.0, 0.82, 0.42, 1);
const FLinearColor Bronze(0.42, 0.26, 0.11, 1);
const FLinearColor Paper(1.0, 0.94, 0.82, 1);
const FLinearColor Ink(0.02, 0.012, 0.016, 0.96);
const FLinearColor Scarlet(0.36, 0.04, 0.045, 0.97);
const TCHAR* Names[] = {TEXT("RAMA"),TEXT("RAVANA"),TEXT("HANUMAN"),TEXT("KUMBHAKARNA"),TEXT("LAKSHMANA"),TEXT("MEGHNAD")};
const TCHAR* Epithets[] = {TEXT("AYODHYA   /   DIVINE ARCHER"), TEXT("LANKA   /   DEMON KING"), TEXT("AYODHYA   /   WIND SON"), TEXT("LANKA   /   THE SLEEPING GIANT"), TEXT("AYODHYA   /   ROYAL GUARD"), TEXT("LANKA   /   CONQUEROR OF INDRA")};
const TCHAR* Weapons[] = {TEXT("KODANDA     /     BALANCED"),TEXT("CHANDRAHASA     /     TECHNICAL"),TEXT("GADA     /     MOBILE"),TEXT("BRAWLER     /     HEAVY"),TEXT("BOW     /     COUNTER"),TEXT("ASTRA     /     CONTROL")};
const TCHAR* Ultimates[] = {TEXT("BRAHMASTRA"),TEXT("DASHANANA'S WRATH"),TEXT("PAVAN PUTRA MAHAPRAHAR"),TEXT("PRALAYA MAHAPRAHAR"),TEXT("AINDRASTRA"),TEXT("NAGAPASHA")};
const TCHAR* Qualities[] = {TEXT("Low"), TEXT("Medium"), TEXT("High"), TEXT("Ultra")};
const TCHAR* StatNames[] = {TEXT("POWER"), TEXT("SPEED"), TEXT("RANGE"), TEXT("DEFENCE")};
const int32 Stats[6][4] = {{7,9,8,6},{10,6,7,9},{8,9,7,7},{10,4,6,10},{6,10,9,8},{7,7,10,6}};

struct Designer
{
    UCanvas* Canvas;
    UFont* DisplayFont;
    float Scale;
    FVector2D Origin;

    Designer(UCanvas* InCanvas, UFont* InFont) : Canvas(InCanvas), DisplayFont(InFont),
        Scale(FMath::Min(Canvas->ClipX / 1920.f, Canvas->ClipY / 1080.f)),
        Origin((Canvas->ClipX - 1920 * Scale) * 0.5f, (Canvas->ClipY - 1080 * Scale) * 0.5f) {}

    FVector2D P(float X, float Y) const { return Origin + FVector2D(X, Y) * Scale; }

    void Rect(float X, float Y, float W, float H, FLinearColor Color) const
    {
        if (W <= 0 || H <= 0) { return; }
        FCanvasTileItem Tile(P(X, Y), FVector2D(W, H) * Scale, Color);
        Tile.BlendMode = SE_BLEND_Translucent;
        Canvas->DrawItem(Tile);
    }

    void Gradient(float X, float Y, float W, float H, FLinearColor A, FLinearColor B, bool Vertical) const
    {
        const FVector2D TL=P(X,Y), TR=P(X+W,Y), BL=P(X,Y+H), BR=P(X+W,Y+H);
        FCanvasUVTri Left{}, Right{};
        Left.V0_Pos=TL; Left.V1_Pos=TR; Left.V2_Pos=BL;
        Right.V0_Pos=TR; Right.V1_Pos=BR; Right.V2_Pos=BL;
        Left.V0_Color=A; Right.V1_Color=B;
        Left.V1_Color=Right.V0_Color=Vertical ? A : B;
        Left.V2_Color=Right.V2_Color=Vertical ? B : A;
        FCanvasTriangleItem Fade(TArray<FCanvasUVTri>{Left,Right},GWhiteTexture);
        Fade.BlendMode=SE_BLEND_Translucent;
        Canvas->DrawItem(Fade);
    }

    void Frame(float X, float Y, float W, float H, float T, FLinearColor Color) const
    {
        Rect(X, Y, W, T, Color);
        Rect(X, Y + H - T, W, T, Color);
        Rect(X, Y, T, H, Color);
        Rect(X + W - T, Y, T, H, Color);
    }

    void Line(float X1, float Y1, float X2, float Y2, float Thickness, FLinearColor Color) const
    {
        FCanvasLineItem Item(P(X1, Y1), P(X2, Y2));
        Item.SetColor(Color);
        Item.LineThickness = Thickness * Scale;
        Item.BlendMode = SE_BLEND_Translucent;
        Canvas->DrawItem(Item);
    }

    void Triangle(FVector2D A, FVector2D B, FVector2D C, FLinearColor Color) const
    {
        FCanvasTriangleItem Item(P(A.X, A.Y), P(B.X, B.Y), P(C.X, C.Y), GWhiteTexture);
        Item.SetColor(Color);
        Item.BlendMode = SE_BLEND_Translucent;
        Canvas->DrawItem(Item);
    }

    void Diamond(float CX, float CY, float R, FLinearColor Color) const
    {
        Triangle({CX, CY - R}, {CX + R, CY}, {CX, CY + R}, Color);
        Triangle({CX, CY - R}, {CX - R, CY}, {CX, CY + R}, Color);
    }

    void Circle(float CX, float CY, float R, FLinearColor Color, int32 Sides = 40) const
    {
        FCanvasNGonItem Item(P(CX, CY), FVector2D(R, R) * Scale, Sides, GWhiteTexture, Color);
        Item.BlendMode = SE_BLEND_Translucent;
        Canvas->DrawItem(Item);
    }

    void Text(const FString& Content, float X, float Y, float Size, FLinearColor Color = Paper, bool Center = false) const
    {
        FCanvasTextItem Item(P(X, Y), FText::FromString(Content), GEngine->GetMediumFont(), Color);
        Item.Scale = FVector2D(Size * Scale);
        Item.bCentreX = Center;
        Item.EnableShadow(FLinearColor(0, 0, 0, 0.85));
        Canvas->DrawItem(Item);
    }

    // Cinzel display type. Pixels is the glyph height in the 1920x1080 design space.
    void Title(const FString& Content, float X, float Y, float Pixels, FLinearColor Color = Paper, bool Center = false) const
    {
        if (DisplayFont)
        {
            FCanvasTextItem Item(P(X, Y), FText::FromString(Content), DisplayFont, Color);
            Item.Scale = FVector2D(Pixels / 48.0f * Scale);
            Item.bCentreX = Center;
            Item.EnableShadow(FLinearColor(0, 0, 0, 0.8));
            Item.ShadowOffset = FVector2D(2, 3) * Scale;
            Canvas->DrawItem(Item);
        }
        else
        {
            FCanvasTextItem Item(P(X, Y), FText::FromString(Content), GEngine->GetLargeFont(), Color);
            Item.Scale = FVector2D(Pixels / 26.0f * Scale);
            Item.bCentreX = Center;
            Item.EnableShadow(FLinearColor(0, 0, 0, 0.8));
            Canvas->DrawItem(Item);
        }
    }

    void Rule(float X, float Y, float W, FLinearColor Color = Gold) const
    {
        Rect(X, Y, W, 2, Color);
        Diamond(X + W * 0.5f, Y + 1, 8, BrightGold);
    }

    // Stylised emblems: Rama's strung bow and Ravana's trishul.
    void Emblem(int32 Fighter, float CX, float CY, float R, FLinearColor Color) const
    {
        if (Fighter == 0)
        {
            FVector2D Previous;
            for (int32 Step = 0; Step <= 14; ++Step)
            {
                const float Angle = FMath::DegreesToRadians(-72.0f + Step * (144.0f / 14.0f));
                const FVector2D Point(CX + FMath::Cos(Angle) * R * 0.82f, CY + FMath::Sin(Angle) * R * 0.92f);
                if (Step > 0) { Line(Previous.X, Previous.Y, Point.X, Point.Y, 3.2f, Color); }
                Previous = Point;
            }
            const float Top = FMath::DegreesToRadians(-72.0f), Bottom = FMath::DegreesToRadians(72.0f);
            Line(CX + FMath::Cos(Top) * R * 0.82f, CY + FMath::Sin(Top) * R * 0.92f,
                 CX + FMath::Cos(Bottom) * R * 0.82f, CY + FMath::Sin(Bottom) * R * 0.92f, 1.6f, Color);
            Line(CX - R * 0.62f, CY, CX + R * 0.72f, CY, 2.6f, Color);
            Diamond(CX + R * 0.8f, CY, R * 0.13f, Color);
        }
        else
        {
            Line(CX, CY - R * 0.78f, CX, CY + R * 0.82f, 3.0f, Color);
            Line(CX - R * 0.44f, CY - R * 0.5f, CX - R * 0.44f, CY + R * 0.14f, 2.6f, Color);
            Line(CX + R * 0.44f, CY - R * 0.5f, CX + R * 0.44f, CY + R * 0.14f, 2.6f, Color);
            Line(CX - R * 0.44f, CY - R * 0.5f, CX - R * 0.2f, CY - R * 0.8f, 2.6f, Color);
            Line(CX + R * 0.44f, CY - R * 0.5f, CX + R * 0.2f, CY - R * 0.8f, 2.6f, Color);
            Line(CX - R * 0.52f, CY + R * 0.14f, CX + R * 0.52f, CY + R * 0.14f, 2.6f, Color);
            Diamond(CX, CY - R * 0.86f, R * 0.13f, Color);
        }
    }

    void Medallion(int32 Fighter, float CX, float CY, float R, bool Active) const
    {
        Circle(CX, CY, R + 6, FLinearColor(0.01, 0.006, 0.008, 0.92));
        Circle(CX, CY, R + 2, Active ? BrightGold : Gold);
        Circle(CX, CY, R - 2, FLinearColor(0.2, 0.085, 0.035, 1));
        Circle(CX, CY, R - 6, FLinearColor(0.06, 0.026, 0.018, 1));
        Emblem(Fighter, CX, CY, R - 9, Active ? BrightGold : Gold);
    }

    void HealthBar(float X, float Y, float W, float H, float HP, float Ghost, bool RightAligned) const
    {
        Rect(X - 8, Y - 8, W + 16, H + 16, FLinearColor(0, 0, 0, 0.55));
        Rect(X - 4, Y - 4, W + 8, H + 8, Gold);
        Rect(X - 2, Y - 2, W + 4, H + 4, FLinearColor(0.08, 0.04, 0.02, 1));
        Rect(X, Y, W, H, FLinearColor(0.05, 0.025, 0.02, 1));
        const float GhostW = W * FMath::Clamp(Ghost / 100.f, 0.f, 1.f);
        const float FillW = W * FMath::Clamp(HP / 100.f, 0.f, 1.f);
        if (GhostW > FillW)
        {
            Rect(RightAligned ? X + W - GhostW : X, Y, GhostW, H, FLinearColor(1.0, 0.9, 0.7, 0.78));
        }
        if (FillW > 0)
        {
            const float FX = RightAligned ? X + W - FillW : X;
            Gradient(FX, Y, FillW, H, FLinearColor(1.0, 0.82, 0.36, 1), FLinearColor(0.95, 0.42, 0.06, 1), true);
            Rect(FX, Y + 1, FillW, 3, FLinearColor(1.0, 0.96, 0.72, 0.85));
            Rect(FX, Y + H - 3, FillW, 3, FLinearColor(0.45, 0.12, 0.02, 0.7));
        }
        Diamond(X - 15, Y + H * 0.5f, 9, Gold);
        Diamond(X + W + 15, Y + H * 0.5f, 9, Gold);
    }

    void MeterBar(float X, float Y, float W, float H, float Meter, bool RightAligned) const
    {
        Rect(X - 3, Y - 3, W + 6, H + 6, FLinearColor(0, 0, 0, 0.6));
        Rect(X - 2, Y - 2, W + 4, H + 4, Bronze);
        Rect(X, Y, W, H, FLinearColor(0.05, 0.025, 0.02, 1));
        const float FillW = W * FMath::Clamp(Meter / 100.f, 0.f, 1.f);
        if (FillW > 0)
        {
            const float FX = RightAligned ? X + W - FillW : X;
            const bool Full = Meter >= 100.f;
            Gradient(FX, Y, FillW, H, Full ? FLinearColor(1.0, 0.95, 0.65, 1) : FLinearColor(1.0, 0.72, 0.28, 1),
                     Full ? FLinearColor(1.0, 0.62, 0.12, 1) : FLinearColor(0.85, 0.36, 0.06, 1), true);
        }
        for (int32 Tick = 1; Tick < 4; ++Tick)
        {
            Rect(X + W * Tick * 0.25f - 1, Y, 2, H, FLinearColor(0, 0, 0, 0.55));
        }
    }

    void Option(const FString& Label, int32 Index, int32 Selected, float X, float Y, float Width = 450) const
    {
        const bool Active = Index == Selected;
        if (Active)
        {
            Gradient(X, Y, Width, 56, FLinearColor(0.62, 0.12, 0.04, 0.92), FLinearColor(0.2, 0.03, 0.03, 0.35), false);
            Rect(X, Y, 5, 56, BrightGold);
            Diamond(X + 26, Y + 28, 8, BrightGold);
        }
        Text(Label, X + 44, Y + 14, 1.05f, Active ? BrightGold : Paper);
    }
};
}

void ALankaHUD::EnsureFont()
{
    if (DisplayFont) { return; }
    DisplayFace = LoadObject<UFontFace>(nullptr, TEXT("/Game/UI/Fonts/Cinzel_Regular.Cinzel_Regular"));
    if (!DisplayFace) { return; }
    DisplayFont = NewObject<UFont>(this);
    DisplayFont->FontCacheType = EFontCacheType::Runtime;
    DisplayFont->LegacyFontSize = 48;
    FTypefaceEntry Entry;
    Entry.Name = FName("Regular");
    Entry.Font = FFontData(DisplayFace);
    DisplayFont->GetMutableInternalCompositeFont().DefaultTypeface.Fonts.Add(Entry);
}

void ALankaHUD::DrawHUD()
{
    Super::DrawHUD();
    const ALankaMode* Mode = GetWorld()->GetAuthGameMode<ALankaMode>();
    if (!Canvas || !Mode || Mode->IsPortrait()) { return; }
    EnsureFont();
    const Match& MatchState = Mode->Battle;
    const Designer Draw(Canvas, DisplayFont);
    if (Mode->IsPreparingStage())
    {
        Draw.Rect(0, 0, 1920, 1080, FLinearColor(0.008f, 0.005f, 0.012f, 1));
        Draw.Title(TEXT("DHARMAYUDHA"), 960, 451, 110, Paper, true);
        Draw.Rule(690, 563, 540);
        Draw.Title(TEXT("ENTERING LANKA"), 960, 602, 41, Gold, true);
        return;
    }
    const Phase State = MatchState.State;
    const float Now = GetWorld()->GetTimeSeconds();
    const float Dt = FMath::Clamp(Now - LastHudTime, 0.0f, 0.1f);
    LastHudTime = Now;
    for (int32 Index = 0; Index < 2; ++Index)
    {
        const float HP = 100.f * MatchState.Units[Index].HP / MatchState.Units[Index].Style().Health;
        if (HP > GhostHP[Index]) { GhostHP[Index] = HP; }
        else { GhostHP[Index] = FMath::Max(HP, GhostHP[Index] - 26.0f * Dt); }
    }

    if (State == Phase::Menu || State == Phase::Select)
    {
        // Cinematic left panel fading into the live 3D scene.
        if (State == Phase::Menu) { Draw.Gradient(0, 0, 1040, 1080, FLinearColor(0.012, 0.007, 0.01, 0.95), FLinearColor(0.012, 0.007, 0.01, 0.0), false);
        }
        Draw.Gradient(0, 0, 1920, 130, FLinearColor(0, 0, 0, 0.6), FLinearColor(0, 0, 0, 0.0), true);
        Draw.Gradient(0, 900, 1920, 180, FLinearColor(0, 0, 0, 0.0), FLinearColor(0, 0, 0, 0.72), true);
        Draw.Rect(0, 0, 1920, 6, Gold);
        Draw.Rect(0, 1074, 1920, 6, Gold);
        if (State == Phase::Menu)
        {
            Draw.Title(TEXT("T H E   L A N K A   W A R"), 110, 124, 39, Gold);
        Draw.Title(TEXT("DHARMAYUDHA"), 104, 170, 136, Paper);
        Draw.Rule(110, 304, 640);
        Draw.Text(TEXT("A MYTHIC DUEL OF DHARMA AND ADHARMA"), 110, 342, 1.35f, Gold);
            const TCHAR* Options[] = {TEXT("DUEL"), TEXT("TRAINING"), TEXT("SETTINGS"), TEXT("EXIT")};
            for (int32 Index = 0; Index < 4; ++Index)
            {
                const float Y = 470 + Index * 78;
                const bool Selected = Mode->Cursor == Index;
                if (Selected)
                {
                    Draw.Gradient(100, Y, 560, 62, FLinearColor(0.62, 0.12, 0.04, 0.92), FLinearColor(0.2, 0.03, 0.03, 0.35), false);
                    Draw.Rect(100, Y, 5, 62, BrightGold);
                    Draw.Diamond(130, Y + 31, 9, BrightGold);
                }
                Draw.Title(Options[Index], 160, Y + 10, 51, Selected ? BrightGold : FLinearColor(1, 0.94, 0.82, 0.82));
            }
        }
        else
        {
            Draw.Title(TEXT("CHOOSE YOUR WARRIOR"), 960, 34, 76, Paper, true);
            if (!MatchState.Training)
            {
                const TCHAR* Levels[] = {TEXT("APPRENTICE"), TEXT("WARRIOR"), TEXT("EXPERT")};
                Draw.Title(FString::Printf(TEXT("%s"), MatchState.Versus ? TEXT("LOCAL VERSUS") : Levels[MatchState.Difficulty]), 960, 852, 30, BrightGold, true);
                Draw.Text(MatchState.Versus ? TEXT("P1 Keyboard     P2 Gamepad") : TEXT("TAB / Y    CPU level"), 960, 903, .82f, Paper, true);
            }
            Draw.Rule(660, 122, 600);
            for (int32 Index = 0; Index < 2; ++Index)
            {
                const bool Selected = Mode->PickSlot == Index;
                const float X = Index == 0 ? 28 : 1292;
                const float Y = 746;
                Draw.Rect(X, Y, 600, 256, FLinearColor(0.015, 0.008, 0.012, Selected ? 0.88 : 0.7));
                Draw.Frame(X, Y, 600, 256, 3, Selected ? BrightGold : Bronze);
                if (Selected)
                {
                    Draw.Rect(X, Y, 600, 5, BrightGold);
                    Draw.Rect(X, Y + 251, 600, 5, BrightGold);
                }
                Draw.Medallion(Index, X + 66, Y + 66, 44, Selected);
                Draw.Title(Names[MatchState.Units[Index].Hero], X + 128, Y + 22, 42, Selected ? BrightGold : Paper);
                Draw.Text(Epithets[MatchState.Units[Index].Hero], X + 130, Y + 90, 0.82f, Gold);
                Draw.Text(Weapons[MatchState.Units[Index].Hero], X + 130, Y + 114, 0.82f, Paper);
                for (int32 Stat = 0; Stat < 4; ++Stat)
                {
                    const float SY = Y + 150 + Stat * 25;
                    Draw.Text(StatNames[Stat], X + 34, SY, 0.72f, Gold);
                    for (int32 Pip = 0; Pip < 10; ++Pip)
                    {
                        Draw.Rect(X + 160 + Pip * 40, SY + 3, 32, 10,
                                  Pip < Stats[MatchState.Units[Index].Hero][Stat] ? (Selected ? BrightGold : Gold) : FLinearColor(0.16, 0.1, 0.07, 1));
                    }
                }
            }
            Draw.Text(TEXT("LEFT / RIGHT    Cycle fighter       UP / DOWN    Choose slot"),960,145,.82f,Paper,true);
            for (int32 Column = 0; Column < 2; ++Column)
            {
                const float Left = Column ? 1540.f : 60.f;
                Draw.Rect(Left,206,320,385,FLinearColor(.012,.008,.015,.8));
                Draw.Title(Column ? TEXT("LANKA") : TEXT("AYODHYA"),Left+160,232,31,Gold,true);
                for (int32 Row=0; Row<3; ++Row)
                {
                    const int32 Id = (Row == 1 ? 4 : Row == 2 ? 2 : 0) + Column;
                    const int32 Slot = MatchState.Units[0].Hero==Id ? 0 : MatchState.Units[1].Hero==Id ? 1 : -1;
                    const float Y=301+Row*88;
                    if (Slot>=0) { Draw.Rect(Left+10,Y,300,68,FLinearColor(.33,.08,.025,.92)); }
                    Draw.Title(Names[Id],Left+160,Y+17,29,Slot>=0 ? BrightGold : Paper,true);
                    if (Mode->PickSlot==Slot) { Draw.Frame(Left+10,Y,300,68,2,BrightGold); }
                }
            }
            if (!MatchState.Training) { Draw.Text(TEXT("V    CPU / Local versus"),960,941,.82f,Gold,true); }
            Draw.Gradient(760, 990, 400, 44, FLinearColor(0.62, 0.12, 0.04, 0.95), FLinearColor(0.25, 0.04, 0.03, 0.9), false);
            Draw.Frame(760, 990, 400, 44, 2, BrightGold);
            Draw.Title(TEXT("ENTER THE ARENA"), 960, 999, 26, BrightGold, true);
        }
        Draw.Text(TEXT("ARROWS / D-PAD   Navigate        ENTER / A   Select        ESC   Back"), 110, 1040, 0.78f, FLinearColor(1, 0.94, 0.82, 0.75));
        return;
    }

    if (State == Phase::Settings)
    {
        Draw.Rect(0, 0, 1920, 1080, FLinearColor(0.012, 0.007, 0.01, 0.93));
        Draw.Title(TEXT("SETTINGS"), 960, 44, 64, Paper, true);
        Draw.Rule(610, 132, 700);
        const TCHAR* Actions[] = {TEXT("Move left"), TEXT("Move right"), TEXT("Dodge"), TEXT("Crouch"),
            TEXT("Jab"), TEXT("Cross"), TEXT("Kick"), TEXT("Roundhouse"), TEXT("Special"),
            TEXT("Jump"), TEXT("Throw / break"), TEXT("Pause")};
        for (int32 Index = 0; Index < 14; ++Index)
        {
            const float Y = 166 + Index * 54;
            const TCHAR* Label = Index == 0 ? TEXT("GRAPHICS") : (Index == 13 ? TEXT("BACK") : Actions[Index - 1]);
            if (Mode->Cursor == Index)
            {
                Draw.Gradient(505, Y, 910, 48, FLinearColor(0.5, 0.09, 0.04, 0.9), FLinearColor(0.16, 0.03, 0.03, 0.5), false);
                Draw.Rect(505, Y, 4, 48, BrightGold);
            }
            Draw.Text(Label, 535, Y + 13, 0.95f, Mode->Cursor == Index ? BrightGold : Paper);
            if (Index == 0) { Draw.Text(Qualities[Mode->Quality], 950, Y + 13, 0.95f, Gold); }
            else if (Index < 13)
            {
                Draw.Text(Mode->Binding(Index - 1, false).GetDisplayName().ToString(), 950, Y + 13, 0.87f, Gold);
                Draw.Text(Mode->Binding(Index - 1, true).GetDisplayName().ToString(), 1130, Y + 13, 0.76f, Gold);
            }
        }
        Draw.Text(Mode->Rebinding != INDEX_NONE ? TEXT("Press a key or gamepad button") :
                  TEXT("ENTER / A   Change       ESC / B   Back       F11   Full screen"), 960, 1000, 0.85f, Paper, true);
        return;
    }

    // Combat HUD: top vignette, gilded health bars, medallions, ultimate meters and timer plaque.
    Draw.Gradient(0, 0, 1920, 200, FLinearColor(0, 0, 0, 0.66), FLinearColor(0, 0, 0, 0.0), true);
    for (int32 Index = 0; Index < 2; ++Index)
    {
        const Fighter& Unit = MatchState.Units[Index];
        const bool Right = Index == 1;
        const float X = Right ? 1010 : 150;
        constexpr float Width = 760;
        constexpr float Y = 56, Height = 30;
        const bool Charged = Unit.Meter >= 100;
        Draw.Medallion(Index, Right ? 1860 : 60, 82, 44, Charged);
        Draw.HealthBar(X, Y, Width, Height, 100.f * Unit.HP / Unit.Style().Health, GhostHP[Index], Right);
        const FString RoleLabel = MatchState.Demo || MatchState.Human != Index ?
            (MatchState.Training ? TEXT("PRACTICE") : MatchState.Versus ? TEXT("P2") : TEXT("CPU")) : TEXT("P1");
        Draw.Title(Names[MatchState.Units[Index].Hero], Right ? X + Width - 110 : X + 110, 88, 36, Paper, true);
        Draw.Text(RoleLabel, Right ? X + 70 : X + Width - 70, 99, 1.18f, Gold, true);
        const float MeterX = Right ? X + Width - 380 : X;
        Draw.MeterBar(MeterX, 136, 380, 10, static_cast<float>(Unit.Meter), Right);
        Draw.Title(Ultimates[MatchState.Units[Index].Hero], MeterX + 190, 150, 23,
                   Charged ? BrightGold : FLinearColor(0.72, 0.52, 0.26, 0.9), true);
        for (int32 Slot = 0; Slot < 2; ++Slot)
        {
            const float Marker = Right ? X + 158 + Slot * 24 : X + Width - 158 - Slot * 24;
            const bool Won = Unit.Wins > Slot;
            Draw.Diamond(Marker, 108, 8, Won ? BrightGold : FLinearColor(0.12, 0.07, 0.04, 0.9));
            Draw.Diamond(Marker, 108, 4, Won ? FLinearColor(0.55, 0.28, 0.05, 1) : FLinearColor(0.32, 0.22, 0.12, 1));
        }
    }

    // Central timer plaque.
    Draw.Rect(902, 34, 116, 96, FLinearColor(0, 0, 0, 0.55));
    Draw.Rect(908, 40, 104, 84, FLinearColor(0.03, 0.016, 0.02, 0.94));
    Draw.Frame(908, 40, 104, 84, 3, Gold);
    Draw.Rect(908, 40, 104, 5, BrightGold);
    Draw.Rect(908, 119, 104, 5, BrightGold);
    Draw.Diamond(960, 40, 7, BrightGold);
    Draw.Diamond(960, 124, 7, BrightGold);
    Draw.Title(MatchState.Training ? TEXT("TRAIN") : FString::FromInt((MatchState.Timer + 59) / 60),
               960, MatchState.Training ? 59 : 38, MatchState.Training ? 38 : 93, Paper, true);
    if (!MatchState.Training)
    {
        Draw.Text(FString::Printf(TEXT("ROUND %d"), 1 + MatchState.Units[0].Wins + MatchState.Units[1].Wins), 960, 132, 1.15f, Gold, true);
    }

    // Combo counters.
    for (int32 Index = 0; Index < 2; ++Index)
    {
        const Fighter& Unit = MatchState.Units[Index];
        if (Unit.Chain >= 2 && State == Phase::Fight)
        {
            const float X = Index == 0 ? 150 : 1770;
            Draw.Title(FString::FromInt(Unit.Chain), X, 214, 84, BrightGold, true);
            Draw.Title(TEXT("HIT COMBO"), X, 300, 24, Paper, true);
        }
    }

    // Impact feedback (COUNTER, GUARD, WALL HIT, throw break).
    if (Mode->FlashSeconds > 0 && !Mode->Feedback.IsEmpty())
    {
        const float Alpha = FMath::Clamp(Mode->FlashSeconds / 0.5f, 0.0f, 1.0f);
        Draw.Title(Mode->Feedback, 960, 198, 42, FLinearColor(1.0, 0.86, 0.5, Alpha), true);
    }

    // Round announcements with a short scale-in.
    FString Announce;
    if (State == Phase::Intro)
    {
        Announce = MatchState.Countdown > 30 ? FString::Printf(TEXT("ROUND %d"), 1 + MatchState.Units[0].Wins + MatchState.Units[1].Wins) : TEXT("FIGHT!");
    }
    else if (State == Phase::RoundEnd)
    {
        Announce = MatchState.Timer ? TEXT("K.O.") : TEXT("TIME");
    }
    if (Announce != LastAnnounce) { LastAnnounce = Announce; AnnounceAge = 0.0f; }
    AnnounceAge += Dt;
    if (!Announce.IsEmpty())
    {
        const float Pop = 1.0f + 0.3f * FMath::Exp(-AnnounceAge * 9.0f);
        const float Alpha = FMath::Clamp(AnnounceAge * 8.0f, 0.0f, 1.0f);
        Draw.Gradient(0, 360, 1920, 190, FLinearColor(0, 0, 0, 0.0), FLinearColor(0, 0, 0, 0.6 * Alpha), true);
        Draw.Gradient(0, 550, 1920, 190, FLinearColor(0, 0, 0, 0.6 * Alpha), FLinearColor(0, 0, 0, 0.0), true);
        Draw.Rect(560, 396, 800, 2, FLinearColor(Gold.R, Gold.G, Gold.B, Alpha));
        Draw.Rect(560, 548, 800, 2, FLinearColor(Gold.R, Gold.G, Gold.B, Alpha));
        Draw.Diamond(960, 397, 8, FLinearColor(BrightGold.R, BrightGold.G, BrightGold.B, Alpha));
        Draw.Diamond(960, 549, 8, FLinearColor(BrightGold.R, BrightGold.G, BrightGold.B, Alpha));
        Draw.Title(Announce, 960, 408, 100 * Pop, FLinearColor(1.0, 0.86, 0.5, Alpha), true);
    }

    // Special and ultimate callouts.
    for (int32 Index = 0; Index < 2; ++Index)
    {
        const Duel::Move Attack = MatchState.Units[Index].Current;
        if (IsUltimate(Attack) && State == Phase::Fight)
        {
            Draw.Gradient(0, 890, 1920, 120, FLinearColor(0, 0, 0, 0.0), FLinearColor(0, 0, 0, 0.74), true);
            Draw.Title(Ultimates[MatchState.Units[Index].Hero], 960, 912, 58, BrightGold, true);
            Draw.Rect(700, 984, 520, 2, Gold);
            Draw.Diamond(960, 985, 7, BrightGold);
            Draw.Text(Epithets[MatchState.Units[Index].Hero],
                      960, 996, 0.85f, Gold, true);
        }
        else if (Attack >= Duel::Move::Agneyastra && !IsUltimate(Attack))
        {
            Draw.Title(UTF8_TO_TCHAR(Data(Attack).Name), Index == 0 ? 420 : 1500, 940, 34, Gold, true);
        }
    }

    if (MatchState.Training && State == Phase::Fight)
    {
        const auto& Unit = MatchState.Units[MatchState.Human];
        if (Unit.Current != Duel::Move::None)
        {
            const auto& Timing = Unit.Timing();
            const auto Line = FString::Printf(TEXT("%s     FRAME %d     START %d     ACTIVE %d     RECOVERY %d     STOP %d"),
                UTF8_TO_TCHAR(Timing.Name), Unit.Frame, Timing.Startup, Timing.Active, Timing.Recovery, MatchState.Freeze);
            Draw.Rect(492, 914, 936, 53, FLinearColor(.012,.008,.018,.82));
            Draw.Text(Line, 960, 930, .84f, Unit.Active() ? BrightGold : Paper, true);
        }
        Draw.Text(TEXT("U / I  Punch     J / K  Kick     H  Throw     L  Special     SPACE  Jump     ESC  Pause"),
                  960, 1012, 0.82f, FLinearColor(1, 0.94, 0.82, 0.85), true);
    }

    if (State == Phase::Pause || State == Phase::Finish)
    {
        Draw.Rect(0, 0, 1920, 1080, FLinearColor(0.012, 0.007, 0.01, 0.82));
        const FString Title = State == Phase::Pause ? TEXT("PAUSED") :
            FString(Names[MatchState.Units[MatchState.Winner == 1 ? 1 : 0].Hero]) + TEXT(" WINS");
        if (State == Phase::Finish)
        {
            Draw.Title(TEXT("V I C T O R Y"), 960, 236, 28, Gold, true);
        }
        Draw.Title(Title, 960, 286, 96, Paper, true);
        Draw.Rule(660, 430, 600);
        const TCHAR* Options[] = {State == Phase::Pause ? TEXT("RESUME") : TEXT("REMATCH"), TEXT("MAIN MENU")};
        for (int32 Row = 0; Row < 2; ++Row)
        {
            const float Y = 500 + Row * 76;
            const bool Selected = Mode->Cursor == Row;
            if (Selected)
            {
                Draw.Gradient(710, Y, 500, 60, FLinearColor(0.62, 0.12, 0.04, 0.92), FLinearColor(0.2, 0.03, 0.03, 0.35), false);
                Draw.Rect(710, Y, 5, 60, BrightGold);
                Draw.Diamond(738, Y + 30, 8, BrightGold);
            }
            Draw.Title(Options[Row], 960, Y + 14, 34, Selected ? BrightGold : Paper, true);
        }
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
        for (int32 Index = 0; Index < 4; ++Index) { if (InRow(100, 470 + Index * 78, 560, 62)) { return Index; } }
        break;
    case Phase::Select:
        for (int32 Index = 0; Index < 2; ++Index)
        {
            if (InRow(Index == 0 ? 28 : 1292,746,600,256)) { return Index; }
            for (int32 Row=0; Row<3; ++Row)
            {
                if (InRow(Index ? 1550 : 70,301+88*Row,300,68)) { return 3+(Row==1 ? 4 : Row==2 ? 2 : 0)+Index; }
            }
        }
        if (InRow(760, 990, 400, 44)) { return 2; }
        break;
    case Phase::Settings:
        for (int32 Index = 0; Index < 14; ++Index) { if (InRow(505, 166 + Index * 54, 910, 48)) { return Index; } }
        break;
    case Phase::Pause:
    case Phase::Finish:
        for (int32 Index = 0; Index < 2; ++Index) { if (InRow(710, 500 + Index * 76, 500, 60)) { return Index; } }
        break;
    default: break;
    }
    return INDEX_NONE;
}
