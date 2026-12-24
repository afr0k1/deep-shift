extends SceneTree
const Game:=preload("res://game/main.tscn")
const Save:=preload("res://game/mission_save.gd")
var g
func _initialize():call_deferred("go")
func click(b:Button):
	assert(b.is_visible_in_tree() and not b.disabled and Rect2(Vector2.ZERO,root.size).encloses(b.get_global_rect()))
	var p=b.get_global_rect().get_center()
	var m=InputEventMouseMotion.new();m.position=p;root.push_input(m,true)
	for down in [true,false]:
		var e=InputEventMouseButton.new();e.position=p;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;root.push_input(e,true)
func key(code:Key):
	for down in [true,false]:
		var e=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down;root.push_input(e,true)
func shot(name:String):
	if DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().is_empty():return
	await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"/"+name+".png")
func go():
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=["m01"];g.menu.mission_selected.emit("m02");g.set_process(false)
	for sz in [Vector2i(800,480),Vector2i(1280,720),Vector2i(2560,1080)]:
		root.size=sz;await process_frame;await process_frame
		g._process(.4)
		var stamp:int=g.sim.elapsed_ticks
		assert(stamp>0)
		if sz.x==1280:await shot("field")
		click(g.hud._menu);await process_frame
		assert(g.paused and g.pause_menu.visible)
		g._process(.4);assert(g.sim.elapsed_ticks==stamp)
		if sz.x==1280:await shot("pause")
		click(g.pause_menu._save);assert(Save.read_slot().state.elapsed_ticks==stamp)
		click(g.pause_menu._buttons[2]);assert(g.graphics_menu.visible)
		key(KEY_ESCAPE);assert(g.pause_menu.visible and not g.graphics_menu.visible)
		click(g.pause_menu._restart);await process_frame
		assert(g.pause_menu.confirming_restart and g.pause_menu._cancel_restart.has_focus())
		key(KEY_ESCAPE);assert(not g.pause_menu.confirming_restart and g.sim.elapsed_ticks==stamp)
		click(g.pause_menu._buttons[3]);await process_frame
		assert(g.menu.visible);click(g.menu._continue_button);await process_frame
		assert(g.current_id=="m02" and g.sim.elapsed_ticks==stamp and not g.pause_menu.visible)
		g._process(.5);var later:int=g.sim.elapsed_ticks;assert(later>stamp)
		key(KEY_ESCAPE);await process_frame;await process_frame;click(g.pause_menu._restart);await process_frame
		# Enter defaults to cancellation, never reset or overwrite the save.
		key(KEY_ENTER);await process_frame
		assert(not g.pause_menu.confirming_restart and g.sim.elapsed_ticks==later)
		click(g.pause_menu._restart);await process_frame;click(g.pause_menu._accept_restart);await process_frame
		assert(g.sim.elapsed_ticks==0 and not g.paused and not g.pause_menu.visible and Save.read_slot().state.elapsed_ticks==stamp)
		key(KEY_ESCAPE);await process_frame;key(KEY_ESCAPE);assert(not g.paused)
		print("PAUSE_ACTIONS_OK ",sz," saved=",stamp," restart retained the last on-disk checkpoint")
	g._show_menu();g.queue_free();await process_frame;await process_frame;await process_frame;quit()
