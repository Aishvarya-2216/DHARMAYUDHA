#pragma once

#include <cstdint>
#include <random>
#include <vector>

namespace Duel
{
struct Point
{
    double X = 0, Y = 0, Z = 0;

    Point operator+(const Point& Other) const { return {X + Other.X, Y + Other.Y, Z + Other.Z}; }
    Point operator-(const Point& Other) const { return {X - Other.X, Y - Other.Y, Z - Other.Z}; }
};

inline constexpr int NoWinner = -1;
enum class Move : std::uint8_t
{
    None, Jab, Cross, Hook, Kick, Round, Sweep, Launch, Throw, Agneyastra, Varunastra,
    Brahmastra, Chandrahasa, Quake, Nightfall, Special, Jump
};
enum class Height : std::uint8_t { High, Mid, Low, Grab };
enum class Result : std::uint8_t { Miss, Escape, Guard, Counter, Hit, Wall, Parry };
enum class Phase : std::uint8_t { Menu, Select, Settings, Intro, Fight, Pause, RoundEnd, Finish };

struct Attack
{
    const char* Name;
    const char* Clip;
    int Startup, Active, Recovery;
    float Reach;
    int Damage;
    Height Level;
    int Stun;
    // Strike hitbox, in the attacker's local frame: centre offset forward (HitX) and up
    // (HitZ) from the feet, then half extents along X (HalfX), Z (HalfZ) and Y (HalfY).
    // Adapted from NightSkyEngine's collision-box model for a fixed-step 2.5D duel.
    double HitX, HitZ, HalfX, HalfZ, HalfY;
};

const Attack& Data(Move Which);
bool IsUltimate(Move Which);

struct Input
{
    int Walk = 0, Step = 0;
    bool Crouch = false;
    Move Command = Move::None;
    bool Dodge = false;
};

struct Fighter
{
    Point Position{};
    Move Current = Move::None, Buffer = Move::None;
    int HP = 100, Meter = 0, Wins = 0, Facing = 1, Frame = 0, Stun = 0, Block = 0,
          StunDuration = 0, Chain = 0, TTL = 0, Escape = 0, Walk = 0, GuardAge = 0, Dodge = 0;
    float Vertical = 0;
    double DodgeX = 0, DodgeY = 0, Warped = 0;
    int DodgeTTL = 0;
    bool Confirmed = false, Followup = false, Guard = false, Low = false, Spent = false, Down = false;

    void Reset(int Index);
    void Tick(const Fighter& Opponent, int Index, Input Controls);
    const Attack& Timing() const;
    void BeginDodge();
    bool Active() const;
    bool Invulnerable() const;
    Result Receive(Fighter& Source, Move Which);
};

struct Box
{
    Point Center, Half;
    bool Overlaps(const Box& Other) const;
};
Box HurtBox(const Fighter& Unit);
Box StrikeBox(const Fighter& Unit);

struct Shot
{
    Point Tip;
    int Owner, Direction, Serial;
    Move Which;
};

struct Contact
{
    Point Position;
    Move Which;
    Result Outcome;
    int Owner;
};

struct Match
{
    Fighter Units[2];
    std::vector<Shot> Shots;
    std::vector<Contact> Contacts;
    Phase State = Phase::Menu;
    int Human = 0, Timer = 3600, Countdown = 0, Winner = NoWinner, Freeze = 0,
          Ticks = 0, Hits = 0, ShotsFired = 0;
    Input FrozenInput{};
    bool Training = false, Demo = false;
    int Difficulty = 1;
    std::mt19937 Random{118};

    void Menu();
    void Start(int Seed);
    void Round();
    void Tick(Input Controls);
    Input Think(int Index);
    void Dodge(int Index);
    bool Impact(int Owner, Move Which, const Shot* Projectile = nullptr);
};
}
