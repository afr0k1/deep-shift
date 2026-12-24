# T03: returning the upgraded Teleport Pad

The [PC manual, Building Maintenance, pp. 32–33](https://brickshelf.com/gallery/AlphaPrime/RockRaiders/rock_raiders_pc_manual.pdf#page=32) distinguishes switching off from teleporting a building: construction materials remain on the ground. The costs, geometry and routes below describe Deep Shift, not retail.

Starting from a private copy of `tests/route_fixtures/t03-v332-exhausted.rrs` as mission_save.rrs, launch `tests/t03_pad_return_screen.gd` under Godot with isolated user data. The operator uses the title screen's Continue, tool keys, field clicks and confirmation buttons. It advances the game's normal simulation clock. This is a known Linux route, not a blind test or native Windows run. Supply a screenshot directory as the last user argument.

* Standard branch: switch the pad off/on, return it and physically collect eight ore (warehouse 4→12). Upgrade the station first: 7/8 left, both remaining roads protected. Inspect the reason and cancel the voluntary restart. The screen does not promise a spare road or force a restart.
* `--rebuild-first`: replace the pad in its original position for eight. Its foundation receives deliveries; the completed level-I pad works. Now only four of five ore for the station upgrade remain.
* `--bypass`: with twelve ore, lay three temporary roads north of the old line, reclaim the redundant outer road, and replace it with a new pad. The pad itself conducts power. Reclaim the three temporary roads, upgrade the original station: victory with one ore. No extra ore seam, replacement station or level-II replacement pad.
* `--already-returned` supports a second authentic save immediately after returning the pad (four stored, eight on floor, station still level I). Do not use it with the included pre-return fixture.

The investigated shortage was checked at 800×480 and 1280×720. The disconnected-pad hint is distinguished in code; removing a required road to force this state is deliberately blocked and is not counted as a separate field route. The existing station-relocation route remains in `tests/t03_relocate_power_screen.gd`.

The earlier, separate v332 depleted-vein route returns the *station*, not the pad. When an idle miner physically occupies the paid station, selecting the station now says to use **Выбрать шахтёра**, then right-click free floor. Only after he has moved does the shortage hint suggest returning the station to the ship. The original saved footprint, both states and the completed relocation are asserted by `tests/t03_relocate_power_screen.gd`; no resources or workers are inserted by this hint.
