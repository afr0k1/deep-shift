# v307: from loose mineral to hand-carried cargo

Retail references (viewed before implementation):
- [Driller Night!, 1:27–1:32](https://www.twitch.tv/videos/882754321?t=0h1m27s): two separate miners approach the store carrying legible green crystals in front of their bodies. We use reflected colour on the glove materials for clarity; this is our interpretation, not a reconstruction of a retail dynamic light.
- [Water Lot of Fun, 2:14–2:15](https://www.twitch.tv/videos/886824135?t=0h2m14s): two loose green specimens keep their places against the rubble while a nearby miner moves. This clip does not show one of that pair being picked up. No video or game assets have been included.

Previously the layout RNG advanced across both resource types, with a second layout for pure piles. Taking one ore could move, rotate and resize every remaining crystal in the same pile. The fixed, seeded positions and per-slot geometry now survive both quantity and composition changes. The previous visual is hidden before deferred destruction to prevent one frame of duplicate stock. Capped piles are still deliberately not one-to-one above the visual cap.

On foot, only the miner holding a charged crystal has a subtle green glove reflection. The existing specimen still follows both hand grips. No new mesh, light, fog reveal, resource, timing or save field. Ore, other miners and the cave are not illuminated by this detail.

Reproduce: open Driller Night!, breach (4,4), excavate the crystal seam at (4,7) and watch the worker carry it home. Verification includes real M01 and M02 gameplay plus all eleven pile seeds. The v306 wall-triangle failure was historical, not a present limitation: the later [seam geometry work](seam-render-budget.md) corrected it. Exact source archive №172 and the current №173 baseline both pass the unchanged `mineral_art_test` and `seam_mesh_budget_test`.


## Current geometry QA (№174, no production or asset changes)

Run these from the project root using the usual imported Godot project and
an isolated test profile:

```sh
godot --headless --path . --script tests/mineral_art_test.gd
godot --headless --path . --script tests/seam_mesh_budget_test.gd
godot --headless --path . --script tests/crystal_seam_reserve_mesh_test.gd
godot --headless --path . --script tests/loose_mineral_continuity_test.gd
godot --headless --path . --script tests/extended_seam_geometry_test.gd
```

The new extended geometry contract inspects **1584** actual cached meshes:
288 intact ore/crystal variants (2 minerals × 16 cardinal masks × 9 seeds),
864 partially depleted variants (three remaining-amounts for each intact
variant), and 432 directional crystal cuts (4 masks 0/5/10/15 × 9 seeds × 3
remaining-amounts × 4 directions). It checks exact periodic seed caching,
unchanged full/partial rock and floor arrays, strictly decreasing mineral
triangle counts, finite vertices, nondegenerate faces and the original
single-tile bounds. Directional variants keep their floor, X/Z coordinates
and topology; the host height cannot increase in the cut direction. Pick
height must remain positive and inside the mesh height. Exact repeated
triangles, independent of winding, are checked in the 288 intact variants
per surface; the test does not label ordinary shared edge vertices as
duplicate triangles.

Measured on the unchanged №173 source, Godot 4.8 headless:

| Class | Peak triangles | Max absolute X/Z | Pick height range |
|---|---:|---:|---:|
| Ore | 2322 | 0.5 | 0.647481–0.997108 |
| Crystal | 2175 | 0.5 | 0.647481–0.997108 |
| Directional cut | 1582 | 0.5 | 0.434436–0.878683 |

Original limits remain **strictly <3000 triangles** and |X/Z| ≤0.501.
No exact duplicate in the full 288 matrix, no degenerate triangle
(cross-product norm squared <1e−18), no failed checks. The existing
reserve test independently passes 135 partial variants, with visible
side crowns 789→533→347→206 and 90/90 exposed faces retaining a visible
last crown; the continuity test passes all eleven seeds × five
mixed/single/capped pickup configurations and checks one visible pile per
frame and fog. No geometry was removed to obtain these numbers.

The regression has an independent negative contract:

```sh
godot --headless --path . --script tests/extended_seam_geometry_test.gd -- negative-duplicate
```

It uses the same detector on two synthetic triangles with opposite winding
and must exit **1**, reporting one duplicate and one failure. It does not
modify the original mesh. Normal full matrix tests must exit 0; missing
cases or any detected violation exit nonzero. This verifies mesh/selection
data and deterministic geometry, **not** actual raster readability,
Windows acceptance, clipping in a specific camera view or measured FPS.
