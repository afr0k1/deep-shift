extends SceneTree
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
var g
var focused:Array=[]
func _initialize():call_deferred("go")
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("m02");g.set_process(false)
	g.hud.priority_requested.emit("toggle_auto_collect")
	g._view_action("radar")
	var r=g.radar
	r.focus_requested.connect(func(c):focused.append(c))
	assert(r.visible and r._track_button.disabled)
	var overview:Rect2=r.layout
	r._plus_button.pressed.emit()
	assert(r._zoom_step==1 and r.layout.size.x>overview.size.x)
	r._minus_button.pressed.emit()
	assert(r._zoom_step==0 and r.layout.is_equal_approx(overview))
	var hidden:=Vector2i(15,2)
	assert(not g.sim.revealed.has(hidden))
	click(r._map_point(Vector2(hidden)),MOUSE_BUTTON_LEFT)
	assert(focused.is_empty() and r._worker_selected<0)
	var pos:Vector2=g.sim.workers[0].pos
	click(r._map_point(pos),MOUSE_BUTTON_LEFT)
	assert(r._worker_selected==0 and not r._track_button.disabled and focused.size()==1)
	r._track_button.pressed.emit()
	assert(r._tracking and r._zoom_step==2 and r._map_point(pos).is_equal_approx(r.MAP_AREA.get_center()))
	var pan:Vector3=g.world.pan
	g.hud.select_mode("dig");g.world.miner_pressed.emit(0)
	var goal:=Vector2i(4,5)
	assert(g.sim.revealed.has(goal))
	g.world.ground_command.emit(goal)
	assert(until(func():return g.sim.workers[0].cell==goal,12.))
	g.world.render(g.sim,.05);r.render(g.sim,.10)
	assert(g.world.pan.is_equal_approx(pan) and r._map_point(Vector2(goal)).is_equal_approx(r.MAP_AREA.get_center()))
	await capture("track")
	click(r.MAP_AREA.get_center(),MOUSE_BUTTON_WHEEL_UP)
	assert(r._zoom_step==3 and r._map_point(Vector2(goal)).is_equal_approx(r.MAP_AREA.get_center()))
	r._track_button.pressed.emit()
	assert(not r._tracking and r.layout.is_equal_approx(overview))
	click(r._map_point(Vector2(5,5)),MOUSE_BUTTON_WHEEL_UP)
	assert(r._zoom_step==1 and not r._tracking)
	r._minus_button.pressed.emit()
	await capture("map")
	g.hud.save_requested.emit();g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	assert(not r._tracking and r._worker_selected<0 and r._zoom_step==0)
	print("RADAR_TRACKING_OK real map GUI click, fog guard, independent crew tracking, wheel/header zoom, reset on Continue")
	quit()
func click(local:Vector2,id:int):
	var e:=InputEventMouseButton.new()
	e.position=g.radar.panel.get_global_transform_with_canvas()*local
	e.pressed=true
	e.button_index=id
	g.radar._pick(g.radar.panel.make_input_local(e))
func until(check:Callable,seconds:float)->bool:
	for _i in ceili(seconds/.05):
		if check.call():return true
		if g.sim.failed:return false
		g.sim.advance(.05);g._update_fog()
	return check.call()
func capture(label:String):
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or args.is_empty() or not args[-1].ends_with(".png"):return
	g.light_rig.render(g.sim,g.world.terrain_revision());g.hud.render(g.sim)
	var d:Vector3=-g.world.cam.global_basis.z
	g.radar.set_camera_pose(Vector2(g.world.center.x+g.world.pan.x,g.world.center.z+g.world.pan.z),Vector2(d.x,d.z))
	g.radar.render(g.sim,.10)
	await process_frame;await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(args[-1].replace(".png","-"+label+".png"))==OK)
