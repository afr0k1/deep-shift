# Campaign evidence matrix
Static source references at v318; M01, M02, M03, M09, M11, M14 and M20 have since been run using ordinary input as described below. A scene test is not a human playthrough. Counts conservative: explicit launches outside campaign_playthrough only; indirect/parametrized helpers may be omitted. An assertion in a multi-mission file is not proof every mission wins.
| ID | Explicit independent scene-launch files | Examples (test basenames) |
|---|---:|---|
|M01|19|m01_crystal_grips, m01_shared_store_landing, m01_store_deck_audio, m01_store_front_handoff, chamber_contact_lifetime|
|M02|39|m02_barrier_handoff, m02_grounded_collapse, m02_legacy_recovery, m02_living_loop, m02_material_advice|
|M03|0|No earlier explicit scene launch; now m03_standard_camera_playthrough, m03_dig_dispatch_frontend_test and m03_dig_wait_frontend_test|
|M04|3|m04_crew_air, low_air_warning, staged_return_air_lesson|
|M05|7|m05_landslide_impact, m05_quota, m05_rescue_notice, m05_shield, ceiling|
|M06|3|m06_trained_recovery, frozen_frenzy, miner_diversion|
|M07|3|instant_building_assembly, land_vehicle_arrival, search_n_rescue|
|M08|1|frozen_frenzy|
|M09|9|m09_crystal_notice, m09_frozen_footfall, m09_one_click_detour, m09_rubble_foot_support, frozen_frenzy|
|M10|2|erode_works_pacing, erode_works_shortcut|
|M11|9|m11_far_dock, m11_objectives, carrier_commission, carrier_passengers, rapid_rider_cargo|
|M12|4|m12_scout_parking, follow_cursor, hover_scout, rock_hard|
|M13|5|industrial_motion, m04_crew_air, m14_crew_box, reinforcement_visual, rock_hard|
|M14|1|m14_crew_box|
|M15|6|m15_rockfall, fence_discharge, ice_spy_meal, ice_spy_pacing, native|
|M16|8|crew_vitals, crystal_charge, full_support, geology, nutrition|
|M17|4|fence_discharge, lava_den_animation, lava_laughter_meal, lava_laughter_pacing|
|M18|10|m18_oresome, advanced_placement, geology_block_construction, mine_lighting, mobile_laser_cutter|
|M19|3|m19_fire_n_water, m04_crew_air, oriented_docks|
|M20|3|m20_gauntlet_pacing, carrier_truck, miner_dock_hitbox|
|M21|6|m21_air_raiders_pacing, air_raiders_meal, air_raiders_oxygen, low_air_warning, m04_crew_air|
|M22|3|m22_lake_of_fire_pacing, air_raiders_oxygen, lava_road_heat|
|M23|2|m23_back_to_basics_pacing, slug_repellent|
|M24|26|m24_heavy_pace, m24_hot_stuff_pacing, bat_cargo, bat_panic, building_return|
|M25|8|m25_finale_presentation, m25_rocky_horror_pacing, creature_events, fence_discharge, preplaced_rock_stamp|
|T01|6|calibrated_foot_turn, m25_finale_presentation, miner_orders, miner_task_pose, mission_report|
|T02|4|t02_belt_practice, t02_tool_pickup, follow_auto_drill, miner_orders|
|T03|2|t03_classic_construction, staged_return_air_lesson|
|T04|12|t04_chassis_corner, t04_live_objective, t04_optional_boat, t04_optional_flight, t04_three_vehicles|
|T05|2|t05_charge_presentation, t05_training|
|T06|4|t06_advanced_practice, t06_laser_practice, m25_finale_presentation, opening_camera_targets|
|T07|1|t07_classic|
|T08|12|t08_defense_alert, t08_monster_toss, t08_pusher, t08_store_strike, advanced_placement|

## What these tests actually demonstrate

- All 33 are in the main suite, with scripted game/HUD actions. Its `_dig_all` enumerates simulation cells; `_order` knows coordinates. This is not a blind playtest, screen click proof, or a claim that every rule matches 1999.
- M01 and M02: fresh profile, 1280×720 real renderer and ordinary mouse/keys. Earn five M01 crystals, start M02 from the campaign browser, drill the marked gate, collect, build, save, return from the menu and finish. The runner never alters player resources, knowledge, crew or unlocks. See `m02_standard_camera_playthrough.gd`.
- M03: `m03_standard_camera_playthrough.gd` clicks five actual surveyed walls and ends with five stored crystals; optional two-layer rubble remains. Its earned profile comes from a preceding M01 or campaign run; the tester knows the intended target positions. Additional tests time real dig assignment through the debris and distinguish busy workers from no surveyed route.
- M11: `m11_standard_camera_playthrough.gd` uses an already earned M11 unlock and begins the mission afresh via menu. Five powered paths, drill/pickup on the shore, an actual sailor training click, pay for Rapid Rider, rescue, stock of 15 and victory with oxygen remaining. The optional ferry is not required by the retail victory or by the remake. Two live dock cues and motor during all 160 captured movement frames; no duplicate sound effects were added.
- M09 frozen_frenzy_frontend_test, M11 m11_far_dock_frontend_test, M19 m19_fire_n_water_frontend_test and M21/M22 pacing contain live victory checks, but tile-signal injection alone does not establish targets are visible.
- M09: Frozen Frenzy discovery, actual worker dispatch and physical arrival; M14: five-person north exit before lava, alternate south corridor after lava, and genuine stock of 20 on both routes; M20: scout, dismount, four breaches and a living worker reaches headquarters without a quota. See [field evidence and limitations](discovered-expeditions.md). Other routes and late high-quota missions still need ordinary screen-only validation. Separate T06/T07 practice variants do not equate to playing base tutorials. No native Windows GPU/input validation or blind player parity evidence.
- M21: two complete standard-view screen-input runs in m21_standard_camera_recovery, including a critical-air recovery, real road repairs, pause, goal, and stable resources after the result. See [field readability and renderer evidence](field-readability-and-rendering.md). See below for later missions. No retail map parity is implied.

- M23: two complete screen-input routes, powered south and unpowered north. Both 45 stored; three encountered slugs, actual outage on powered route. Cold-start Enter/Save/Continue and stable results. M24: actual north route after southern flood, 45 stored, save/reload at 21 and stable finish. See [field routing and volcanic recovery](field-routing-and-volcanic-recovery.md).
- Blind observation is separate from route-informed tests: one independent AI player, using only live screenshots and ordinary mouse/keyboard, replayed M02 from an earned prior campaign, completed the station using the two visible green deposits and a single road, and reported the cut-off text in its introductory card. The game reported 02:09, two crystals delivered, seven ore remaining. The corrected card includes the whole eastern wall hint. This does not claim that a human completed a fresh Windows install.

- M25: earned M23 (M25 not yet marked), physical 4→49→50 stock, actual save and Continue, first finish, optional full-window homecoming and Replay. **11/25** campaign missions have documented full ordinary-window input routes in this matrix: M01, M02, M03, M09, M11, M14, M20, M21, M23, M24, M25. The other fourteen are not declared unimplemented; ordinary complete evidence for them is still pending. See [final expedition and control benchmarks](homecoming-and-field-controls.md).
- Separate independent observation: on a fresh M01 profile the M02 and M03 rows were initially locked. A blind AI player using only the actual rendered game window and normal mouse/keys made a manual save, opened both galleries and physically delivered 5/5, and the M01 result read 02:23. Back at the campaign list both M02 and M03 were now available. A first session's Godot window disappeared after two deposits for unknown reasons; the second run succeeded. That player's observation that “К списку миссий” opens the title rather than the actual list is an actionable UX issue, not a campaign-unlock failure.

- Following the blind session, M01 and M02 now test the actual report→mission list→next mission; the old manual slot is still resumable. T01 report→T02 is separately verified. Full normal-input evidence added for M04, M05, M06, M07 (dry route), M08 and M10, bringing the count to **17/25 campaign entries**. See [specific paths and limits](early-expedition-field-trials.md). M08 direct and optional-air routes are distinct; seeing the abandoned Hover Scout in M07 and revealing HQ in M10 are not in themselves victories. M03 old vs new discipline and visibility-safe radar are included in the same early-campaign audit.

- M22: confirmed full ordinary-window input route: two actual northern breaches after the southern crossings flooded, pause/save/title/Continue at 39 and 40 physically in stock, 28.73 seconds of air. This brings source-backed 1280×720 route coverage to **18/25** campaign entries. See [field test and limits](lake-of-fire-field-route.md).

## Source-backed campaign coverage (late-field integration)

All **25/25 main missions** now have at least one route-informed full run through ordinary viewport mouse/keyboard events in a rendered Godot Linux game window, starting from the production menu and actually attaining the victory condition. This is coverage of mission completion paths, **not** 25 blind first-playthroughs, exact retail parity, all branches, or Windows performance validation. The eight lessons in the broader 33/33 scripted suite are not counted as eight completed ordinary-window trials. The 48 historical save fixtures are a separate compatibility check.

| Additional mission | Evidence |
| --- | --- |
| M12 Water Works | New PC game/earned menu unlock, water command refused for a grounded Hover Scout, dry crossing, parked on far shore, Save/Continue and 20 crystals physically delivered. See [field visuals and sound](late-field-materials-and-scout-audio.md). |
| M13 Rock Hard | 5 crew, no station or fence. 19 saved, actual 20 after 18 deliveries. A separate seeded 8→9-crew probe, not the five-crew full run, covers the slug branch. [Routes](rock-hard-and-ice-spy-field-routes.md) |
| M15 Ice Spy | Live ice/rockfall, saved 24 stored and achieved 25 with powered air. A no-station run failed at 23. [Routes](rock-hard-and-ice-spy-field-routes.md) |
| M16 Split Down The Middle | Cold biome and isolated expedition. North or south alone works; save at 24, 25=7 initial+18 deliveries. [Routes](m16-ice-divide.md) |
| M17 Lava Laughter | Both emerging monsters, one loose-crystal bite after Continue, no fence; 29→30 in stock. [Routes](lava-laughter-and-fire-n-water-field-routes.md) |
| M18 Oresome | Clear two rubble layers, lay the energy route, recover three existing buildings, harvest/Save at 34 then win at 35. With fence 33 actual deliveries, without fence 34 as one crystal is taken. [Routes](oresome-field-hq.md) |
| M19 Fire ’n Water | 35 stored via both paths; boat rescue adds one worker without substituting for quota; Save/Continue at 34, south actually floods. [Routes](lava-laughter-and-fire-n-water-field-routes.md) |

## Base tutorial route evidence (after v328)

All eight base lessons now also have ordinary screen-input victories, separate from the scripted matrix above. [Route guide, controls and evidence limits](tutorial-field-guide.md).
