# Uploaded animation and particle pass

The original Rama and Ravana GLB files, meshes, skinning and 65-bone rigs are preserved. The runtime libraries in `animations/*_uploaded.res` contain 38 uploaded motions baked onto each existing rig. The FBX files themselves remain in the ignored local `motion_sources/` directory and are excluded from Windows exports. The user supplied these animation files. Their original vendor and license have not been independently verified. Do not redistribute standalone source assets.

`evidence/uploaded-resource-manifest.json` records the input names, hashes, sizes and bake mapping. All 30 files reuploaded in the second batch exactly match the first batch. The golden image sheets and HighPixelLabs Unity pack are staged outside the project pending source/license links. The MV PDF is reference material and its instructions were not executed.

The Kenney Particle Pack includes an explicit CC0 license. Seven selected original transparent textures are in `effects/kenney/`, alongside that license. Contact flashes currently use `spark_02` and `star_04`. Other textures are available for subsequent effects work.

## Active animation use

| Use | Uploaded source |
| --- | --- |
| Left kick | Kicking, first strike only |
| Right roundhouse | Roundhouse Kick (2) |
| Crouching body jab | Body Jab Cross, jab window only |
| Crouching body cross | Body Jab Cross (1), cross window only |
| Ravana sword attack and guard counter | Great Sword Attack |
| Ravana crouching sword command (mid) | Great Sword Slash, first slash window |
| Ravana sidestep sword and ultimate | Great Sword Slash, selected slash window |
| Ravana aerial right kick | Drop Kick |
| Rama body recoil | Hit To Body |
| Ravana recoil | Hit On Back Of Head |
| Launcher recoil | Receiving An Uppercut |
| Victories | Victory Idle (1) for Rama; Victory Idle for Ravana |
| Round defeat | Standing Death Left 01 / Standing Death Right 02 |

Body punches retain their source crouch without the old extra vertical offset; their original low-guard rules are preserved. Great Sword Attack uses a left-leading grip. The imported Great Sword Impact is not used as an attack because its tested visible sweep did not reach the opponent.

The remaining baked clips are available for review, but are not claimed as finished gameplay moves. Bow clips need additional weapon/string synchronization before replacing the original bow sequence. Paired throws, get-ups and complex multi-hit combinations need further integration.

## Rebuilding

Copy the 38 supplied FBXs into `motion_sources/` using their original names, then run the Godot editor import. Run `godot --headless --path . --script res://tools/retarget_uploads.gd` to regenerate the two uploaded libraries. The baker maps normalized bone names and converts rest-space rotations and hip displacement into each target skeleton's coordinates. It preserves target bone lengths and samples at 60 Hz. This is an offline asset build step; visual acceptance uses graphical windows.

`tools/bake_mirrored.gd` creates mirrored derivatives of original motions for genuine left/right strike selection. Original GLBs are unchanged. `tools/test_mirrored.gd` checks reflected limb placement. `tools/test_uploaded.gd` checks all uploaded poses, target bone lengths, selected strike limbs and the visible sword's grip/collision alignment. `verify.gd` checks combat rules. Rendered review remains necessary.
