extends "t03_relocate_power_screen.gd"
# Ordinary UI on two real legacy slots. Pass --already-returned for the second.
func go():
	var args=OS.get_cmdline_user_args()
	root.size=Vector2i(1280,720);captures=true
	g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	assert(g.current_id=="t03" and not g.sim.finished)
	if not args.has("--already-returned"):
		assert(g.sim.ore==4 and g.sim.structures[PAD].level==2)
		cell(PAD,KEY_1);g._process(0.);await process_frame
		# Compare a real off/on toggle with removal. Neither toggle spends ore.
		var power:Button=g.hud._power_action
		input_click(power.get_global_rect().get_center());g._process(0.)
		assert(g.sim.structures[PAD].manual_off and g.sim._connected.has(PAD))
		hint("Включить");await shot("01-switch-off")
		input_click(power.get_global_rect().get_center());g._process(0.)
		assert(g.sim.structures[PAD].powered and g.sim.ore==4)
		var b:Button=g.hud._return_action;assert(not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame
		await dialog_button(g._evacuation_dialog.get_ok_button())
		assert(not g.sim.structures.has(PAD) and g.sim.piles[PAD].ore==8 and g.sim.ore==4)
		g._process(0.);hint("Нет площадки")
	else:
		# Independent v333 save is immediately AFTER the return: 4 on shelf,
		# 8 on the pad's former floor; the old station is still level I.
		assert(g.sim.ore==4 and g.sim.structures[PLANT].level==1 and not g.sim.structures.has(PAD) and g.sim.piles[PAD].ore==8)
		hint("Нет площадки");await shot("independent-loaded")
	cell(PAD,KEY_G)
	clock_until("all eight reclaimed units physically delivered",func():return g.sim.ore==12 and not g.sim.piles.has(PAD),160.)
	hint("12/13");await shot("02-affordable")
	key(KEY_F4);await process_frame
	assert(g.pause_menu.visible and "Как вернуть площадку" in g.pause_menu._brief_text.text)
	await shot("02-brief-recovery")
	key(KEY_ESCAPE);await process_frame
	if g.pause_menu.visible:key(KEY_ESCAPE)
	await process_frame;assert(not g.pause_menu.visible)
	if args.has("--bypass"):
		# Keep the distant plant energized while temporarily routing around the old road.
		var bypass=[Vector2i(3,2),Vector2i(4,2),Vector2i(5,2)]
		for c in bypass:
			cell(c,KEY_2);clock_until("temporary connected road",func():return g.sim.roads.get(c,false),80.)
		assert(g.sim.ore==6)
		await reclaim_ui(ROAD);assert(g.sim.ore==8)
		cell(ROAD,KEY_4);assert(g.sim.construction_sites.has(ROAD))
		clock_until("new level I pad closes direct path",func():return g.sim._has_powered_building("teleport_pad"),150.)
		assert(g.sim.ore==0 and g.sim.structures[ROAD].level==1 and g.sim.structures[PLANT].level==1)
		for c in [Vector2i(5,2),Vector2i(4,2),Vector2i(3,2)]:await reclaim_ui(c)
		assert(g.sim.ore==6 and g.sim.roads.size()==1)
		cell(PLANT,KEY_7);g._process(0.);await process_frame
		assert(g.sim.finished and g.sim.ore==1);await shot("06-remade-network-won")
		print("T03_PAD_BYPASS_WIN 12 - 6 temporary roads +2 old road -8 pad +6 roads -5 final upgrade =1")
		quit();return
	if args.has("--rebuild-first"):
		cell(PAD,KEY_4)
		assert(g.sim.construction_sites.has(PAD));g._process(0.)
		hint("Телеплощадка");await shot("03-paid-foundation")
		clock_until("level I replacement powered",func():return g.sim._has_powered_building("teleport_pad"),160.)
		assert(g.sim.ore==4 and g.sim.structures[PAD].level==1 and not g.sim.finished)
		hint("4/5");print("REPLACEMENT_LEVEL_I_OK need only upgrade station");quit();return
	cell(PLANT,KEY_7);g._process(0.)
	assert(g.sim.ore==7 and g.sim._has_powered_building("power_station",2) and not g.sim.structures.has(PAD))
	assert(g.sim.piles.is_empty() and not g.sim.cells.values().has("ore") and g.sim.staged_seams.is_empty())
	hint("7/8")
	for size_ in [Vector2i(1280,720),Vector2i(800,480)]:
		root.size=size_;await process_frame;await process_frame
		assert(g.hud._objective.get_visible_line_count()==g.hud._objective.get_line_count())
		await shot("missing-pad-%d"%size_.x)
	root.size=Vector2i(1280,720);await process_frame;await process_frame
	for c in g.sim.roads.keys():
		cell(c,KEY_1);g._process(0.);await process_frame
		assert(g.hud._road_reclaim_button.visible and g.hud._road_reclaim_button.disabled)
		hint("Этот путь нужен")
	await shot("04-protected-road")
	key(KEY_ESCAPE);await process_frame;input_click(g.pause_menu._restart.get_global_rect().get_center());await process_frame
	assert(g.pause_menu.confirming_restart);await shot("05-safe-restart")
	input_click(g.pause_menu._cancel_restart.get_global_rect().get_center());await process_frame;key(KEY_ESCAPE)
	assert(not g.sim.finished and g.sim.ore==7 and not g.sim.structures.has(PAD))
	print("T03_MISSING_PAD_OK two real protected roads, empty seam, 7/8; restart confirmed only on request")
	g.queue_free();await process_frame;quit()

func reclaim_ui(c:Vector2i):
	cell(c,KEY_1);g._process(0.);await process_frame
	var b:Button=g.hud._road_reclaim_button;assert(b.visible and not b.disabled)
	input_click(b.get_global_rect().get_center());g._process(0.);assert(not g.sim.roads.has(c))
