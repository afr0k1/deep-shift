extends "res://tests/campaign_field_belt_frontend_test.gd"
const AIR:=Vector2i(2,12)

func power_click():
	cell(AIR,KEY_1);await process_frame
	var b:Button=g.hud._power_action
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)

func fits():
	var h=g.hud
	var ticks:int=g.sim.elapsed_ticks
	for size in [Vector2i(800,480),Vector2i(960,600),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]:
		root.size=size;await process_frame
		for mode in ["auto","compact","large"]:
			h.set_ui_scale(mode);await process_frame;g._process(0.)
			var label:Label=h._oxygen
			var font:Font=label.get_theme_font("font")
			assert(label.text.begins_with("O₂!") and font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x<=label.size.x)
			assert(root.get_visible_rect().encloses(label.get_global_rect()))
	assert(g.sim.elapsed_ticks==ticks)
	root.size=Vector2i(1280,720);g.hud.set_ui_scale("auto");await process_frame
	print("CRITICAL_AIR_18_LAYOUTS_OK")

func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	if "fresh" in args:
		var id:="m04" if "m04" in args else "m21"
		assert(Campaign.entry(id,g.completed).unlocked);await launch_row(3 if id=="m04" else 20)
	else:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	if "old" in args:
		assert(g.current_id=="m09" and not g.sim.oxygen_economy and g.sim.structures[AIR].powered)
		await power_click()
		clock_until("real old low oxygen",func():return g.sim.oxygen_remaining<=9.,140.)
		assert(g.hud._oxygen.text.begins_with("Мало воздуха") and not g.hud._oxygen.text.contains("%"))
		print("CRITICAL_AIR_LEGACY_OK unknown original capacity not guessed")
		quit();return
	assert(g.sim.oxygen_economy)
	if "read" in args:
		assert(g.current_id=="m09" and not g.sim.structures[AIR].powered and g.hud._oxygen.text.contains("↓"))
		assert(g.hud._oxygen.text.begins_with("O₂!") and g.hud._critical_oxygen_phase==floori(float(g.sim.elapsed_ticks)/10.)%6)
		await power_click()
		assert(g.hud._oxygen.text.contains("↑") and g.hud._oxygen.text.begins_with("O₂!"))
		clock_until("real support crosses critical level upward",func():return g.sim.oxygen_remaining>10.1,10.)
		assert(not g.hud._oxygen.text.begins_with("O₂!") and g.hud._oxygen.text.contains("↑"))
		print("CRITICAL_AIR_COLD_RECOVERY_OK restored phase, rising below threshold, ordinary gauge above")
		quit();return
	if g.current_id=="m09":
		assert(g.sim.structures[AIR].powered and g.sim.oxygen_remaining==100.);await power_click()
	var threshold:float=g.sim.oxygen_capacity*.1
	var view:Transform3D=g.world.cam.global_transform
	clock_until("just above ten percent",func():return g.sim.oxygen_remaining<=threshold+.09,160.)
	assert(g.sim.oxygen_remaining>threshold and g.hud._oxygen.text.begins_with("Мало воздуха"))
	clock_until("downward critical crossing",func():return g.hud._oxygen.text.begins_with("O₂!"),2.)
	assert(absf(g.sim.oxygen_remaining-threshold)<.04 and g.hud._oxygen.text.contains("10%") and g.hud._oxygen.text.contains("↓"))
	assert(g.world.cam.global_transform.is_equal_approx(view) and not g.pause_menu.visible)
	var phase:int=g.hud._critical_oxygen_phase;var tint:Color=g.hud._oxygen.get_theme_color("font_color")
	clock_until("one subtle phase",func():return g.hud._critical_oxygen_phase!=phase,2.)
	assert(tint!=g.hud._oxygen.get_theme_color("font_color"))
	key(KEY_SPACE);assert(g.paused)
	phase=g.hud._critical_oxygen_phase;tint=g.hud._oxygen.get_theme_color("font_color");var tick:int=g.sim.elapsed_ticks
	for f in 100:g._process(1./30.)
	assert(tick==g.sim.elapsed_ticks and phase==g.hud._critical_oxygen_phase and tint==g.hud._oxygen.get_theme_color("font_color"))
	key(KEY_SPACE);assert(not g.paused)
	var snapshot:Array=[g.sim.elapsed_ticks,g.sim.crystals,g.sim.ore,g.sim.oxygen_remaining,g.sim.revealed.duplicate()]
	for _i in 30:g.hud.render(g.sim)
	assert(snapshot==[g.sim.elapsed_ticks,g.sim.crystals,g.sim.ore,g.sim.oxygen_remaining,g.sim.revealed])
	await fits()
	if g.current_id=="m09":
		clock_until("critical mid-state for cold Continue",func():return g.sim.oxygen_remaining<=7.5,10.)
		key(KEY_F5);assert(Save.read_slot().state.elapsed_ticks==g.sim.elapsed_ticks)
	if g.current_id=="m04":
		clock_until("empty air yields to failure",func():return g.sim.failed,20.)
		assert(not g.hud._oxygen.text.begins_with("O₂!") and g.hud._report_heading.text=="Воздух закончился")
	print("CRITICAL_AIR_CROSSING_OK ",g.current_id," reserve threshold ",threshold,", no camera steering or hidden resource changes")
	quit()
