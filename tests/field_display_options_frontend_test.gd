extends "res://tests/tactical_mouse_pointer_test.gd"
const Prefs=preload("res://game/graphics_settings.gd")
const Save=preload("res://game/mission_save.gd")
const GATE:=Vector2i(4,4)
func option_bounds(ui):
	var frame_rect:Rect2=ui._frame.get_global_rect()
	var bounds:=Rect2(Vector2.ZERO,Vector2(root.size))
	print("FIELD_OPTIONS_LAYOUT size=",root.size," frame=",frame_rect," buttons=",ui._apply.get_global_rect())
	assert(bounds.encloses(frame_rect))
	for control in [ui._field_hints,ui._cave_light,ui._quality,ui._hud_scale,ui._fullscreen,ui._vsync,ui._edge_pan,ui._orbit_speed,ui._sound_volume,ui._machine_volume,ui._music_volume,ui._apply,ui._back]:
		assert(control.is_visible_in_tree() and bounds.encloses(control.get_global_rect()))
	var controls:Array=[ui._field_hints,ui._cave_light,ui._quality,ui._hud_scale,ui._fullscreen,ui._vsync,ui._edge_pan,ui._orbit_speed,ui._sound_volume,ui._machine_volume,ui._music_volume,ui._apply,ui._back]
	for i in controls.size():
		for j in range(i+1,controls.size()):assert(not controls[i].get_global_rect().intersects(controls[j].get_global_rect()))
func open_opts():
	key(KEY_F10);await process_frame;await process_frame;assert(g.graphics_menu.visible)
func close_opts():
	input_click(g.graphics_menu._back.get_global_rect().get_center());await process_frame;assert(not g.graphics_menu.visible)
func apply_options(hints:bool,bright:bool):
	var ui=g.graphics_menu
	if ui._field_hints.button_pressed!=hints:input_click(ui._field_hints.get_global_rect().get_center())
	var slider:Rect2=ui._cave_light.get_global_rect()
	input_click(Vector2(slider.end.x-1 if bright else slider.position.x+1,slider.get_center().y))
	assert(ui._field_hints.button_pressed==hints and ui._cave_light.value==(130 if bright else 70))
	input_click(ui._apply.get_global_rect().get_center());await process_frame;await process_frame
	assert(g.graphics.snapshot().field_hints==hints and g.graphics.snapshot().cave_light==ui._cave_light.value)
	assert(g.world.field_hints_enabled==hints)
	option_bounds(ui)
func go():
	root.size=Vector2i(800,480)
	var args:=OS.get_cmdline_user_args()
	if not "read" in args:
		# An exact old-style profile fixture: defaults for missing newer controls.
		var prior:=ConfigFile.new();prior.set_value("graphics","orbit_speed",77);prior.set_value("graphics","quality","low")
		assert(prior.save(Prefs.SAVE_PATH)==OK)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	if "read" in args:
		assert(not g.graphics.snapshot().field_hints and g.graphics.snapshot().cave_light==130 and g.graphics.snapshot().orbit_speed==77)
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m01" and g.sim.queued.has(GATE) and not g.world.field_hints_enabled and g.light_rig._cave_light_scale==1.3)
		var at:=screen_cell(GATE);assert(at.is_finite());motion(at);assert(not g.world._field_tip.visible)
		clock_until("saved job actually completes with hints disabled",func():return g.sim.cells[GATE] in ["floor","rubble"],25.)
		key(KEY_ESCAPE);await process_frame;assert(g.pause_menu.visible and g.paused)
		var button:Button
		for b in g.pause_menu._buttons:
			if b.text=="Графика и звук":button=b
		assert(button!=null);input_click(button.get_global_rect().get_center());await process_frame;await process_frame
		assert(g.graphics_menu.visible and g.paused and not g.graphics_menu._field_hints.button_pressed and g.graphics_menu._cave_light.value==130)
		await apply_options(true,false);await close_opts();assert(g.pause_menu.visible and g.paused)
		key(KEY_ESCAPE);g._process(0.);assert(not g.paused)
		assert(g.light_rig._cave_light_scale==.7)
		var next:=Vector2i(4,7);g.world.focus_cell(next,7.);g.world.render(g.sim,0.);var point:=screen_cell(next);assert(point.is_finite());motion(point);assert(g.world._field_tip.visible)
		print("FIELD_OPTIONS_COLD_OK restored profile and active mission, job finished, hints and light reversed without restart")
		quit();return
	await launch_row(0);g.set_process(false);g._process(0.)
	var at:=screen_cell(GATE);assert(at.is_finite());motion(at);assert(g.world._field_tip.visible)
	if "baseline" in args:
		assert(not g.graphics.snapshot().has("field_hints") and not g.graphics.snapshot().has("cave_light"))
		await open_opts()
		assert(not g.graphics_menu.get("_field_hints") and not g.graphics_menu.get("_cave_light"))
		print("FIELD_OPTIONS_BASELINE_MISSING real Settings has neither control")
		quit();return
	assert(g.graphics.snapshot().field_hints and g.graphics.snapshot().cave_light==100 and g.graphics.snapshot().orbit_speed==77)
	var ambient:float=g.light_rig._env.ambient_light_energy;var key_light:float=g.light_rig._key.light_energy
	var fog=g.light_rig._env.fog_density;var revealed=g.sim.revealed.duplicate();var tick:int=g.sim.elapsed_ticks
	var local_lamps: Array = g.light_rig._spill.map(func(l):return [l.visible,l.light_energy,l.position,l.light_color])
	await open_opts()
	for size in [Vector2i(800,480),Vector2i(960,540),Vector2i(1024,600),Vector2i(1280,660),Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=size;await process_frame;await process_frame;option_bounds(g.graphics_menu)
	root.size=Vector2i(800,480);await process_frame;await process_frame
	await apply_options(false,true)
	assert(is_equal_approx(g.light_rig._env.ambient_light_energy,ambient*1.3) and is_equal_approx(g.light_rig._key.light_energy,key_light*1.3))
	assert(g.light_rig._env.fog_density==fog and local_lamps==g.light_rig._spill.map(func(l):return [l.visible,l.light_energy,l.position,l.light_color]))
	assert(g.sim.elapsed_ticks==tick and g.sim.revealed==revealed and not g.world._field_tip.visible)
	var loaded:=Prefs.new();assert(loaded.load_preferences()==OK and loaded.snapshot().cave_light==130 and not loaded.snapshot().field_hints)
	var independent:=Prefs.new();independent.set_preferences({"cave_light":999,"field_hints":1});assert(independent.snapshot().cave_light==130 and independent.snapshot().field_hints)
	independent.set_preferences({"cave_light":-5,"field_hints":false});assert(independent.snapshot().cave_light==70 and not independent.snapshot().field_hints)
	await close_opts();g._process(0.);at=screen_cell(GATE);assert(at.is_finite());motion(at);assert(not g.world._field_tip.visible)
	input_click(at);g._process(0.);assert(g.sim.queued.has(GATE))
	input_click(at);g._process(0.);assert(not g.sim.queued.has(GATE))
	input_click(at);g._process(0.);assert(g.sim.queued.has(GATE))
	key(KEY_F5);assert(Save.read_slot().state.queued.has(GATE))
	# Renderer preset and local pools may be changed without resetting chosen scale.
	g.light_rig.set_quality("high");g.light_rig.set_local_pools(false)
	assert(is_equal_approx(g.light_rig._env.ambient_light_energy,.39*1.3) and is_equal_approx(g.light_rig._key.light_energy,.78*1.3))
	print("FIELD_OPTIONS_WRITE_OK real click off, queue/cancel/save intact; ambient=",ambient,"->",ambient*1.3," key=",key_light,"->",key_light*1.3," fog unchanged, local lamps unchanged, profile stored")
	quit()
