# Upgrade and local test status

The connected machine is Linux Cloud. It has Godot 4.7.2 and Mesa llvmpipe software rendering. There is no installed Windows execution connection, nvidia-smi command, NVIDIA device node or accessible RTX 3050. Native Windows Forward+, RTX 3050 benchmarking and audible physical playback remain blocked until this project is opened in a Windows session with execution access.

## Completed changes

- Main still has the previous prototype. Work is isolated on upgrade/lanka-vertical-slice, based on the latest fetched origin/main. backup/pre-vertical-slice points to the starting commit. The original and playable GLB files are unchanged.
- Contacts are discovered for both fighters and projectiles before any damage is applied. Low stance, guard, throw escape, air state, counter state and combo state are frozen for contact resolution. Confirmed hits survive receiving another hit on the same tick. A projectile hit no longer marks a subsequent, unrelated melee attack spent.
- Simultaneous-hit regression checks exercise both commit orders, equal trades and counter-hit trades. All six assertions pass. The existing 44 regression assertions also pass. These are logic checks and are separate from graphical testing.
- The HUD uses separate special-attack lines and hides those labels during KO presentation.
- tools/Test-WindowsGameplay.ps1 detects Godot and Windows hardware, starts real Vulkan Forward+ windows, automates three CPU rounds per preset, saves wall-frame timings and hardware counters, and runs a separate audiovisual AVI recording pass. Native PowerShell execution has not been tested from Linux.
- tools/gameplay_qa.gd captures observed actions, counts completed rendered rounds and reports action coverage. Screenshot requests wait for actual frame presentation. The automated CPU run may leave some actions uncovered, and the summary makes those gaps visible.
- The supplied rigs were sampled at 31 points per clip. Results are in animation_audit.json. This audit checks the skeletal data and animation tracks. It does not establish visual correctness of every frame.

## Outstanding work

The game continues to use the prototype contact distances and original animation library. Bone hitboxes, swept weapon collision, 30 integrated moves per fighter, foot IK, cloth simulation, the fully modeled Lanka stage, five AI difficulties, orchestral music, recorded grunts and the requested cinematic upgrades remain unfinished. Initial collision and move data designs were preserved outside the game checkout for future work. They are not presented as implemented gameplay.

Cloud recordings use OpenGL Compatibility, dummy audio and software rendering. They are useful for viewing UI and basic gameplay defects and validating the automation. They are not Windows, Forward+, physical audio or target GPU acceptance tests. Visible body/weapon overlap and rough animation transitions remain. No native Windows performance figures are claimed.
