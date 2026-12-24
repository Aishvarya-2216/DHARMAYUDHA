# Blender asset audit

Blender 5.3.1 inspected the Godot runtime GLBs, rendered six views per fighter and round-tripped GLB and FBX working copies.

## Rama

- Body mesh uses 6413 vertices and 9755 triangles. Imported dimensions are 0.58, 1.70, 0.98 m.
- The 65-bone rig and 22 named clips survived GLB export and reimport, together with 9 textures and the hand socket Kodanda_Bow_Socket.
- FBX retained the rig and socket but reimported 132 per-object actions and 5 images. Use GLB as the fidelity baseline.
- The body has 0 unweighted vertices, 0 zero-area faces and 0 nonfinite vertices. Weight-sum range is [0.9999998826533556, 1.0000001089647412].

## Ravana

- Body mesh uses 13605 vertices and 22363 triangles. Imported dimensions are 0.70, 1.91, 1.06 m.
- The 65-bone rig and 24 named clips survived GLB export and reimport, together with 6 textures and the hand socket Crystal_Sword_Prototype_Socket.
- FBX retained the rig and socket but reimported 48 per-object actions and 3 images. Use GLB as the fidelity baseline.
- The body has 0 unweighted vertices, 0 zero-area faces and 0 nonfinite vertices. Weight-sum range is [0.9999998493585736, 1.0000001029111445].

Detailed hierarchy, clip timing, material inputs, texture dimensions and mesh diagnostics are in the JSON reports under Unreal/Build/BlenderAudit. The original source files were not written. Blender warned about skin influence truncation and glTF sampler choices. Audit views do not establish deformation quality across all clips.

Run from the repository root with Blender 5.3.1:

```powershell
& "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background --python-exit-code 1 --python Unreal/Scripts/Blender/asset_pipeline.py -- fighters/Rama_Kodanda_Arrow_Mobile.glb Unreal/Build/BlenderAudit/Rama --render --export glb --export fbx
```

Use the corresponding Ravana path for the second audit. Optional flags apply material, texture-size and decimation experiments to in-memory copies. Inspect the round-trip before using any experiment in production.
