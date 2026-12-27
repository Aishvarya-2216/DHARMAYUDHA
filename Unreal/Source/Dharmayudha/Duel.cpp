#include "Duel.h"

#include <algorithm>
#include <array>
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
        {"", "", 0, 0, 0, 0, 0, Height::Mid, 0, 0, 0, 0, 0, 0},
        {"Jab", "Lead_Jab", 8, 4, 10, 119, 6, Height::High, 20, 78, 152, 52, 36, 38},
        {"Cross", "Cross_Punch", 11, 4, 14, 134, 10, Height::Mid, 19, 92, 138, 58, 46, 42},
        {"Hook", "Hook", 14, 5, 13, 126, 13, Height::High, 18, 88, 152, 58, 40, 48},
        {"Kick", "Mma_Kick", 14, 5, 15, 161, 12, Height::Mid, 18, 104, 118, 62, 52, 44},
        {"Roundhouse", "Roundhouse_Kick", 18, 6, 19, 182, 16, Height::High, 21, 118, 158, 74, 48, 54},
        {"Sweep", "Leg_Sweep", 17, 6, 20, 166, 12, Height::Low, 29, 86, 26, 80, 26, 52},
        {"Launcher", "Surprise_Uppercut", 15, 5, 18, 130, 12, Height::Mid, 30, 82, 130, 54, 62, 44},
        {"Throw", "Livershot_Knockdown", 11, 3, 25, 115, 19, Height::Grab, 35, 62, 130, 40, 52, 40},
        {"Agneyastra", "Standing_Draw_Arrow", 28, 1, 16, 0, 14, Height::Mid, 19, 0, 0, 0, 0, 0},
        {"Varunastra", "Standing_Draw_Arrow", 32, 1, 19, 0, 10, Height::Low, 31, 0, 0, 0, 0, 0},
        {"Brahmastra", "Standing_Draw_Arrow", 46, 1, 21, 0, 42, Height::Mid, 43, 0, 0, 0, 0, 0},
        {"Chandrahasa", "Great_Sword_Casting", 23, 6, 24, 245, 20, Height::Mid, 26, 150, 140, 110, 70, 58},
        {"Quake", "Great_Sword_Casting", 29, 7, 27, 335, 16, Height::Low, 34, 180, 26, 170, 34, 120},
        {"Nightfall", "Great_Sword_Casting", 42, 9, 29, 500, 44, Height::Mid, 48, 250, 140, 260, 80, 100},
    };
    return Moves[static_cast<std::uint8_t>(Which)];
}

bool IsUltimate(Move Which)
{
    return Which == Move::Brahmastra || Which == Move::Nightfall;
}

const Attack& Fighter::Timing() const
{
    // Attack02 has an earlier contact landmark. Leave two ticks of stun
    // after the earliest second hit (26 - 6 active ticks - 18 startup).
    static const Attack Second = [] {
        Attack Value = Data(Move::Chandrahasa);
        Value.Startup = 18;
        return Value;
    }();
    static const auto Styles = [] {
        std::array<std::array<Attack, 16>, HeroCount> Attacks{};
        for (int HeroIndex = 0; HeroIndex < HeroCount; ++HeroIndex)
        {
            for (int Id = 0; Id < 16; ++Id)
            {
                auto& A = Attacks[HeroIndex][Id];
                A = Id == 15 ? Second : Data(static_cast<Move>(Id));
                if (Id == 0) { continue; }
                A.Reach *= Roster[HeroIndex].Reach;
                A.HitX *= Roster[HeroIndex].Reach;
                if (HeroIndex == Lakshmana) { A.Startup -= 2; A.Recovery -= 2; }
                if (HeroIndex == Kumbhakarna) { A.Startup += 3; A.Recovery += 3; }
                if (HeroIndex == Hanuman && Id == int(Move::Nightfall)) { A.Startup = 35; }
                if (HeroIndex == Lakshmana && Id == int(Move::Brahmastra)) { A.Startup = 31; A.Recovery = 15; }
                if (HeroIndex == Meghnad && Id == int(Move::Brahmastra)) { A.Startup = 50; }
            }
        }
        return Attacks;
    }();
    return Styles[Hero][Followup && Current == Move::Chandrahasa ? 15 : int(Current)];
}

Box HurtBox(const Fighter& Unit)
{
    const double HalfHeight = Unit.Low ? 46.0 : 89.0;
    return {Unit.Position + Point{0, 0, HalfHeight}, {34, 42, HalfHeight - 24}};
}

Box StrikeBox(const Fighter& Unit)
{
    const Attack& Strike = Unit.Timing();
    // Limit the forward edge so a torso centre beyond authored reach
    // cannot register just because both half-extents were added.
    if (Strike.Reach == 0) { return {Unit.Position, {}}; }
    const double Near = Strike.HitX - Strike.HalfX;
    const double Far = Unit.Current == Move::Chandrahasa ? Strike.Reach - 34.0 : Strike.HitX + Strike.HalfX;
    return {Unit.Position + Point{Unit.Facing * (Near + Far) * .5, 0, Strike.HitZ},
            {(Far - Near) * .5, Strike.HalfY, Strike.HalfZ}};
}

bool Box::Overlaps(const Box& Other) const
{
    const Point Delta = Center - Other.Center;
    return std::abs(Delta.X) <= Half.X + Other.Half.X &&
           std::abs(Delta.Y) <= Half.Y + Other.Half.Y &&
           std::abs(Delta.Z) <= Half.Z + Other.Half.Z;
}

void Fighter::Reset(int Index)
{
    const int PreviousWins = Wins;
    const int Identity = Hero;
    *this = Fighter{};
    Hero = Identity;
    HP = Style().Health;
    Wins = PreviousWins;
    Facing = 1 - Index * 2;
    Position.X = -165 * Facing;
}

void Fighter::Tick(const Fighter& Opponent, int Index, Input Controls)
{
    (void)Index;
    const Move Command = Controls.Command;
    if (Controls.Dodge)
    {
        DodgeTTL = 9;
        TTL = 0;
    }
    else if (Command != Move::None)
    {
        DodgeTTL = 0;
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
            // A damaging first slash can fill the meter mid-string. Preserve
            // the follow-up command without spending the newly earned super.
            const bool Repeat = Current == Move::Chandrahasa && Confirmed && !Followup &&
                !Controls.Crouch && Frame < Timing().Startup + Timing().Active + 4;
            Buffer = Repeat ? Move::Chandrahasa : Specials[Style().Archer ? 0 : 1][Meter >= 100 ? 2 : static_cast<int>(Controls.Crouch)];
        }
    }
    DodgeTTL = std::max(0, DodgeTTL - 1);
    Escape = std::max(0, Escape - 1);
    TTL = std::max(0, TTL - 1);
    Position.Z = std::max(0.0, Position.Z + Vertical);
    Vertical = Position.Z > 0 ? Vertical - 0.8f : 0;
    Walk = 0;
    if (BindFrames) { --BindFrames; }
    if (Stun || Block)
    {
        Stun = std::max(0, Stun - 1);
        Block = std::max(0, Block - 1);
        GuardAge = 0;
        if (!Stun) { Down = false; }
        return;
    }
    // Directional dodge (CombatGameplay concept): the fighter slips across the fighting
    // lanes and is invulnerable for the opening two thirds of the move.
    if (DodgeTTL && Current == Move::None && !Dodge) { BeginDodge(); }
    if (Dodge > 0)
    {
        --Dodge;
        Position.X += DodgeX;
        Position.Y = std::clamp(Position.Y + DodgeY, -87.0, 87.0);
        GuardAge = 0;
        return;
    }
    if (Current != Move::None)
    {
        const Attack& AttackData = Timing();
        ++Frame;
        if (Current == Move::Nightfall && Frame <= AttackData.Startup)
        {
            if (Hero == Hanuman)
            {
                const double T = double(Frame)/AttackData.Startup;
                Position.Z = 4.*134.*T*(1.-T);
                Vertical = 0;
            }
            if (Hero == Hanuman || (Hero == Kumbhakarna && Frame > 8 && Frame < 33))
            {
                const double Gap=(Opponent.Position.X-Position.X)*Facing;
                Position.X += Facing*std::clamp(Gap-132.,0.,Hero==Hanuman ? 4.5 : 6.0);
            }
        }
        // Motion warping (MotionCombatSystem concept): during startup the attacker
        // homes toward the opponent, but only within a short window and a capped
        // per-attack budget so fighters cannot be dragged across the arena.
        if (Frame < AttackData.Startup && AttackData.Reach > 0)
        {
            const double Gap = (Opponent.Position.X - Position.X) * Facing;
            const double Optimal = AttackData.Reach * 0.78;
            const double Budget = AttackData.Reach * 0.3;
            if (Gap > Optimal && Gap < AttackData.Reach * 1.15 && Warped < Budget &&
                std::abs(Opponent.Position.Y - Position.Y) < 60)
            {
                const double Step = std::min(std::min(2.6, Gap - Optimal), Budget - Warped);
                Position.X += Facing * Step;
                Warped += Step;
            }
        }
        const int RecoveryFrame = Frame - AttackData.Startup - AttackData.Active;
        const bool SwordChain = Current == Move::Chandrahasa && !Followup && Spent && Confirmed &&
            RecoveryFrame >= 0 && RecoveryFrame < 5 && TTL && Buffer == Move::Chandrahasa;
        const bool Cancel = SwordChain || (Spent && Frame > AttackData.Startup + AttackData.Active && TTL &&
            Buffer != Current && (Current == Move::Jab || Current == Move::Cross ||
                                  Current == Move::Launch || Current == Move::Hook));
        if (!Cancel && Frame < AttackData.Startup + AttackData.Active + AttackData.Recovery) { return; }
        Followup = SwordChain;
        Current = Move::None;
    }
    Facing = Opponent.Position.X > Position.X ? 1 : -1;
    if (DodgeTTL) { BeginDodge(); return; }
    Low = Controls.Crouch && Position.Z == 0;
    Guard = Controls.Walk == -Facing && Position.Z == 0;
    // Just-guard window: the first frames after raising guard can parry.
    GuardAge = Guard ? std::min(GuardAge + 1, 99) : 0;
    if (TTL)
    {
        TTL = 0;
        if (Buffer == Move::Jump)
        {
            if (Position.Z == 0) { Vertical = Hero == Hanuman ? 14.f : Hero == Kumbhakarna ? 10.f : 11.5f; }
        }
        else
        {
            Current = Buffer;
            if (IsUltimate(Current)) { Meter = 0; }
            Confirmed = Spent = false;
            Guard = false;
            Frame = 0;
            Warped = 0;
            return;
        }
    }
    Walk = Controls.Walk;
    Position.X += Walk * Style().Speed * (Low ? 0.42 : 1.0);
    Position.Y = std::clamp(Position.Y + Controls.Step * 4.7, -87.0, 87.0);
}

bool Fighter::Active() const
{
    if (Current == Move::None || Spent || Stun) { return false; }
    const Attack& AttackData = Timing();
    return Frame >= AttackData.Startup && Frame < AttackData.Startup + AttackData.Active;
}

bool Fighter::Invulnerable() const
{
    return Dodge >= 6;
}

Result Fighter::Receive(Fighter& Source, Move Which)
{
    const Attack& AttackData = Data(Which);
    const Height Level = AttackData.Level;
    if (Invulnerable()) { return Result::Miss; }
    if ((Level == Height::High && Low) || ((Level == Height::Low || Level == Height::Grab) && Position.Z > 15))
    {
        return Result::Miss;
    }
    if (Level == Height::Grab && (Low || Escape)) { return Result::Escape; }
    const auto Direction = Sign(Position.X - Source.Position.X);
    if ((Guard || Block) && ((Level == Height::Low && Low) || (Level == Height::Mid && !Low) || Level == Height::High))
    {
        // Parry (Unreal-Melee-Combat-System concept): guarding in the first instants
        // turns the strike around, stunning the attacker and awarding meter.
        if (Guard && !Block && GuardAge <= Style().ParryFrames)
        {
            Block = 9;
            Position.X += Direction * 6;
            Meter = std::min(100, Meter + 18);
            Source.Stun = std::max(Source.Stun, 14);
            Source.StunDuration = Source.Stun;
            Source.Followup = false;
            Source.Current = Move::None;
            Source.Frame = 0;
            return Result::Parry;
        }
        Block = 9;
        Position.X += Direction * 13;
        Meter = std::min(100, Meter + 7);
        return Result::Guard;
    }
    const bool Counter = Current != Move::None && Frame < Timing().Startup;
    Source.Chain = Stun || Position.Z > 0 ? Source.Chain + 1 : 1;
    const int Damage = std::max(1, RoundDamage(AttackData.Damage * Source.Style().Power * (Counter ? 1.25 : 1.0) *
        std::max(0.5, 1.0 - 0.09 * (Source.Chain - 1))));
    HP = std::max(0, HP - Damage);
    Meter = std::min(100, Meter + Damage * 2);
    if (!IsUltimate(Which)) { Source.Meter = std::min(100, Source.Meter + Damage); }
    const bool Bound = Which == Move::Brahmastra && Source.Hero == Meghnad;
    StunDuration = Stun = AttackData.Stun + (Bound ? 14 : 0) + (Counter ? 6 : 0);
    BindFrames = Bound ? Stun : 0;
    Followup = false;
    Current = Move::None;
    Guard = Low = false;
    Block = 0;
    Down = !Bound && Stun >= 29 && Which != Move::Launch;
    if (Which == Move::Launch) { Vertical = 12.8f; }
    else if (Position.Z > 0) { Vertical = 6.6f; }
    Position.X += Direction * (Damage >= 15 ? 52 : 12);
    if (std::abs(Position.X) >= 590 && Damage >= 12)
    {
        Stun += 12;
        StunDuration = Stun;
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
    Freeze = 0;
    FrozenInput = FrozenSecond = {};
    Winner = NoWinner;
    State = Phase::Intro;
}

void Match::Dodge(int Index)
{
    Units[Index].BeginDodge();
}

void Fighter::BeginDodge()
{
    if (Stun || Block || Dodge || Current != Move::None) { return; }
    DodgeTTL = TTL = GuardAge = 0;
    Guard = Low = false;
    Dodge = 15;
    DodgeX = -Facing * 1.2;
    DodgeY = Position.Y < 0 ? 5.8 : -5.8;
}

Input Match::Think(int Index)
{
    const Fighter& Unit = Units[Index];
    const Fighter& Other = Units[1 - Index];
    const double Distance = std::abs(Unit.Position.X - Other.Position.X);
    const double Depth = Other.Position.Y - Unit.Position.Y;
    Input Controls;
    const bool Apprentice = Difficulty == 0;
    const bool Expert = Difficulty == 2;
    if (Expert && Unit.Current == Move::Chandrahasa && Unit.Confirmed && !Unit.Followup &&
        Unit.Frame == Unit.Timing().Startup + Unit.Timing().Active - 1 && Distance < 306)
    {
        Controls.Command = Move::Special;
        return Controls;
    }
    Controls.Step = std::abs(Depth) > 19 ? static_cast<int>(Sign(Depth)) : 0;
    Controls.Walk = Distance > 106 ? Unit.Facing : 0;
    if (Other.Current != Move::None && Distance < 230 && !Apprentice &&
        ((Ticks / 18 + Index) % 3 == 0 || (Expert && Other.Frame >= 7 && Other.Frame < Other.Timing().Startup)))
    {
        Controls.Walk = -Unit.Facing;
        if (Expert) { Controls.Crouch = Other.Timing().Level == Height::Low; }
    }
    if (!Demo && std::abs(Other.Position.X) > 490 && Other.Stun > 0 && Distance < 145)
    {
        Controls.Walk = -Unit.Facing;
        return Controls;
    }
    // The archer creates firing space before spending meter on a bow special.
    if (Unit.Style().Archer && Unit.Meter >= 60 && Distance < 300 && (Ticks / 30) % 2 == 1 && Chance(Random) < 0.3f)
    {
        Controls.Walk = -Unit.Facing;
    }
    // React to incoming projectiles with an invulnerable dodge.
    if (!Unit.Dodge && Unit.Current == Move::None)
    {
        for (const Shot& Projectile : Shots)
        {
            if (Projectile.Owner != Index &&
                std::abs(Projectile.Tip.X - Unit.Position.X) < 240 &&
                (Unit.Position.X - Projectile.Tip.X) * Projectile.Direction > 0 &&
                Chance(Random) < (Expert ? 0.58f : Apprentice ? 0.09f : 0.35f))
            {
                Controls.Dodge = true;
                break;
            }
        }
    }
    if (Ticks % (Expert ? 7 : Apprentice ? 16 : 9) == Index && !Unit.Stun &&
        Unit.Current == Move::None && Chance(Random) < (Expert ? .62f : Apprentice ? .4f : .52f))
    {
        // Rama never draws his bow point-blank (long startups get interrupted); Ravana's
        // sword specials keep melee range in the mix.
        constexpr Move Options[2][6] = {
            {Move::Jab, Move::Cross, Move::Kick, Move::Round, Move::Throw, Move::Jump},
            {Move::Jab, Move::Cross, Move::Kick, Move::Round, Move::Throw, Move::Special}
        };
        if (Distance < 140) { Controls.Command = Options[Unit.Style().Archer ? 0 : 1][std::uniform_int_distribution<int>(0, 5)(Random)]; }
        else if (Distance < (Unit.Style().Archer ? 600 : 230) && Chance(Random) < 0.4f) { Controls.Command = Move::Special; }
    }
    return Controls;
}

bool Match::Impact(int Owner, Move Which, const Shot* Projectile)
{
    Fighter& Source = Units[Owner];
    Fighter& Target = Units[1 - Owner];
    const Box Body = HurtBox(Target);
    const double Side = Projectile ? Projectile->Direction : Source.Facing;
    const Point Strike = Projectile ? Projectile->Tip : StrikeBox(Source).Center;
    const Point At{Body.Center.X - Side * Body.Half.X,
                   std::clamp(Strike.Y, Body.Center.Y - Body.Half.Y, Body.Center.Y + Body.Half.Y),
                   std::clamp(Strike.Z, Body.Center.Z - Body.Half.Z, Body.Center.Z + Body.Half.Z)};
    const Result Outcome = Target.Receive(Source, Which);
    if (Outcome == Result::Miss) { return false; }
    ++Hits;
    const bool Defended = Outcome == Result::Escape || Outcome == Result::Guard || Outcome == Result::Parry;
    const int Damage = Data(Which).Damage;
    const int Pause = Outcome == Result::Parry ? 5 : Defended ? 3 :
        IsUltimate(Which) ? 9 : Damage >= 18 || Which == Move::Quake ? 6 :
        Damage >= 15 ? 5 : Damage >= 10 ? 4 : 3;
    Freeze = std::max(Freeze, Pause);
    Contacts.push_back({At, Which, Outcome, Owner});
    return true;
}

void Match::Tick(Input Controls, Input Second)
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
    if (Freeze > 0)
    {
        if (!Demo && (Controls.Dodge || Controls.Command != Move::None)) { FrozenInput = Controls; }
        if (Versus && (Second.Dodge || Second.Command != Move::None)) { FrozenSecond = Second; }
        --Freeze;
        return;
    }
    if (!Controls.Dodge && Controls.Command == Move::None &&
        (FrozenInput.Dodge || FrozenInput.Command != Move::None)) { Controls = FrozenInput; }
    FrozenInput = {};
    if (!Second.Dodge && Second.Command == Move::None && (FrozenSecond.Dodge || FrozenSecond.Command != Move::None)) { Second = FrozenSecond; }
    FrozenSecond = {};
    ++Ticks;
    if (!Training) { --Timer; }
    for (int Index = 0; Index < 2; ++Index)
    {
        Input One = Demo || (Index != Human && !Training && !Versus) ?
                    Think(Index) : (Index == Human ? Controls : Versus ? Second : Input{});
        Units[Index].Tick(Units[1 - Index], Index, One);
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
        const Attack& AttackData = Source.Timing();
        if (AttackData.Reach == 0)
        {
            Source.Spent = true;
            Shots.push_back({Source.Position + Point(Source.Facing * 93, 0, 147),
                       Index, Source.Facing, ++ShotsFired, Source.Current});
            continue;
        }
        const Fighter& Target = Units[1 - Index];
        if (StrikeBox(Source).Overlaps(HurtBox(Target)))
        {
            Source.Spent = Impact(Index, Source.Current);
            if (Source.Spent)
            {
                const Result Outcome = Contacts.back().Outcome;
                Source.Confirmed = Outcome == Result::Hit || Outcome == Result::Counter || Outcome == Result::Wall;
            }
        }
    }
    for (std::size_t Index = 0; Index < Shots.size();)
    {
        Shot& Projectile = Shots[Index];
        const int Hero = Units[Projectile.Owner].Hero;
        const bool Divine = Projectile.Which == Move::Brahmastra;
        const int Speed = Divine && Hero == Lakshmana ? 32 : Divine && Hero == Meghnad ? 17 : 21;
        Projectile.Tip.X += Projectile.Direction * Speed;
        if (Projectile.Which == Move::Varunastra)
        {
            Projectile.Tip.Z = std::max(42.0, Projectile.Tip.Z - 18);
        }
        const Point Offset = Units[1 - Projectile.Owner].Position - Projectile.Tip;
        const bool Touch = std::abs(Offset.X) < 37 && std::abs(Offset.Y) < (Divine && Hero == Lakshmana ? 29 : 40) && Offset.Z <= 0 && Offset.Z >= -196;
        if (Touch) { Impact(Projectile.Owner, Projectile.Which, &Projectile); }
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
