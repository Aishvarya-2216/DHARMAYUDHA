# Phase 1 — Prioritized Resource Manifest

Check completed locally: Blender 5.3.1 is installed and works headless. Unreal Engine 5.9 is installed. MakeHuman, Mixamo, Fab, MetaHuman Creator web, Cascadeur and Material Maker are not installed/available without accounts or downloads. No third-party character asset was downloaded into this workspace yet.

## Priority 1 — MetaHuman-quality human base for Rama

- **Asset:** MetaHuman Creator (native Unreal Engine 5.6+) character, or an existing MetaHuman exported via Quixel Bridge.
- **URL:** https://www.unrealengine.com/en-US/metahuman · Creator page: https://www.metahuman.com/creator-download
- **Required:** Unreal Engine 5.9 with the MetaHuman plugin and MetaHuman Creator Core Data; Epic Games account. Native MetaHuman Creator is inside UE 5.6+.
- **Format:** Unreal MetaHuman (QUICK/Gameplay assets) or FBX/glTF export if a custom rig is required.
- **Size:** Varies by preset/quality; typically hundreds of MB including textures.
- **License:** Free to use in Unreal Engine projects; MetaHuman assets must be rendered with Unreal Engine. Check the specific MetaHuman's license.
- **Installation/import:** Enable the MetaHuman plugin in UE 5.9, create/download the MetaHuman, then export or use it directly. Place generated assets under `Unreal/Content/MetaHumans/` and reference them from the Rama skeletal mesh/animations.
- **Why required:** The current Rama is a 6,413-vertex / 9,755-triangle static-ish GLB with 2048px textures; it cannot reach MetaHuman-level facial/eye/subsurface detail.
- **Manual action:** Create or download a Rama-compatible MetaHuman with blue skin, male warrior proportions, and a clean head/face topology. Provide the downloaded assets or the Epic account access.

## Priority 2 — Ravana ten-head base / rigged asset

- **Asset:** A rigged ten-headed Ravana model with a primary head and nine secondary heads, or a rigged male king body plus separate head assets.
- **Candidate A (CC0, static):** Ravana, Cleveland Museum of Art, Sketchfab — https://sketchfab.com/3d-models/1971173-ravana-8007d485d2de4b709f86579028f9539b — CC0, ~9k vertices, sandstone statue, not rigged or game-ready.
- **Candidate B (CC0, AI-generated):** Ravana the Ten-Headed King, Meshy — https://www.meshy.ai/3d-models/Ravana-the-Ten-Headed-King-019cff5b-4401-72e8-8d91-d0d2e51e7a32 — listed CC0; verify topology/rig before use.
- **Candidate C (CC-BY):** Ravana's Majesty, Sketchfab — https://sketchfab.com/3d-models/ravanas-majesty-2ee47e6880e9480c9258b049151eda24 — CC Attribution; requires credit and may be AI-generated.
- **Required format:** GLB/FBX with a skeleton, or separate meshes plus a documented bone map. Target 1 primary head + 9 optimized secondary heads.
- **License:** CC0 where listed; CC-BY requires attribution. Do not use Tekken assets.
- **Installation/import:** Download to `assets/downloads/`, run `Unreal/Scripts/Blender/asset_pipeline.py` for inspection/LODs, then import into UE. For a rigged asset, preserve the existing Mixamo-style bone names or use an IK Retargeter.
- **Why required:** The current Ravana has a static nine-head mesh parented to the Head bone with no armature modifier or vertex weights, plus a 42-vertex `Icosphere` and 297 disconnected islands. It cannot produce a stable ten-head arrangement.
- **Manual action:** Provide a rigged ten-head asset or authorize a Blender-based rigging pass. If using Candidate A/B, manual retopology/rigging is still required.

## Priority 3 — Rama body/warrior clothing replacement

- **Asset:** Indian Maharaja King (Mint) — https://mint.gg/free-3d-models/indian-maharaja-king — CC0 1.0, 19,310 triangles, 3.2 MB, GLB/FBX/OBJ/STL/USDZ, static (no skeleton).
- **Asset:** Indian Warrior with Sword (Mint) — https://mint.gg/free-3d-models/indian-warrior-with-sword — CC0 1.0, 19,608 triangles, 2.3 MB, GLB/FBX/OBJ/STL/USDZ, static.
- **Required:** GLB for inspection and LODs; FBX if the UE import pipeline requires it. Target a rigged or separately rigged body.
- **License:** CC0 1.0 Universal (public domain, commercial use, no attribution).
- **Installation/import:** Download to `assets/downloads/`, inspect in Blender, rig to the existing skeleton or a new compatible skeleton, then import. Static meshes need retopology/rigging before they can replace the skeletal characters.
- **Why required:** The current Rama has generic trousers and no layered traditional garments/ornaments at AAA fidelity.
- **Manual action:** Provide a rigged version or approve a Blender rigging/retopo pass.

## Priority 4 — PBR textures (CC0)

- **Poly Haven:** https://polyhaven.com/textures — CC0. Search for fabric, leather, metal, wood and stone.
- **ambientCG:** https://ambientcg.com — CC0. Search for fabric weave, leather roughness variation, brushed/engraved metal, and skin/eye micro-detail if available.
- **Required:** 2K base/rough/normal/AO for hero materials, 1K for LOD1, 512 for LOD2. Avoid 4K/8K across the board.
- **License:** CC0 (no attribution required).
- **Installation/import:** Download textures to `assets/textures/`, resize with the existing Blender pipeline, and map to Unreal material instances.
- **Why required:** Current material assets are minimal; flat/generic materials cannot meet the PBR requirement.

## Priority 5 — Animation and rigging tools

- **Mixamo:** https://www.mixamo.com — free animations with an Adobe account. Use only clips compatible with the existing skeleton/retargeter.
- **MakeHuman:** http://www.makehumancommunity.org/ — free parametric human base mesh, if a clean base is needed.
- **Material Maker:** https://www.materialmaker.org/ — free procedural material authoring.
- **Cascadeur:** https://www.cascadeur.com/ — free tier for animation/retargeting assistance.
- **License:** Check each tool's current free-tier terms before use.

## Recommended local placement

```
assets/downloads/          # original downloads, never edited
assets/generated/          # Blender exports, LODs, fixed Ravana
assets/textures/           # CC0 texture sets
Unreal/Content/MetaHumans/ # MetaHuman assets (UE-native)
Unreal/Content/Fighters/   # imported/replacement characters
```

Do not overwrite `originals/`. All experiments must use copies.