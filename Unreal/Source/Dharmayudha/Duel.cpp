#include "Duel.h"

#include <algorithm>
#include <cmath>
#include <iterator>

namespace Duel
{
namespace
{
constexpr int Sign(double Value) { return (Value > 0) - (Value < 0); }
int RoundDamage(double Value) { return static_cast<int>(std::lround(Value)); }
float Chance(std::mt19937& Random) { return std::generate_canonical<float, 24>(Random); }
}
const Attack& Data(Move Which)
{
    static constexpr Attack Moves[] = {
        {"", "", 0, 0, 0, 0, 0, Height::Mid, 0},
        {"Jab", "Lead_Jab", 8, 4, 10, 119, 6, Height::High, 20},
        {"Cross", "Cross_Punch", 11, 4, 14, 134, 10, Height::Mid, 19},
        {"Hook", "Hook", 14, 5, 13, 126, 13, Height::High, 18},
        {"Kick", "Mma_Kick", 14, 5, 15, 161, 12, Height::Mid, 18},
        {"Roundhouse", "Roundhouse_Kick", 18, 6, 19, 182, 16, Height::High, 21},
        {"Sweep", "Leg_Sweep", 17, 6, 20, 166, 12, Height::Low, 29},
        {"Launcher", "Surprise_Uppercut", 15, 5, 18, 130, 12, Height::Mid, 30},
        {"Throw", "Livershot_Knockdown", 11, 3, 25, 115, 19, Height::Grab, 35},
        {"Agneyastra", "Standing_Draw_Arrow", 28, 1, 16, 0, 14, Height::Mid, 19},
        {"Varunastra", "Standing_Draw_Arrow", 32, 1, 19, 0, 10, Height::Low, 31},
        {"Brahmastra", "Standing_Draw_Arrow", 46, 1, 21, 0, 42, Height::Mid, 43},
        {"Chandrahasa", "Great_Sword_Casting", 23, 6, 24, 245, 20, Height::Mid, 26},
        {"Quake", "Great_Sword_Casting", 29, 7, 27, 335, 16, Height::Low, 34},
        {"Nightfall", "Great_Sword_Casting", 42, 9, 29, 500, 44, Height::Mid, 48},
    };
    return Moves[static_cast<std::uint8_t>(Which)];
}

bool IsUltimate(Move Which)
{
    return Which == Move::Brahmastra || Which == Move::Nightfall;
}

void Fighter::Reset(int Index)
{
    const int PreviousWins = Wins;
    *this = Fighter{};
    Wins = PreviousWins;
    Facing = 1 - Index * 2;
    Position.X = -165 * Facing;
}

void Fighter::Tick(const Fighter& Opponent, int Index, Input Controls)
{
    const Move Command = Controls.Command;
    if (Command != Move::None)
    {
        Buffer = Command;
        TTL = 9;
        if (Command == Move::Throw) { Escape = 12; }
        if (Controls.Walk == Facing && Command == Move::Cross) { Buffer = Move::Launch; }
        if (Controls.Walk == Facing && Command == Move::Jab) { Buffer = Move::Hook; }
        if (Controls.Crouch && (Command == Move::Kick || Command == Move::Round)) { Buffer = Move::Sweep; }
        if (Command == Move::Special)
        {
            static constexpr Move Specials[2][3] = {
                {Move::Agneyastra, Move::Varunastra, Move::Brahmastra},
                {Move::Chandrahasa, Move::Quake, Move::Nightfall}
            };
            Buffer = Specials[Index][Meter >= 100 ? 2 : static_cast<int>(Controls.Crouch)];
        }
    }
    Escape = std::max(0, Escape - 1);
    TTL = std::max(0, TTL - 1);
    Position.Z = std::max(0.0, Position.Z + Vertical);
    Vertical = Position.Z > 0 ? Vertical - 0.8f : 0;
    Walk = 0;
    if (Stun || Block)
    {
        Stun = std::max(0, Stun - 1);
        Block = std::max(0, Block - 1);
        if (!Stun) { Down = false; }
        return;
    }
    if (Current != Move::None)
    {
        const Attack& AttackData = Data(Current);
        ++Frame;
        const bool Cancel = Spent && Frame > AttackData.Startup + AttackData.Active && TTL &&
            Buffer != Current && (Current == Move::Jab || Current == Move::Cross ||
                                  Current == Move::Launch || Current == Move::Hook);
        if (!Cancel && Frame < AttackData.Startup + AttackData.Active + AttackData.Recovery) { return; }
        Current = Move::None;
    }
    Facing = Opponent.Position.X > Position.X ? 1 : -1;
    Low = Controls.Crouch && Position.Z == 0;
    Guard = Controls.Walk == -Facing && Position.Z == 0;
    if (TTL)
    {
        TTL = 0;
        if (Buffer == Move::Jump)
        {
            if (Position.Z == 0) { Vertical = 11.5f; }
        }
        else
        {
            Current = Buffer;
            if (IsUltimate(Current)) { Meter = 0; }
            Spent = false;
            Guard = false;
            Frame = 0;
            return;
        }
    }
    Walk = Controls.Walk;
    Position.X += Walk * (Index == 0 ? 6.1 : 5.2) * (Low ? 0.42 : 1.0);
    Position.Y = std::clamp(Position.Y + Controls.Step * 4.7, -87.0, 87.0);
}

bool Fighter::Active() const
{
    if (Current == Move::None || Spent || Stun) { return false; }
    const Attack& AttackData = Data(Current);
    return Frame >= AttackData.Startup && Frame < AttackData.Startup + AttackData.Active;
}

Result Fighter::Receive(Fighter& Source, Move Which)
{
    const Attack& AttackData = Data(Which);
    const Height Level = AttackData.Level;
    if ((Level == Height::High && Low) || ((Level == Height::Low || Level == Height::Grab) && Position.Z > 15))
    {
        return Result::Miss;
    }
    if (Level == Height::Grab && (Low || Escape)) { return Result::Escape; }
    const auto Direction = Sign(Position.X - Source.Position.X);
    if ((Guard || Block) && ((Level == Height::Low && Low) || (Level == Height::Mid && !Low) || Level == Height::High))
    {
        Block = 9;
        Position.X += Direction * 13;
        Meter = std::min(100, Meter + 7);
        return Result::Guard;
    }
    const bool Counter = Current != Move::None && Frame < Data(Current).Startup;
    Source.Chain = Stun || Position.Z > 0 ? Source.Chain + 1 : 1;
    const int Damage = std::max(1, RoundDamage(AttackData.Damage * (Counter ? 1.25 : 1.0) *
        std::max(0.5, 1.0 - 0.09 * (Source.Chain - 1))));
    HP = std::max(0, HP - Damage);
    Meter = std::min(100, Meter + Damage * 2);
    if (!IsUltimate(Which)) { Source.Meter = std::min(100, Source.Meter + Damage); }
    Stun = AttackData.Stun + (Counter ? 6 : 0);
    Current = Move::None;
    Guard = Low = false;
    Block = 0;
    Down = Stun >= 29 && Which != Move::Launch;
    if (Which == Move::Launch) { Vertical = 12.8f; }
    else if (Position.Z > 0) { Vertical = 6.6f; }
    Position.X += Direction * (Damage >= 15 ? 52 : 12);
    if (std::abs(Position.X) >= 590 && Damage >= 12)
    {
        Stun += 12;
        return Result::Wall;
    }
    return Counter ? Result::Counter : Result::Hit;
}

void Match::Menu()
{
    State = Phase::Menu;
    Shots.clear();
    Contacts.clear();
    for (int Index = 0; Index < 2; ++Index) { Units[Index].Reset(Index); }
}

void Match::Start(int Seed)
{
    Random.seed(Seed);
    Ticks = Hits = ShotsFired = 0;
    Units[0].Wins = Units[1].Wins = 0;
    Round();
}

void Match::Round()
{
    for (int Index = 0; Index < 2; ++Index) { Units[Index].Reset(Index); }
    Shots.clear();
    Contacts.clear();
    Timer = 3600;
    Countdown = 95;
    Freeze = StepFrames = 0;
    Winner = NoWinner;
    State = Phase::Intro;
}

void Match::Sidestep()
{
    StepFrames = 15;
    StepDirection = Units[Human].Position.Y < 0 ? 1 : -1;
}

Input Match::Think(int Index)
{
    const Fighter& Unit = Units[Index];
    const Fighter& Other = Units[1 - Index];
    const double Distance = std::abs(Unit.Position.X - Other.Position.X);
    const double Depth = Other.Position.Y - Unit.Position.Y;
    Input Controls;
    Controls.Step = std::abs(Depth) > 19 ? static_cast<int>(Sign(Depth)) : 0;
    Controls.Walk = Distance > 106 ? Unit.Facing : 0;
    if (Other.Current != Move::None && Distance < 230 && (Ticks / 18 + Index) % 3 == 0) { Controls.Walk = -Unit.Facing; }
    if (Ticks % 9 == Index && !Unit.Stun && Unit.Current == Move::None && Chance(Random) < 0.52f)
    {
        constexpr Move Options[] = {Move::Jab, Move::Cross, Move::Kick, Move::Round, Move::Throw, Move::Special};
        if (Distance < 140) { Controls.Command = Options[std::uniform_int_distribution<int>(0, static_cast<int>(std::size(Options)) - 1)(Random)]; }
        else if (Distance < (Index == 0 ? 600 : 230) && Chance(Random) < 0.4f) { Controls.Command = Move::Special; }
    }
    return Controls;
}

bool Match::Impact(int Owner, Move Which)
{
    Fighter& Source = Units[Owner];
    Fighter& Target = Units[1 - Owner];
    const Result Outcome = Target.Receive(Source, Which);
    if (Outcome == Result::Miss) { return false; }
    ++Hits;
    const bool Defended = Outcome == Result::Escape || Outcome == Result::Guard;
    Freeze = Data(Which).Damage >= 18 && !Defended ? 6 : 3;
    Contacts.push_back({Target.Position + Point(-Source.Facing * 23, -26, Data(Which).Level == Height::Low ? 39 : 121),
                  Which, Outcome, Owner});
    return true;
}

void Match::Tick(Input Controls)
{
    Contacts.clear();
    if (State == Phase::Intro)
    {
        if (--Countdown <= 0) { State = Phase::Fight; }
        return;
    }
    if (State == Phase::RoundEnd)
    {
        if (--Countdown <= 0)
        {
            if (Winner != NoWinner && Units[Winner].Wins == 2) { State = Phase::Finish; }
            else { Round(); }
        }
        return;
    }
    if (State != Phase::Fight) { return; }
    if (Freeze > 0) { --Freeze; return; }
    ++Ticks;
    if (!Training) { --Timer; }
    if (StepFrames > 0) { --StepFrames; Controls.Step = StepDirection; }
    for (int Index = 0; Index < 2; ++Index)
    {
        Units[Index].Tick(Units[1 - Index], Index, Demo || (Index != Human && !Training) ?
                          Think(Index) : (Index == Human ? Controls : Input{}));
    }

    Fighter& A = Units[0];
    Fighter& B = Units[1];
    const Point Delta = B.Position - A.Position;
    if (std::abs(Delta.Y) < 48 && std::abs(Delta.X) < 89 && std::abs(Delta.Z) < 82)
    {
        const double Center = std::clamp((A.Position.X + B.Position.X) * 0.5, -555.0, 555.0);
        const double HalfGap = Delta.X >= 0 ? 44.5 : -44.5;
        A.Position.X = Center - HalfGap;
        B.Position.X = Center + HalfGap;
    }
    for (int Index = 0; Index < 2; ++Index)
    {
        Fighter& Source = Units[Index];
        if (!Source.Active()) { continue; }
        const Attack& AttackData = Data(Source.Current);
        if (AttackData.Reach == 0)
        {
            Source.Spent = true;
            Shots.push_back({Source.Position + Point(Source.Facing * 93, 0, 147),
                       Index, Source.Facing, ++ShotsFired, Source.Current});
            continue;
        }
        const Point Offset = Units[1 - Index].Position - Source.Position;
        if (std::abs(Offset.Y) < (AttackData.Reach > 300 ? 180 : 59) && Offset.X * Source.Facing >= 0 &&
            std::abs(Offset.X) <= AttackData.Reach && Offset.Z < 118)
        {
            Source.Spent = Impact(Index, Source.Current);
        }
    }
    for (std::size_t Index = 0; Index < Shots.size();)
    {
        Shot& Projectile = Shots[Index];
        Projectile.Tip.X += Projectile.Direction * 21;
        if (Projectile.Which == Move::Varunastra)
        {
            Projectile.Tip.Z = std::max(42.0, Projectile.Tip.Z - 18);
        }
        const Point Offset = Units[1 - Projectile.Owner].Position - Projectile.Tip;
        const bool Touch = std::abs(Offset.X) < 37 && std::abs(Offset.Y) < 40 && Offset.Z <= 0 && Offset.Z >= -196;
        if (Touch) { Impact(Projectile.Owner, Projectile.Which); }
        if (Touch || std::abs(Projectile.Tip.X) > 700) { Shots.erase(Shots.begin() + Index); }
        else { ++Index; }
    }
    A.Position.X = std::clamp(A.Position.X, -600.0, 600.0);
    B.Position.X = std::clamp(B.Position.X, -600.0, 600.0);

    if (!A.HP || !B.HP || !Timer)
    {
        if (Training) { Round(); return; }
        Winner = A.HP == B.HP ? NoWinner : (A.HP > B.HP ? 0 : 1);
        if (Winner != NoWinner) { ++Units[Winner].Wins; }
        Countdown = 135;
        State = Phase::RoundEnd;
    }
}
}
