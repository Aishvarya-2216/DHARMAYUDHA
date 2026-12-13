# DHARMAYUDHA — CHARACTER_ASSET_STATUS

Generated 2026-12-12 by tools/character_pipeline (MPFB2 in Blender 5.3 headless).
Pipeline: MPFB create_human (macro phenotype) -> game_engine rig (53 bones) -> skin/garment/hair .mhclo/.mhmat (installed MM community packs) -> skin/clothes tint -> faction extras -> weapon -> auto-calibrated baked actions (17 clips) -> decimate to <=~40k polys -> textures downscaled (diffuse <=1024, normal <=512) -> GLB + sidecar JSON + report JSON + .blend.
Runtime: scripts/characters/fighter.gd _try_load_glb_visual() loads res://assets/models/characters/<id>.glb, applies sidecar yaw_offset_rad, hides procedural model, drives clips via _animate_glb(). Procedural model remains fallback if GLB missing.
Verification: tests/glb_all_test.tscn PASS 43/43 (GLB visual + AnimationPlayer + 17 clips + head/hand_r skeleton bones); windowed facing dot=1.00 Rama/Ravana/Hanuman/Kumbhakarna (tests/glb_shot_test*.tscn).
Known limitations (honest): garments are tinted MPFB library pieces (viking tunic / scifi guardian armour), not bespoke sculpted Ramayana armour — a future sculpt/texture pass per hero is still owed. Rama blue skin tint is in the material graph but was inconclusive in warm arena light pixel analysis. Jatayu = humanoid base + feather-fan wings (no full avian remodel). Extras bound to bones: tails->pelvis, wings->spine_03, extra heads/ten-head crown->head. Editable .blend files are intentionally NOT texture-packed (small, reference MPFB library textures); runtime texture copies live in assets/textures/characters/ (git-ignored, embedded in GLB). MPFB haireditor pack 404 on both mirrors — system hair packs used instead.

| Character | Height m | Polys | GLB MB | Custom extras | Clips | Ref PNG | Warnings |
|---|---|---|---|---|---|---|---|
| rama | 1.674 | 24470 | 5.84 | - | 17 | yes | - |
| lakshmana | 1.69 | 24470 | 5.84 | - | 17 | yes | - |
| hanuman | 1.771 | 21137 | 4.05 | mace-weapon,VanaraTail | 17 | yes | - |
| sugriva | 1.645 | 20965 | 4.02 | VanaraTail | 17 | yes | - |
| angada | 1.645 | 24249 | 5.37 | VanaraTail | 17 | yes | - |
| jambavan | 2.298 | 24421 | 5.4 | mace-weapon,VanaraTail | 17 | yes | - |
| nala | 1.645 | 24249 | 5.36 | VanaraTail | 17 | yes | - |
| neela | 1.645 | 24249 | 5.36 | VanaraTail | 17 | yes | - |
| vibhishana | 1.69 | 24470 | 5.84 | - | 17 | yes | - |
| bharata | 1.697 | 24255 | 5.75 | - | 17 | yes | - |
| shatrughna | 1.703 | 24127 | 5.5 | - | 17 | yes | - |
| jatayu | 2.092 | 20675 | 4.01 | JatayuWings(10 feather cones) | 17 | yes | - |
| sushena | 1.703 | 24487 | 5.52 | VanaraTail | 17 | yes | - |
| gavaksha | 1.645 | 24249 | 5.36 | VanaraTail | 17 | yes | - |
| gandhamadana | 1.645 | 24249 | 5.36 | VanaraTail | 17 | yes | - |
| mainda | 1.645 | 24249 | 5.37 | VanaraTail | 17 | yes | - |
| dvivida | 1.645 | 24249 | 5.37 | VanaraTail | 17 | yes | - |
| kesari | 1.771 | 24421 | 5.4 | mace-weapon,VanaraTail | 17 | yes | - |
| ravana | 2.805 | 31138 | 5.9 | TenHeadCrown(10 gold/dark headlets) | 17 | yes | - |
| meghnad | 1.69 | 30196 | 5.93 | - | 17 | yes | - |
| kumbhakarna | 3.181 | 29787 | 5.48 | mace-weapon | 17 | yes | - |
| atikaya | 2.627 | 29787 | 5.48 | mace-weapon | 17 | yes | - |
| akshayakumara | 1.697 | 29981 | 5.85 | - | 17 | yes | - |
| narantaka | 1.703 | 29853 | 5.59 | - | 17 | yes | - |
| devantaka | 1.771 | 29787 | 5.48 | mace-weapon | 17 | yes | - |
| trishira | 1.697 | 30283 | 5.91 | ExtraHeads(2) | 17 | yes | - |
| prahasta | 1.703 | 29853 | 5.59 | - | 17 | yes | - |
| akampana | 1.703 | 29853 | 5.59 | - | 17 | yes | - |
| dhumraksha | 1.697 | 29981 | 5.85 | - | 17 | yes | - |
| mahodara | 2.089 | 29787 | 5.48 | mace-weapon | 17 | yes | - |
| mahaparshva | 2.027 | 29658 | 5.45 | spear-weapon | 17 | yes | - |
| vajradamshtra | 1.703 | 29853 | 5.59 | - | 17 | yes | - |
| virupaksha | 1.697 | 29981 | 5.85 | - | 17 | yes | - |
| kumbha | 2.504 | 29787 | 5.48 | mace-weapon | 17 | yes | - |
| nikumbha | 2.16 | 29787 | 5.48 | mace-weapon | 17 | yes | - |
| makaraksha | 1.748 | 29658 | 5.45 | spear-weapon | 17 | yes | - |
| maricha | 1.69 | 30196 | 5.93 | - | 17 | yes | - |
| subahu | 1.703 | 29853 | 5.59 | - | 17 | yes | - |
| khara | 1.866 | 29853 | 5.59 | - | 17 | yes | - |
| dushana | 1.912 | 29787 | 5.48 | mace-weapon | 17 | yes | - |
| tataka | 1.662 | 29830 | 6.05 | - | 17 | yes | - |
| baali | 1.645 | 20965 | 4.02 | VanaraTail | 17 | yes | - |
| parashurama | 1.741 | 24144 | 5.44 | axe-weapon | 17 | yes | - |
