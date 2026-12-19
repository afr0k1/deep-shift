extends SceneTree
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Graphics=preload("res://game/graphics_settings.gd")
var g
func _initialize():call_deferred("go")
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("m02");g.set_process(false)
	var w=g.world
	w.set_process(false)
	assert(w.edge_pan_enabled and g.graphics.snapshot().edge_pan)
	var map_center:=Vector2i(5,4)
	w.focus_cell(map_center)
	var center:Vector2=root.get_visible_rect().get_center()
	var edge:=Vector2(center.x,2.)
	var pointer:=InputEventMouseMotion.new()
	pointer.position=edge
	pointer.relative=Vector2(0,-12)
	w._input(pointer)
	var start:Vector3=w.pan
	var initial_clock:float=g.sim.elapsed_active_seconds()
	hold(edge,8,1./60.)
	assert(w.pan.is_equal_approx(start),"edge click has a dwell")
	hold(edge,20,1./60.)
	var first:float=w.pan.distance_to(start)
	var later_start:Vector3=w.pan
	hold(edge,28,1./60.)
	var later:float=w.pan.distance_to(later_start)
	assert(first>.15 and later>first*1.50 and later<6.0)
	var moved:Vector3=w.pan
	hold(center,30,1./60.)
	assert(w.pan.is_equal_approx(moved))
	hold(edge,30,1./60.,true,true)
	assert(w.pan.is_equal_approx(moved),"drag does not edge scroll")
	hold(edge,30,1./60.,false)
	assert(w.pan.is_equal_approx(moved),"inactive window does not edge scroll")
	g._open_pause_menu()
	hold(edge,30,1./60.)
	assert(w.pan.is_equal_approx(moved),"pause cancels edge scroll")
	g._close_pause_menu()
	w.set_view_mode("eye")
	hold(edge,30,1./60.)
	assert(w.pan.is_equal_approx(moved),"crew camera is independent")
	w.set_view_mode("top")
	w.focus_cell(map_center)
	start=w.pan
	g._view_action("radar")
	var under_radar:Vector2=g.radar.panel.get_global_rect().position+Vector2(24,2)
	assert(under_radar.y<.025*root.get_visible_rect().size.y and w._is_crew_pointer_blocked(under_radar))
	hold(under_radar,60,1./60.)
	assert(w.pan.is_equal_approx(start))
	g._view_action("radar")
	var points:Array[Vector3]=[]
	for fps in [30,60,120]:
		w.focus_cell(map_center);w._reset_edge_pan()
		hold(edge,fps,1./float(fps))
		points.append(w.pan)
	assert(points[0].distance_to(points[2])<.08 and points[1].distance_to(points[2])<.08)
	assert(g.sim.elapsed_active_seconds()==initial_clock)
	g._open_graphics()
	assert(g.graphics_menu._edge_pan.button_pressed)
	g.graphics_menu._edge_pan.button_pressed=false
	g.graphics_menu._apply.pressed.emit()
	g._close_graphics()
	hold(edge,60,1./60.)
	assert(w.pan.is_equal_approx(points[2]) and not w.edge_pan_enabled)
	var prefs:=Graphics.new()
	assert(prefs.load_preferences()==OK and not prefs.snapshot().edge_pan)
	g._open_graphics()
	g.graphics_menu._edge_pan.button_pressed=true
	g.graphics_menu._apply.pressed.emit()
	await capture("option")
	g._close_graphics()
	w.focus_cell(map_center);w._reset_edge_pan()
	await capture("start")
	hold(edge,60,1./60.)
	await capture("shift")
	print("EDGE_PAN_OK dwell -> accelerated, initial %.3f tiles, later %.3f tiles, settings stored, same 30/60/120 fps; HUD/pause guarded"%[first,later])
	quit()
func hold(at:Vector2,n:int,dt:float,focused:=true,dragging:=false):
	for _i in n:g.world._tick_edge_pan(at,dt,focused,dragging)
func capture(label:String):
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or args.is_empty() or not args[-1].ends_with(".png"):return
	g.light_rig.render(g.sim,g.world.terrain_revision());g.hud.render(g.sim)
	await process_frame;await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(args[-1].replace(".png","-"+label+".png"))==OK)
