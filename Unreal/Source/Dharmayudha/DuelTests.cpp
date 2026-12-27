#include "Duel.h"
#include <algorithm>
#include <cmath>

#ifndef DHARMA_STANDALONE
#include "Misc/AutomationTest.h"
#endif

#if defined(DHARMA_STANDALONE) || WITH_DEV_AUTOMATION_TESTS
using namespace Duel;

template <class Reporter>
void VerifyCombat(Reporter& Report)
{
    Match Game;
    Fighter& A = Game.Units[0];
    Fighter& B = Game.Units[1];

    for (int Hero=0; Hero<HeroCount; ++Hero)
    {
        Match Trial;
        Trial.Training=true;
        Trial.Units[0].Hero=Hero;
        Trial.Units[1].Hero=Hero==Ravana ? Rama : Ravana;
        Trial.Start(173);
        Trial.State=Phase::Fight;
        Fighter& User=Trial.Units[0];
        User.Position={-220,0,0};
        Trial.Units[1].Position={220,0,0};
        User.Facing=1;
        User.Current=User.Style().Archer ? Move::Brahmastra : Move::Nightfall;
        const int Charge=User.Timing().Startup;
        double Highest=0;
        for (int I=1; I<Charge; ++I)
        {
            Trial.Tick({});
            Highest=std::max(Highest,double(User.Position.Z));
        }
        Report.TestTrue("No ultimate damage or arrow during charge", Trial.Hits==0 && Trial.Shots.empty());
        if (Hero==Hanuman) { Report.TestTrue("Wind leap reaches apex",Highest>130.); }
        if (Hero==Kumbhakarna) { Report.TestTrue("Spear rush closes distance",User.Position.X>-105.); }
        Trial.Tick({});
        if (User.Style().Archer)
        {
            Report.TestTrue("Independent arrow on the release tick",Trial.Shots.size()==1);
            if (!Trial.Shots.empty())
            {
                const double X=Trial.Shots.front().Tip.X;
                User.Current=Move::None;
                Trial.Tick({});
                Report.TestTrue("Arrow moves after cast ends",!Trial.Shots.empty() &&
                    std::abs(Trial.Shots.front().Tip.X-X)==(Hero==Lakshmana ? 32 : Hero==Meghnad ? 17 : 21));
            }
        }
        else { Report.TestTrue("Melee ultimate stays grounded at contact and creates no arrow",User.Position.Z==0 && Trial.Shots.empty()); }
        for(int I=0; I<32 && !Trial.Hits; ++I){Trial.Tick({});}
        Report.TestTrue("Ultimate connects in controlled range",Trial.Hits==1);
        if(Hero==Meghnad)
        {
            auto& Defender=Trial.Units[1];
            Report.TestTrue("Nagapasha holds upright",Defender.BindFrames>0 && !Defender.Down);
            for(int I=0; I<90; ++I){Trial.Tick({});}
            Report.TestTrue("Bindings time out",Defender.BindFrames==0);
            Defender.Guard=true; Defender.GuardAge=12;
            Report.TestTrue("Guard prevents binding",Defender.Receive(User,Move::Brahmastra)==Result::Guard && Defender.BindFrames==0);
        }
    }

    Game.Training = true;
    Game.Start(118);
    Game.State = Phase::Fight;
    Game.Tick({0, 0, false, Move::Special});
    for (int Frame = 1; Frame < 28; ++Frame) { Game.Tick({}); }
    Report.TestTrue("No arrow before frame 28", Game.Shots.empty());
    Game.Tick({});
    Report.TestEqual("Release on frame 28", static_cast<int>(Game.Shots.size()), 1);
    for (int Frame = 0; Frame < 15 && !Game.Shots.empty(); ++Frame) { Game.Tick({}); }
    Report.TestEqual("Agneyastra deals 14 damage", B.HP, 86);
    Report.TestTrue("Arrow contact follows tip height", Game.Contacts.size() == 1 &&
        Game.Contacts[0].Position.Z == 147 && Game.Contacts[0].Position.X == 131);
    Report.TestTrue("Arrow despawns after contact", Game.Shots.empty());

    Game.Round();
    Game.State = Phase::Fight;
    Game.Human = 1;
    B.Position.X = 20;
    Game.Tick({0, 0, false, Move::Special});
    for (int Frame = 1; Frame <= 23; ++Frame) { Game.Tick({}); }
    Report.TestEqual("Chandrahasa deals 20 damage", A.HP, 80);

    Game.Round();
    for (int Frame = 0; Frame < 6; ++Frame) { B.Tick(A, 1, {1, 0, false, Move::None}); }
    Report.TestTrue("Walk away blocks mid", B.Receive(A, Move::Cross) == Result::Guard && B.HP == 100);
    B.Reset(1);
    for (int Frame = 0; Frame < 6; ++Frame) { B.Tick(A, 1, {1, 0, true, Move::None}); }
    Report.TestTrue("Down back blocks sweep", B.Receive(A, Move::Sweep) == Result::Guard);
    Report.TestTrue("Crouch evades high", B.Receive(A, Move::Jab) == Result::Miss);
    B.Reset(1);
    B.Tick(A, 1, {0, 0, false, Move::Jab});
    Report.TestTrue("Startup can be interrupted", B.Receive(A, Move::Jab) == Result::Counter && B.HP == 92);
    B.Reset(1);
    B.Tick(A, 1, {0, 0, false, Move::Throw});
    Report.TestTrue("Throw input has break window", B.Receive(A, Move::Throw) == Result::Escape);

    Game.Round();
    Game.State = Phase::Fight;
    Game.Human = 0;
    A.Position.X = 55;
    Game.Tick({0, 0, false, Move::Jab});
    for (int Frame = 1; Frame < 31; ++Frame) { Game.Tick({0, 0, false, Frame == 13 ? Move::Cross : Move::None}); }
    Report.TestEqual("Buffered jab to cross", A.Chain, 2);

    Game.Round();
    Game.State = Phase::Fight;
    Game.Dodge(0);
    for (int Frame = 0; Frame < 15; ++Frame) { Game.Tick({}); }
    Report.TestTrue("Dodge travels between fighting lanes", std::abs(A.Position.Y) > 60);
    Report.TestTrue("Dodge ends after its frames", A.Dodge == 0);
    // Invulnerability window: the opening frames of a dodge void any hit.
    A.Dodge = 10;
    Report.TestTrue("Dodge i-frames void the hit", A.Receive(B, Move::Cross) == Result::Miss && A.HP == 100);
    A.Dodge = 3;
    Report.TestTrue("Dodge loses i-frames late", A.Receive(B, Move::Cross) == Result::Hit && A.HP < 100);
    A.Reset(0);

    // Just-guard parry (Unreal-Melee parry window).
    B.Reset(1);
    B.Tick(A, 1, {1, 0, false, Move::None});
    Report.TestTrue("Fresh guard parries the strike", B.Receive(A, Move::Cross) == Result::Parry && A.Stun >= 14 && B.HP == 100 && B.Meter >= 18);
    A.Reset(0);
    B.Reset(1);
    for (int Frame = 0; Frame < 6; ++Frame) { B.Tick(A, 1, {1, 0, false, Move::None}); }
    Report.TestTrue("Late guard only blocks", B.Receive(A, Move::Cross) == Result::Guard && A.Stun == 0 && B.HP == 100);

    // Startup homing (motion-warp style magnetism), inside the warp window.
    Game.Round();
    Game.State = Phase::Fight;
    A.Position.X = -55;
    B.Position.X = 90;
    Game.Tick({0, 0, false, Move::Cross});
    const double Before = B.Position.X - A.Position.X;
    for (int Frame = 0; Frame < 5; ++Frame) { Game.Tick({}); }
    Report.TestTrue("Startup homing closes the gap", B.Position.X - A.Position.X < Before - 9.0);
    Report.TestTrue("Homing respects its per-attack budget", A.Warped <= Data(Move::Cross).Reach * 0.3 + 0.01);

    A.Reset(0);
    B.Reset(1);
    A.Meter = 100;
    B.Meter = 100;
    A.Tick(B, 0, {0, 0, false, Move::Special});
    B.Tick(A, 1, {0, 0, false, Move::Special});
    Report.TestTrue("Brahmastra spends full meter", A.Current == Move::Brahmastra && A.Meter == 0);
    Report.TestTrue("Nightfall spends full meter", B.Current == Move::Nightfall && B.Meter == 0);

    Game.Round();
    Game.State = Phase::Fight;
    A.Position.X = -20;
    B.Position.X = 20;
    Game.Tick({});
    Report.TestTrue("Pushboxes prevent overlap", B.Position.X - A.Position.X >= 89);
    B.Position.X = 590;
    Report.TestTrue("Heavy attack at edge adds wall stun", B.Receive(A, Move::Chandrahasa) == Result::Wall);
    Report.TestEqual("Reaction preserves full wall stun", B.StunDuration, B.Stun);
    Game.Round();
    Game.State = Phase::Fight;
    Game.Human = 1;
    A.Position.X = -65;
    B.Position.X = 65;
    Game.Tick({0,0,false,Move::Special});
    for (int Frame = 0; Frame < 23; ++Frame) { Game.Tick({}); }
    Report.TestTrue("Heavy contact starts hit stop", Game.Freeze == 6 && B.Spent);
    const int ContactFrame = B.Frame;
    for (int Frame = 0; Frame < 6; ++Frame) { Game.Tick({}); }
    Report.TestEqual("Hit stop holds attack frame", B.Frame, ContactFrame);
    Game.Tick({0,0,false,Move::Special});
    for (int Frame = 0; Frame < 5; ++Frame) { Game.Tick({}); }
    Report.TestTrue("Confirmed sword slash can chain once", B.Followup && B.Frame == 0 && !B.Spent);
    B.Frame = 28;
    B.Spent = true;
    B.Tick(A,1,{0,0,false,Move::Special});
    Report.TestTrue("Sword follow-up must recover", B.Frame == 29);
    B.Reset(1);
    B.Current = Move::Chandrahasa;
    B.Frame = 28;
    B.Tick(A,1,{0,0,false,Move::Special});
    Report.TestTrue("Missed slash cannot cancel", !B.Followup && B.Frame == 29);
    for (int Side : {-1, 1})
    {
        for (int Gap : {100, 185, 280, 285, 300})
        {
            Game.Round();
            Game.State = Phase::Fight;
            Game.Human = 1;
            B.Position.X = 0;
            A.Position.X = Side * Gap;
            if (Gap == 185) { B.Meter = 80; }
            const Input Slash{0,0,false,Move::Special};
            Game.Tick(Slash);
            for (int Tick = 1; Tick < 23; ++Tick) { Game.Tick({}); }
            Report.TestTrue("No early sword contact", A.HP == 100 && !B.Spent);
            Game.Tick({});
            if (Gap >= 285)
            {
                for (int Tick = 0; Tick < 10; ++Tick) { Game.Tick(Slash); }
                Report.TestTrue("Whiff keeps recovery on repeated L", A.HP == 100 && B.Frame == 33 && !B.Followup);
                continue;
            }
            Report.TestTrue("Impact on near side before knockback", Game.Contacts.size() == 1 &&
                Game.Contacts.front().Position.X == Side * (Gap - 34) && A.Position.X == Side * (Gap + 52));
            for (int Tick = 0; Tick < 6; ++Tick) { Game.Tick(Tick == 0 ? Slash : Input{}); }
            for (int Tick = 0; Tick < 6; ++Tick) { Game.Tick({}); }
            Report.TestTrue("Hit-stop input chains at first recovery frame", B.Followup && B.Frame == 0);
            for (int Tick = 0; Tick < 18; ++Tick) { Game.Tick({}); }
            if (Gap == 185) { Report.TestEqual("Repeat L preserves newly full meter", B.Meter, 100); }
            Report.TestTrue("Second slash connects through pushback before stun ends", B.Chain == 2 && A.HP == 62 && B.Spent);
        }
        Game.Round();
        Game.State = Phase::Fight;
        Game.Human = 0;
        B.Position.X = 0;
        B.Facing = Side;
        B.Current = Move::Chandrahasa;
        B.Frame = 22;
        A.Position.X = Side * 150;
        A.GuardAge = 5;
        Game.Tick({Side});
        Report.TestTrue("Guard consumes slash once", A.Block == 9 && B.Spent && A.HP == 100);
        Game.Human = 1;
        for (int Tick = 0; Tick < 13; ++Tick) { Game.Tick({0,0,false,Move::Special}); }
        Report.TestTrue("Guard cannot confirm repeated L", B.Frame == 33 && !B.Followup && A.HP == 100);

        Game.Round();
        Game.State = Phase::Fight;
        B.Position.X = 0;
        B.Facing = Side;
        B.Current = Move::Chandrahasa;
        B.Frame = 22;
        A.Position.X = -Side * 95;
        Game.Tick({});
        Report.TestTrue("Crossover avoids back-facing slash", A.HP == 100 && !B.Spent);
    }
    Game.Round();
    Game.State = Phase::Fight;
    A.Current = Move::Jab;
    A.Frame = 18;
    Game.Human = 0;
    Game.Tick({0,0,false,Move::None,true});
    Report.TestTrue("Dodge cannot cancel recovery", A.Dodge == 0 && A.Frame == 19);
    for (int Tick = 0; Tick < 3; ++Tick) { Game.Tick({}); }
    Report.TestTrue("Buffered dodge starts after recovery", A.Invulnerable() && A.Current == Move::None);

    Game.Round();
    Game.State = Phase::Fight;
    A.Current = Move::Cross;
    A.Frame = 15;
    Game.Tick({0,0,false,Move::None,true});
    for (int Tick = 0; Tick < 15; ++Tick) { Game.Tick({}); }
    Report.TestTrue("Expired dodge cannot fire after long recovery", !A.Dodge && !A.DodgeTTL);
    Game.Round();
    B.Current = Move::Chandrahasa;
    B.Spent = B.Confirmed = true;
    B.Frame = 33;
    B.Tick(A,1,{0,0,false,Move::Special});
    Report.TestTrue("Late follow-up input cannot interrupt recovery", !B.Followup && B.Frame == 34);
    for (Duel::Move Strike : {Move::Jab, Move::Kick, Move::Round, Move::Quake, Move::Nightfall})
    {
        Game.Round();
        Game.Impact(0, Strike);
        const int Expected = Strike == Move::Jab ? 3 : Strike == Move::Kick ? 4 :
            Strike == Move::Round ? 5 : Strike == Move::Quake ? 6 : 9;
        Report.TestEqual("Hit-stop scales with strike strength", Game.Freeze, Expected);
    }
    Game.Round();
    B.Current = Move::Chandrahasa;
    B.Frame = B.Timing().Startup + B.Timing().Active - 1;
    B.Confirmed = B.Spent = true;
    B.Position.X = A.Position.X + 190;
    Game.Difficulty = 2;
    Report.TestTrue("Expert confirms second slash", Game.Think(1).Command == Move::Special);
    B.Confirmed = false;
    Report.TestTrue("Expert respects blocked sword", Game.Think(1).Command == Move::None);
    for (int Level : {0, 2})
    {
        Match Trial;
        Trial.Difficulty = Level;
        Trial.Demo = true;
        Trial.Start(119);
        for (int Tick = 0; Tick < 20000 && Trial.State != Phase::Finish; ++Tick) { Trial.Tick({}); }
        Report.TestTrue("Difficulty completes a match", Trial.State == Phase::Finish && Trial.Hits > 0);
    }
}

template <class Reporter>
void VerifyThreeMatches(Reporter& Report)
{
    for (int A = 0; A < HeroCount; ++A)
    {
        for (int B = A + 1; B < HeroCount; ++B)
        {
            Match Game;
            Game.Units[0].Hero = A;
            Game.Units[1].Hero = B;
            Game.Versus = true;
            Game.Start(119);
            Game.State = Phase::Fight;
            Game.Tick({0,0,false,Move::Special}, {0,0,false,Move::Special});
            Report.TestTrue("Both local specials use selected disciplines",
                Game.Units[0].Current == (Roster[A].Archer ? Move::Agneyastra : Move::Chandrahasa) &&
                Game.Units[1].Current == (Roster[B].Archer ? Move::Agneyastra : Move::Chandrahasa));
            Game.Demo = true;
            Game.Versus = false;
            Game.Start(900 + A * 6 + B);
            for (int Tick = 0; Tick < 20000 && Game.State != Phase::Finish; ++Tick) { Game.Tick({}); }
            Report.TestTrue("Roster match reached victory", Game.State == Phase::Finish && Game.Hits > 0 &&
                Game.Units[0].Hero == A && Game.Units[1].Hero == B);
        }
    }
    for (int Seed : {118, 119, 120})
    {
        Match Game;
        Game.Demo = true;
        Game.Start(Seed);
        for (int Tick = 0; Tick < 20000 && Game.State != Phase::Finish; ++Tick) { Game.Tick({}); }
        const int Rama = Game.Units[0].Wins;
        const int Ravana = Game.Units[1].Wins;
        Report.MatchResult(Seed, Rama, Ravana, Game);
        Report.TestTrue("A full match finished at two round wins", Game.State == Phase::Finish && std::max(Rama, Ravana) == 2);
        Report.TestTrue("The CPU advanced combat", Game.Hits > 0 && Game.ShotsFired > 0);
    }
}

#ifdef DHARMA_STANDALONE
#include <cstdio>

struct ConsoleReporter
{
    int Failures = 0;
    void TestTrue(const char* Label, bool Passed)
    {
        std::printf("%s %s\n", Passed ? "PASS" : "FAIL", Label);
        Failures += !Passed;
    }
    void TestEqual(const char* Label, int Actual, int Expected)
    {
        TestTrue(Label, Actual == Expected);
        if (Actual != Expected) { std::printf("  expected %d, got %d\n", Expected, Actual); }
    }
    void MatchResult(int Seed, int Rama, int Ravana, const Match& Game)
    {
        std::printf("Seed %d: Rama %d Ravana %d, %d ticks, %d contacts, %d shots\n",
            Seed, Rama, Ravana, Game.Ticks, Game.Hits, Game.ShotsFired);
    }
};

int main()
{
    ConsoleReporter Report;
    VerifyCombat(Report);
    VerifyThreeMatches(Report);
    return Report.Failures ? 1 : 0;
}
#else
struct UnrealReporter
{
    FAutomationTestBase& Test;
    void TestTrue(const char* Label, bool Passed) { Test.TestTrue(UTF8_TO_TCHAR(Label), Passed); }
    void TestEqual(const char* Label, int Actual, int Expected) { Test.TestEqual(UTF8_TO_TCHAR(Label), Actual, Expected); }
    void MatchResult(int Seed, int Rama, int Ravana, const Match& Game)
    {
        Test.AddInfo(FString::Printf(TEXT("Seed %d: Rama %d Ravana %d, %d ticks, %d contacts, %d shots"),
            Seed, Rama, Ravana, Game.Ticks, Game.Hits, Game.ShotsFired));
    }
};

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FDharmaCombatTest, "Dharmayudha.Combat.OriginalRules",
    EAutomationTestFlags::EditorContext | EAutomationTestFlags::EngineFilter)
bool FDharmaCombatTest::RunTest(const FString& Parameters)
{
    UnrealReporter Report{*this};
    VerifyCombat(Report);
    return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FDharmaFullMatchesTest, "Dharmayudha.Combat.ThreeMatches",
    EAutomationTestFlags::EditorContext | EAutomationTestFlags::EngineFilter)
bool FDharmaFullMatchesTest::RunTest(const FString& Parameters)
{
    UnrealReporter Report{*this};
    VerifyThreeMatches(Report);
    return true;
}
#endif
#endif
