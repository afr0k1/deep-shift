# Stage 181: live objective vs canonical goal, not a geometry regression

The old assertion in `tests/hud_objective_layout_test.gd:19` required the current M18 HUD hint to always wrap in two lines. The game now deliberately displays a shorter task-dependent live hint (via `main._oresome_field_hint()` and `hud.set_live_objective()`), distinct from the canonical `hud.field_objective` retained for F4. Exact archived stage 179 and stage 180 show identical geometry, text and visible line counts for M18. The old assertion therefore failed on both without demonstrating clipping.

Actual M18 opening hint: «Запас штаба 2/35. Расчистите завал у склада (1).» — 1/1 line. Canonical authored objective: «Накопите запас в 35 кристаллов. При необходимости перерабатывайте руду в строительные блоки.» — 2/2 lines in the same field label when used as explicit test-only stress, with the actual goal-focus badge present. This canonical text is **not** the live opening hint. The genuine road-repair stage after clearing rubble independently produces a real two-line live hint; once connected, the stock readout is one line again.

Local objective label with badge is 392×36, font 14, measured line height 20 and spacing −4, two-line capacity 36, word-smart wrap without trimming, all lines visible. Without badge width is 481. No change to the HUD or font. Scaled local-to-global label width×height (Godot scene geometry, not pixels inspected from a raster):

| Viewport | Compact | Auto | Large |
|---|---:|---:|---:|
| 800×480 | 282.24×25.92 | 295.70×27.16 | 340.06×31.23 |
| 1024×600 | 283.25×26.01 | 321.87×29.56 | 370.15×33.99 |
| 1280×720 | 303.56×27.88 | 344.96×31.68 | 396.70×36.43 |
| 1920×1080 | 354.13×32.52 | 402.42×36.96 | 462.79×42.50 |
| 2560×1080 | 354.13×32.52 | 402.42×36.96 | 462.79×42.50 |
| 3840×2160 | 460.85×42.32 | 523.69×48.09 | 602.24×55.31 |

All 18 combinations assert exact text and tooltip, expected total and visible lines, actual font/line metrics, measured string width, height capacity, viewport/head bounds and the original progress/operations/mouse-filter checks. Exact local sibling rectangles also verify visible resource, menu, title, badge, oxygen and other readouts never intersect the objective (touching operations boundary at y=85 is not collision; scaled float rounding may differ by a fraction of a pixel). Canonical stress preserves the real badge and objective rectangles, and the subsequent ordinary render restores the exact live hint and full saved simulation state.

## Real native scene interaction

- T02 and T08 existing live instructions: 18/18 each. M18 opening 18/18 (live 1/1; canonical stress 2/2), then actual F4 full canonical goal + 785-character briefing including current resource intake instructions; all 18 combinations, complete goal/progress labels, rich text body exact and scrollable from top to bottom and back via Page Down/Up; resume focus/bounds and paused simulation equality.
- Actual native mouse click using the current visible gap clears two rubble layers, giving «Запас штаба 2/35. Проложите энергопуть на расчищенной клетке (2).» — real 2/2 lines at all 18 combinations. Actual road order restores the powered headquarters at tick 72; «Запас штаба 2/35.» fully visible 1/1, badge no longer needed, all 18.
- Representative M02 native campaign card launch: live first upgrade hint 1/1, separate actual canonical 2/2 stress, F4 full independent 452-character authored briefing (including specimen/explicit pickup instructions) scrolls fully, exact state and pause behavior, all 18 combinations.
- Current complete test: exit 0, clean log. Original seven representative missions (M18/M25/M21/T02/T08/M02/M01) were additionally diagnosed under the exact same font and all 18 layouts; all live/canonical labels were at most two lines and fully visible, no progress collision.

Inputs/layouts/headless Godot only. No raster, native monitor, Windows, or subjective legibility/acceptance claim. Test/documentation only; no gameplay/production change.

Independent strict gate: the corrected test ran unmodified against the extracted exact #179 baseline as well, with identical 18-layout/physical/F4 results and exit 0. In a temporary copy of the test, forcing the canonical stress label's max visible lines to 1 raised the strict actual visibility assertion (expected 2, actual 1), exited 1 and did not print the final OBJECTIVE_LAYOUT_OK. No change to production or positive fixture to demonstrate this negative case.
