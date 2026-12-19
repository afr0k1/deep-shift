extends SceneTree
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const DOCK:=Vector2i(1,7)
const FAR:=Vector2i(4,9)
const BANK:=Vector2i(3,9)
var g
func _initialize():call_deferred("go")
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("m02");g.set_process(false)
	g._view_action("radar")
	var r=g.radar
	assert(not g.sim.revealed.has(Vector2i(15,2)))
	assert(r.panel.get_tooltip(r._map_point(Vector2(15,2))).is_empty())
	g.hud.menu_requested.emit();g.menu.mission_selected.emit("t04")
	for entry in [["road",Vector2i(1,3)],["power_station",Vector2i(1,2)],["teleport_pad",Vector2i(1,1)],["support_station",Vector2i(2,1)]]:act(entry[0],entry[1])
	assert(g.sim.structures[DOCK].powered)
	g._view_action("radar")
	assert(r.panel.get_tooltip(r._map_point(Vector2(DOCK)))=="Доки · в сети")
	click(Vector2(DOCK))
	assert(r._site_selected==DOCK and r._worker_selected<0 and not r._track_button.disabled)
	r._track_button.pressed.emit()
	assert(r._tracking and r._map_point(Vector2(DOCK)).is_equal_approx(r.MAP_AREA.get_center()))
	act("dig",DOCK);g.hud.structure_power_requested.emit();g._process(0.)
	assert(r._tracking and r.panel.get_tooltip(r._map_point(Vector2(DOCK)))=="Доки · без питания")
	g.hud.structure_power_requested.emit()
	await capture("building",Vector3(DOCK.x,.50,DOCK.y))
	r._track_button.pressed.emit()
	act("dig",DOCK)
	g.hud._transport_action.pressed.emit()
	assert(until(func():return g.sim.workers.any(func(w):return w.get("sailor",false)),260))
	act("vehicle_rider",DOCK)
	assert(until(func():return g.sim.workers.any(func(w):return w.vehicle=="rapid_rider"),260))
	var id:int=g.sim.workers.find_custom(func(w):return w.vehicle=="rapid_rider")
	g._process(0.)
	g.hud.select_mode("dig");g.world.vehicle_pressed.emit(id)
	assert(r.panel.get_tooltip(r._map_point(Vector2(g.sim.workers[id].pos)))=="Rapid Rider")
	click(Vector2(g.sim.workers[id].pos))
	assert(r._worker_selected==id and r._selected_vehicle_kind=="rapid_rider")
	r._track_button.pressed.emit()
	var pan:Vector3=g.world.pan
	g.world.ground_command.emit(FAR)
	assert(until(func():return g.sim.workers[id].cell==FAR and g.sim.workers[id].state=="idle",260))
	g._process(0.)
	assert(r._tracking and r._map_point(Vector2(FAR)).is_equal_approx(r.MAP_AREA.get_center()) and pan.is_equal_approx(g.world.pan))
	await capture("rider",Vector3(FAR.x,.50,FAR.y))
	g.world.ground_command.emit(BANK)
	assert(g.sim.rapid_rider_berth(id)==FAR and g.sim.workers[id].vehicle.is_empty())
	r.render(g.sim,.1)
	assert(not r._tracking and r._track_button.disabled and r._worker_selected<0)
	print("RADAR_OBJECTS_OK actual dock power tooltip, real moving Rapid Rider tracked without main-camera pan, invalid target cleared")
	quit()
func act(mode:String,c:Vector2i):g.hud.select_mode(mode);g.world.tile_pressed.emit(c)
func click(world_pos:Vector2):
	var r=g.radar
	var e:=InputEventMouseButton.new()
	e.position=r.panel.get_global_transform_with_canvas()*r._map_point(world_pos)
	e.pressed=true
	e.button_index=MOUSE_BUTTON_LEFT
	r._pick(r.panel.make_input_local(e))
func until(check:Callable,frames:int)->bool:
	for _i in frames:
		if check.call():return true
		if g.sim.failed:return false
		g.sim.advance(.05);g._update_fog()
	return check.call()
func capture(label:String,at:Vector3):
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or args.is_empty() or not args[-1].ends_with(".png"):return
	g._process(0.)
	g.world.cam.position=at+Vector3(2.6,5.1,-3.0)
	g.world.cam.look_at(at);g.world.refresh_cutaway()
	g.light_rig.render(g.sim,g.world.terrain_revision());g.hud.render(g.sim)
	g.radar.render(g.sim,.12)
	await process_frame;await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(args[-1].replace(".png","-"+label+".png"))==OK)
