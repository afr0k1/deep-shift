extends SceneTree
const Game=preload("res://game/main.tscn")
func _initialize():call_deferred("go")
func key(code):
	for pressed in [true,false]:
		var e:=InputEventKey.new();e.keycode=code;e.pressed=pressed;root.push_input(e,true)
func go():
	var g=Game.instantiate();root.add_child(g)
	for i in 3:await process_frame
	var dir=OS.get_cmdline_user_args()[0]
	for size_ in [Vector2i(1280,720),Vector2i(800,480)]:
		root.size=size_
		for i in 3:await process_frame
		assert(g.menu._page=="home")
		assert(root.gui_get_focus_owner().text=="К первой вылазке")
		var rows=g.menu._content.find_children("*","Button",true,false);assert(rows.size()==7)
		for b in rows:assert(Rect2(Vector2.ZERO,Vector2(root.size)).encloses(b.get_global_rect()))
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(dir+"/home-%s.png"%size_.x)==OK)
		key(KEY_ENTER);await process_frame
		assert(g.menu._page=="mission" and root.gui_get_focus_owner()==g.menu._rows[0])
		key(KEY_ESCAPE);await process_frame
	print("TITLE_HOME_RETURN_OK 1280x720 800x480; seven buttons visible")
	g.queue_free();await process_frame;await process_frame;quit()
