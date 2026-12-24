extends SceneTree
# Cold process: read the title, never edit campaign progress, never save a mission.
func assert_probe(flag:Array)->bool:
	flag[0]=true
	return true

func _initialize():call_deferred("go")
func go():
	var args=OS.get_cmdline_user_args()
	var expected=[] if args[0]=="-" else Array(args[0].split(","))
	var flag=[false];assert(assert_probe(flag))
	var data=OS.get_user_data_dir().simplify_path()
	if not flag[0] or not data.begins_with(OS.get_environment("XDG_DATA_HOME")+"/") or DirAccess.dir_exists_absolute("res://tests") or DirAccess.dir_exists_absolute("res://tools"):
		push_error("Not an isolated, asserts-enabled, production-only pack: "+data);quit(2);return
	var g=load("res://game/main.tscn").instantiate();root.add_child(g);await process_frame
	if not g.menu.visible or g.menu._page!="home" or g.completed!=expected:
		push_error("Cold campaign marks mismatch: "+str(g.completed));quit(3);return
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(args[1]+"/cold-title.png")!=OK:quit(4);return
	if args.size()>2:
		var b:Button=g.menu._continue_button
		if b.disabled:quit(5);return
		for down in [true,false]:
			var e:=InputEventMouseButton.new();e.position=b.get_global_rect().get_center()
			e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;root.push_input(e,true)
		await process_frame
		if g.current_id!=args[2] or g.sim.finished or g.completed!=expected:quit(6);return
	print("PACK_AUDIT_OK ",g.completed)
	g.queue_free();await process_frame;await process_frame;quit()
