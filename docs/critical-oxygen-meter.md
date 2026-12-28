# Critical oxygen: a quiet signal within the existing HUD

[OpenLRR's reconstruction of the Windows game, GameState.cpp lines 1702–1737](https://github.com/trigger-segfault/OpenLRR/blob/2f6743cfabd40d43024e5d32737c9ff55a05030f/src/openlrr/game/GameState.cpp#L1702-L1737) distinguishes critical oxygen at or below 10%, including an O₂ indicator and an audio loop. We adopted the percentage boundary and a visible oxygen symbol, not the original sound, artwork, message cadence or literal flash.

In the existing oxygen slot, a known reserve at or below 10% now reads, for example, **O₂! 10% · 00:08 ↓**. The text stays continuously readable; the red tint varies only slightly over a two-simulation-second cycle. The symbol, percentage and direction do not rely on colour. Recharging below the boundary changes the arrow to ↑. Above it the ordinary gauge returns; a terminal mission result supersedes the warning. No sound plays, the camera never moves, and this does not add a radio panel or take focus. The pre-existing 30/15 remaining-unit warnings still work. An older save with no known capacity does not acquire a guessed percentage.

Actual 1× frontend input/scene tests in Godot 4.8 headless:
* On M04, M09 and M21, the ordinary warning immediately above 10% changed at 8.5/85, 10/100 and 8/80 reserve units respectively. Percentage, countdown, direction and colour state passed at all six viewport sizes × three HUD densities for each scenario.
* Space paused the shade, time and meter exactly. Thirty redraws changed no tick, oxygen, material or visible cell. On M04 reaching empty cleared the alert in favour of the air-loss report.
* On M09, after a real powered station was switched off, F5 at 7.5 reserve then a different process's Continue restored the current shade from the saved simulation tick. Switching the station on gave an upward arrow while still below 10%; returning above 10% cleared the critical display. No new save fields. A genuine older M09 slot with unknown capacity kept its original time-only warning.
* Previous warning checks, 33/33 scenarios, 48 archived saves and 18 general HUD size/density combinations passed; no new native raster imagery was available.

Reproduce with tests/critical_air_meter_frontend_test.gd -- fresh m04 or fresh m21 on an earned campaign; for M09 use the fully recharged powered save produced by tests/m09_life_support_frontend_test.gd, then -- write and -- read in separate processes. -- old uses the genuine pre-air-network M09 powered slot.
