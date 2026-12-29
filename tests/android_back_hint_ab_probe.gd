extends SceneTree
const Game=preload("res://game/main.tscn")
var g:Node
func _initialize()->void:call_deferred("go")
func tap(b:Control)->void:
	for down in [true,false]:
		var e=InputEventScreenTouch.new();e.position=b.get_global_rect().get_center();e.index=0;e.pressed=down
		Input.parse_input_event(e);Input.flush_buffered_events();await process_frame
	g._process(0.)
func go()->void:
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	for b in g.menu._content.get_children():
		if b is Button and b.text=="Обучение":await tap(b);break
	await tap(g.menu._rows[0]);await tap(g.menu._rows[0].get_node(g.menu._rows[0].focus_neighbor_right))
	assert(g.current_id=="t01")
	var old_hint:bool="ЛКМ" in g.hud._hint.text
	await tap(g.hud._touch_keys["touch_move"]);assert(g.world.touch_mode=="move")
	var tick:int=g.sim.elapsed_ticks
	g.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);g._process(0.)
	var old_back:bool=g.pause_menu.visible
	assert(g.world.touch_mode=="tap" and g.sim.elapsed_ticks==tick)
	var old:bool="--expect-old" in OS.get_cmdline_user_args()
	assert(old_hint==old and old_back==old)
	if not old:
		assert(not g.paused and not g.hud._touch_keys["touch_move"].button_pressed)
		for action in ["pickup","rubble","assist"]:
			await tap(g.hud._touch_keys["touch_"+action]);assert(g.world.touch_mode==action)
			g.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);g._process(0.)
			assert(g.world.touch_mode=="tap" and not g.paused and not g.hud._touch_keys["touch_"+action].button_pressed)
		g.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);g._process(0.)
		assert(g.pause_menu.visible and g.paused)
		await process_frame;await process_frame;await tap(g.pause_menu._resume);assert(not g.paused)
		# App pause is not Back: it must still save while a command is armed.
		await tap(g.hud._touch_keys["touch_move"]);assert(g.world.touch_mode=="move")
		g.notification(Node.NOTIFICATION_APPLICATION_PAUSED);g._process(0.)
		assert(g.paused and g.pause_menu.visible and g.world.touch_mode=="tap" and not g._valid_slot().is_empty())
		print("BACK_CANCEL_FOUR_MODES_AND_BACKGROUND_SAVE_OK")
	print("BACK_HINT_AB old_mouse_hint=",old_hint," back_opens_pause_with_armed_action=",old_back);quit()
