# Super Teleport ring activity

Reference: Rock Raiders Windows PC instruction manual, printed p.70 (Super Teleport), [archived manual](https://brickshelf.com/gallery/AlphaPrime/RockRaiders/rock_raiders_pc_manual.pdf). The powered structure is the gateway for large machinery. Exact original animation timing was not established. The existing authored ring mesh, foundation, materials and machinery behavior remain unchanged.

Previously the ring rotated on its own frame callback (.83 rad/wall-sec) and already stopped on tactical pause, but did not track the gameplay clock or speed and started at zero on reload. It now shares active simulation time: .83/.8 rad/simulation-sec, deterministic site offset. Its pose is reproducible on cold Continue, and dark pads have no ring, as before. Clocking a hidden ring during assembly does not expose it; the existing physical assembly remains in control of visibility. Old powered node is hidden immediately during a power rebuild, preventing a stale visible ring while deletion is queued. No change to teleport rules, prices, crew training, power or refunds.

## Actual M24 verification (Linux Godot 4.8 headless)

- Genuine paid heavy deck after preparing the two-cell approach and mined resources. Baseline 24 simulation ticks did not move the ring until its separate frame callback.
- Candidate: 24 ticks at 5fps, 30fps and 2x in half a second each produce .83 radians (within 0.000001 rad). Actual tactical Pause plus real wall timer preserves angle and clock. Powered F5 at tick 822: ring angle 3.021576881; independent cold Continue exactly restores it, turning off removes it immediately and repowering at the same clock restores it.
- Original Loader Dozer route at its original simulation timing still passes, including physical road/deck, dark save and restart, quick launch/driver, right-click clearing, wheels, articulated scoop and one impact per rubble layer.
- Campaign 33/33; all 48 archived saves; six HUD sizes times three densities.
- Rendering not available; actual transforms inspected, no image/native Windows or audio listening claim.
- Independent real empty deck ordering: stock 5→1, queued driver, actual training/boarding and 1 rubble layer clears across another cold Continue; separate saved empty-deck return creates four crystals at (4,9), next cold Continue physically delivers 1→5 in 1.73s. Separate branches tested from their respective intended saves.
