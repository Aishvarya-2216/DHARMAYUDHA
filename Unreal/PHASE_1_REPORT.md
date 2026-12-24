# DHARMAYUDHA — Phase 1 Report

## Completion status: NOT COMPLETE — blocked on manual asset acquisition/artwork

Phase 1 preflight, asset inspection, Ravana head-fix engineering, LOD pipeline, Shipping build, benchmark fixes and reporting are complete. The actual AAA character upgrade requires professional assets and/or manual modelling, rigging and art direction that cannot be truthfully produced with the current placeholder meshes. No Phase 1 visual upgrade has been claimed.

## 1. Preflight and checkpoint

- Branch: `phase-1-aaa-character-development`
- Checkpoint tag: `phase-0-baseline` at commit `4b2dd29`
- Phase 0 working tree preserved: combat, controls, animations, damage systems, ultimates, packaged build and benchmark scripts.
- Benchmark fixes landed:
  - Correct 1% low FPS = 1000 / P99 frame time.
  - `nvidia-smi` GPU utilization and GPU-wide dedicated VRAM sampling, with process counter retained.
  - Process CPU utilization normalized by wall time and core count.
  - Output resolution and scalability logging.
  - `DHARMA SPIKE` logging for frames >250 ms plus spike count/max.
- Shipping build produced and tested: 3 matches, 137.56 avg FPS, P1 5.60 ms, P95 9.65 ms, P99 14.23 ms, max 400 ms, 1244.3 MiB process RAM, 192.1 MiB RHI texture.
- Final Shipping benchmarks (all presets, three matches each) are in `Unreal/Performance/Phase1/` and summarized in `Unreal/PERFORMANCE_BASELINE.md`.

## 2. Asset inspection (existing GLBs)

| Character | Meshes | Main vertices | Main triangles | Clips | Textures | Notes |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| Rama | 16 | 6,413 | 9,755 | 22 | 9 | 2048 base texture; prototype proportions |
| Ravana | 10 | 13,605 | 22,363 | 24 | 6 | 2048 base + normal; ten-head mesh is static/bone-parented |

Ravana defect confirmed in Blender:

- `Ravana_TenHead_Crown_Fan` is the `Ravana_Nine_Additional_Heads` mesh.
- It is parented to the `Ravana_Skeleton` bone but has **no ARMATURE modifier and no vertex weights**, so the nine heads do not follow skinning/deformation correctly.
- The head mesh contains 297 disconnected islands, not nine clean head regions.
- A 42-vertex `Icosphere` with no material/parent exists as a leftover object.
- The armature has only `mixamorig:Head` / `HeadTop_End`; there are no secondary head bones.

## 3. Ravana head-fix implementation

`Unreal/Scripts/Blender/fix_ravana_heads.py` and `assets/generated/Ravana_Fixed.glb`:

- Removes the debug `Icosphere` in the Blender scene before export.
- Breaks the bone parent and adds an ARMATURE modifier to the nine-head mesh.
- Creates nine `Ravana_Head_1..9` bones parented to `mixamorig:Head`.
- Clusters the 297 islands into nine spatial groups with k-means and assigns each vertex group to its cluster.
- Preserves the original in `originals/` and exports a fixed copy.

Verified on the fixed GLB: nine head bones, all parented to `mixamorig:Head`, armature modifier present, 75 vertex groups, 9,512 vertices on the head mesh. Remaining defect: the exported GLB still contains a 42-vertex `Icosphere` node in the inspected output; cleanup/verification is required before import.

This fixes the floating/disconnected-head mechanism but does not by itself create ten artistically designed heads, optimized secondary-head animation, or a boss entrance.

## 3b. Executed Blender upgrade (Garments, armour, crown, subdivision, renders)

`Unreal/Scripts/Blender/upgrade_characters.py` was executed on separate copies and produced:

- `Rama_Upgraded.glb`: subdivided body (32,248 verts), saffron dhoti with cloud folds, gold belt, arm bangles, bow string parts retained; 43 objects.
- `Ravana_Upgraded.glb`: subdivided body (71,819 verts), black metal chest plate, seven-spike gold crown; 31 objects.
- Render evidence in `Unreal/Screenshots/Phase01/Blender/`: Rama/Ravana front, side, rear and face.
- Duplicate object cleanup was applied; the generated exports contain 20/19 meshes respectively.

The Icosphere in the imported inspection is held in Blender's `glTF_not_exported` collection, so it is not a visible scene object; it remains a GLB node that must be stripped for a clean import.

This is a real procedural upgrade layered over the existing base meshes. It does not replace the base anatomy/facial topology with MetaHuman-quality geometry, and the ten secondary heads still need artist-designed geometry/animation before AAA approval.

## 4. LOD and texture pipeline

Generated with the existing Blender automation on separate copies:

| Character | LOD | Main vertices | Main triangles | Clips | Textures |
| --- | --- | ---: | ---: | ---: | ---: |
| Rama | LOD0 | 6,413 | 9,755 | 22 | 9 |
| Rama | LOD1 | 4,290 | 5,853 | 22 | 9 |
| Rama | LOD2 | 2,455 | 2,926 | 22 | 9 |
| Ravana | LOD0 | 13,605 | 22,363 | 24 | 6 |
| Ravana | LOD1 | 9,512 | 12,348 | 24 | 6 |
| Ravana | LOD2 | 9,512 | 12,348 | 24 | 6 |

Rama LODs decimate correctly. Ravana LOD2 equals LOD1 because the pipeline currently decimates only the skinned main body and the additional-head mesh is not part of the same decimation chain; this must be fixed before LOD delivery. Textures remain at source resolution in these exports; texture streaming/LOD texture swap still requires UE material/skeletal-mesh setup.

## 5. Performance evidence (Shipping, RTX 3050, 1080p, three matches each)

| Preset | Avg FPS | 1% low | P95 ms | P99 ms | Max ms | Process RAM | GPU-wide VRAM | GPU util |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Low | 135.21 | 42.0 | 9.37 | 23.79 | 400 | 1131.1 MiB | 1928 MiB | 64% |
| Medium | 137.37 | 67.4 | 9.91 | 14.83 | 400 | 1192.0 MiB | 1872 MiB | 76% |
| High | 108.52 | 40.5 | 12.31 | 24.67 | 400 | 1214.8 MiB | 1960 MiB | 96% |
| Ultra | 120.24 | 63.7 | 12.15 | 15.69 | 400 | 1248.1 MiB | 2018 MiB | 97% |

Capped 60 FPS High test: 59.29 avg FPS, P95 16.69 ms, P99 17.00 ms, max 387.28 ms, 1099.6 MiB RAM, 1986 MiB GPU-wide VRAM, 57% GPU utilization.

High preset does not currently hit a stable 60 FPS (108.52 average, 40.5 1% low). The 400 ms spikes are logged; no >250 ms frames occurred during the Fight phase in the Shipping log. Optimization must target geometry/texture/memory and transition hitches, not just graphics settings.

## 6. Required manual downloads / actions

Exact assets, URLs, licenses, formats, sizes and install steps are in `Unreal/ASSET_MANIFEST.md` and `Unreal/ASSET_LICENSES.md`. The critical manual items are:

1. A MetaHuman-compatible Rama face/body (UE 5.9 native MetaHuman Creator or an exported MetaHuman). Epic account and MetaHuman Creator Core Data required.
2. A rigged ten-headed Ravana asset, or approval of a Blender rigging/retopo pass. The current static nine-head mesh cannot be called an AAA final boss.
3. A rigged Indian royal/warrior base for Rama trousers/garments, or approval of manual garment modeling. The Mint CC0 king/warrior models are static and need rigging.
4. CC0 PBR texture sets from Poly Haven/ambientCG for fabric, leather, metal and skin/eye detail.
5. Optional Mixamo animations, MakeHuman base, Material Maker and Cascadeur if further animation/material work is needed.

Until these are provided and integrated, the characters remain prototype-quality and Phase 1 cannot be approved.

## 7. What is done vs. what is blocked

Done:
- Phase 0 checkpoint and branch.
- Ravana head-skeleton defect identified and a fixed source export generated with nine head bones and armature weighting.
- LOD exports for both characters (Ravana LOD2 pipeline limitation documented).
- Shipping build and benchmark fixes.
- 1% low, VRAM, GPU/CPU utilization, loading and spike instrumentation.
- Asset manifest, license manifest and this report.

Blocked:
- AAA facial/body/ornament/garment upgrade.
- Professional PBR material assignment.
- Ten-head artistic design and optimized secondary-head animation.
- Cinematic boss entrance/Niagara/Sequencer presentation.
- Visual approval and final gameplay integration of upgraded characters.
- Complete 60 FPS High stability.

## 8. Honest assessment

The current characters do not meet Tekken 8-level or AAA fighting-game presentation. The existing meshes are low-to-mid-poly prototype assets with simple materials and a broken/under-integrated ten-head setup. Adding colors, bloom or rendering settings would not fix this. The next work must be asset acquisition/manual modelling and rigging, followed by in-engine validation and performance retargeting.