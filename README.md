# DHARMAYUDHA · The Lanka War

Windows x64 prototype built in Godot 4.7.2. Unzip the entire package and launch DHARMAYUDHA.exe with DHARMAYUDHA.pck beside it. F11 toggles fullscreen. The UI uses a 1920 × 1080 design space. The initial window is 1280 × 720, with Medium graphics. Use Settings to adjust rendering and remap keyboard or gamepad buttons.

## Play

Use arrows and Enter or D-pad and A to navigate. Choose Fight vs CPU or Training, then left or right to select Rama or Ravana. Rama starts on the left and Ravana on the right, regardless of which fighter you control. Win two rounds by knockout or higher HP when the 60-second timer ends. Training has no timer and resets on KO.

| Action | Keyboard | Gamepad |
|---|---|---|
| Move and guard by walking away | A / D | D-pad left / right |
| Sidestep, crouch | W, S | D-pad up, down |
| Jump | Space | LB |
| Jab, cross | U, I | X, Y |
| Kicks | J, K | A, B |
| Throw or break throw | H or U + J | Back |
| Special | L | RB |
| Pause | Esc | Start |

Hold down and back for low guard. Forward + I launches, forward + U hooks and crouch + kick sweeps. Try a jab then a cross as the jab connects. Press H just before a grab connects to escape. In Settings, press Enter on a binding and press a replacement key or gamepad button. Conflicting bindings swap.

Rama fires Agneyastra. Crouch + L switches to Varunastra. Ravana strikes with Chandrahasa or uses crouch + L for Quake. L spends a full meter on Brahmastra or Nightfall. A sidestep can avoid a projectile.

## Source

Import project.godot in Godot 4.7.2, wait for texture imports, then press F5. Run automated checks with `godot --headless --script verify.gd`. With matching export templates installed, create the build directory and run `godot --headless --export-release "Windows Desktop" ../build/DHARMAYUDHA.exe`. The optional argument `-- capture` runs a staged training sequence, writes PNGs to user:// and exits.

- Lanka.tscn and lanka.gd manage the scene, CPU, projectile simulation and match states.
- warrior.gd defines moves and handles fixed-step combat and skeletal playback. stage.gd handles camera, lighting, floor, backdrop, embers and impacts.
- hud.gd draws the menu and fight overlay. controls.gd persists bindings and graphics quality. sound.gd synthesizes effects and ambience.
- originals/ preserves the uploaded binary models. Run python prepare.py before reimporting to recreate fighters/ GLBs from them. Zero weapon scales are replaced by a tiny nonzero value to allow transform decomposition. Godot extracts embedded textures beside the models.
- The previous 705-file project, legacy roster and license notes are preserved at backup/pre-pc. This branch focuses on the two supplied characters.

## Scope and rights

The fighters and their embedded weapons, materials and animations were supplied for this project. Confirm third-party model, animation and weapon redistribution rights before public release. Lanka uses a generated backdrop based on the supplied reference. The floor uses Stone Tiles 02 from Poly Haven (CC0, https://polyhaven.com/a/stone_tiles_02). Cinzel is licensed under the SIL Open Font License in OFL.txt. Godot license and third-party notices are included.

This prototype includes CPU matches and training in one arena. The palace and mountains are painted scenery behind a 3D floor. Contact uses approximate gameplay volumes, without per-bone collisions. Throws and hit reactions reuse supplied clips. Special effects and camera zoom are preliminary. No online, story, arcade ladder, additional roster, orchestral score or voice acting is included.

## Graphical verification on Windows

See [the Windows test runner](tools/WINDOWS_QA.md) for Godot detection, real Forward+ windows, four graphics presets, three rounds per run, hardware telemetry and a separate gameplay recording pass. The tests require execution on the Windows PC. Cloud software-renderer captures do not establish RTX 3050 performance.
