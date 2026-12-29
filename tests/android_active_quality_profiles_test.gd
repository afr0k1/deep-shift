extends SceneTree
# Confirm existing reversible quality presets in a genuine late-game save.
# Headless does not prove that the graphics driver renders the programmed scale.
const Game:=preload("res://game/main.tscn")
const Save:=preload("res://game/mission_save.gd")
func _initialize()->void:call_deferred("_test")
func tap(control:Control)->void:
	var at:=control.get_global_rect().get_center()
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=0;e.position=at;e.pressed=down
		Input.parse_input_event(e);Input.flush_buffered_events();await process_frame
func _test()->void:
	root.size=Vector2i(1280,720)
	var game:=Game.instantiate();root.add_child(game);await process_frame
	game.set_process(false);game.menu._continue_button.pressed.emit();await process_frame
	assert(game.current_id=="m25" and game.sim.elapsed_ticks==4443)
	var before:=Save.capture(game.current_id,game.sim)
	for x in [["low",0,.76,0,3,false],["medium",1,.94,1,8,true],["high",2,1.0,2,12,true],["medium",1,.94,1,8,true]]:
		game._open_graphics();await process_frame;await process_frame
		game.graphics_menu._quality.select(x[1])
		await tap(game.graphics_menu._apply)
		assert(game.graphics.snapshot().quality==x[0])
		assert(is_equal_approx(root.scaling_3d_scale,x[2]) and root.msaa_3d==x[3])
		assert(game.light_rig._max_spill==x[4] and game.light_rig._key.shadow_enabled==x[5])
		game.light_rig.render(game.sim,game.world.terrain_revision())
		assert(Save.capture(game.current_id,game.sim)==before)
		var lights:int=game.light_rig._spill.filter(func(l):return l.visible).size()
		print("ANDROID_QUALITY_PROFILE ",x[0]," render_scale=",root.scaling_3d_scale," msaa_enum=",root.msaa_3d," local_light_cap=",x[4]," visible_local_lights=",lights," shadow=",x[5])
		await tap(game.graphics_menu._back)
		assert(not game.graphics_menu.visible)
	print("ANDROID_QUALITY_ROUNDTRIP_OK: existing presets, unchanged simulation, medium restored")
	quit()
