# M04: voluntary return with limited air

Based on the [original PC manual, p.16](https://device.report/m/da427377cd7546edb2e82fd9c673a473f6061a719ef4a1a007b1a7ed23567eda.pdf#page=16): sending a selected Rock Raider to safety is separate from automatic return on shield depletion. This feature is scoped to new M04 missions. No change to a miner's shield, job duration, movement speed, oxygen formula or authored deadlines. An evacuated miner no longer consumes air or occupies a physical bay. The last active worker or a worker busy in transit cannot volunteer. Earlier M04 saves retain their old rules.

The original 2dc08e3 STOP included the mechanic but not a verified route. Its preparation test stayed zoomed in after the name dialog, putting later dig targets under the HUD or outside the view. The verification now uses F5 and a new process's ordinary Continue before issuing all five M03 dig orders; gameplay was not changed to make the test pass.

## Verified on 2026-12-26

Godot 4.8 headless, native scene/input handlers, an isolated profile, no injected campaign unlocks. Times below are elapsed seconds of ordinary 1× play (the test advances the frontend at 30 frames/s), not raw internal tick time. No native desktop, raster or listening acceptance is implied.

* Fresh M01 and M02 wins (M02 262.23 s); actual M03 belt upgrade (5.33 s) and Cyrillic name. F5, restart, Continue; five clicked walls, five crystals, M03 win at 104.77 s of the resumed route.
* On M04 the same specialist arrived at 1.50 s. Cancel left the crew and oxygen unchanged; confirm sent him safely without creating shield data. Three active miners became two; oxygen loss fell from 1.5 to 1.0 per second. Saved stable identity, belt, edited name and safe-return record. Four altered save cases were rejected.
* Fresh process, Continue: a moving worker could not depart. After arrival he could; two active became one, oxygen loss 1.0 to 0.5. The last worker could not leave. The single remaining miner completed the powered generator at 21.60 s and life support at 49.30 s of the cold route, with 61.60 oxygen left. M06 recruited the same veteran in 1.50 s, with the edited name and belt intact.
* A separate copy of the M04 save called a replacement onto the exact vacated Tool Store bay (3,3) in 1.50 s. The departed model stayed hidden, the new one was visible, and the veteran identity was not duplicated. Both distinct indexed records saved.
* The original pre_crew_air_m04_v31 and pre_staged_m04_v31 fixture bytes were independently opened through Continue. Neither gained the action. Regression: 33/33 scenarios, 48/48 archived saves and 18 HUD size/density combinations.

### Reproduce

Use a fresh private XDG_DATA_HOME. Run tests/m02_standard_camera_playthrough.gd; then tests/m04_voluntary_evacuation_frontend_test.gd in separate Godot processes with -- prepare-name, graduate, write, read, recall, respectively. Branch a copy of the post-write profile for -- refill-bay. To check a historical save, copy an original M04 fixture into a separate private profile's mission_save.rrs and run -- legacy-read. The archived-slot suite checks envelope integrity independently.
