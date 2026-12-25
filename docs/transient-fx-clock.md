# Departure and mining pulse animation clock

Reference: Windows Rock Raiders PC manual, PDF pp. 19 and 35 (return/teleport commands and Mining Laser). The same mission actions are retained; the original's exact effect durations are not established. The authored Deep Shift rings and pulse mesh/materials are unchanged. Only animation timing and lifecycle change.

The departure rings use the existing simulation clock (0.416 simulation seconds, approximately 0.52 wall seconds at normal speed), same eased vertical displacement and linear expansion. Miner and vehicle departures share the implementation. Stationary laser beam fade uses four simulation ticks, closest to the previously authored 0.17 wall seconds. Both effects stop during tactical pause, expire at simulation time, and are cleared on scene reload/reset rather than replayed from an already-completed transaction. No changes to damage, charge, power, refunds, visibility, or audio.

## Actual frontend evidence (Linux Godot 4.8 headless)

- M05: selected miner, real evacuation confirmation. Old animated tween did not advance across six manual simulation ticks yet rose 0.139224 tiles during actual paused wall time. New two rings at tick 6: phase 0.480769, height 0.467660; pause freezes them, tick 13 expires them. Cold Continue retains actual evacuation without replaying transient rings.
- T04: actual truck purchase, driver, route to (6,4), confirmed return. Both rings use the same timing; cold Continue retains the two loose refunded crystals, no truck and no phantom rings.
- M16: built and fueled the stationary laser in the actual frontend. Paid pulse width at tick 2 changes from .024 to .013 (old no fade across simulation ticks); actual pause retains the pose; changing game speed to 2x and advancing the remaining ticks removes it at tick four. Actual second shot depletes charge, cold Continue does not replay beam; physical seam worker/recharge/delivery restores the charge as before. Stationary laser baseline, T06 live pulse practice, M05 rescue and campaign compatibility passed.
- Campaign 33/33; 48 archived saves; six HUD sizes times three densities, no panel collisions and correct radar picking.

No raster or native Windows run; the tests inspect real scene nodes and simulation behavior, not subjective visual or audio quality.
