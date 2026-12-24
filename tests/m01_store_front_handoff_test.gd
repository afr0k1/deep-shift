extends SceneTree
const Game:=preload("res://game/main.tscn")
func _initialize()->void:call_deferred("_test")
func _test()->void:
	var g=Game.instantiate();root.add_child(g);await process_frame
	root.size=Vector2i(1280,720);g.set_process(false);g.menu.mission_selected.emit("m01")
	var base:Vector2i=g.sim.base
	g.world.focus_cell(base,4.7,.76)
	g.hud.select_mode("dig");g.world.tile_pressed.emit(Vector2i(4,4))
	var ordered:=false
	var actor:=-1
	var before:=false
	var deposited:=false
	var last:=Vector3.ZERO
	for i in 5500:
		g.sim.advance(1./30.);g._update_fog()
		if not ordered and g.sim.cells.get(Vector2i(4,4)) in ["floor","rubble"]:
			g.hud.select_mode("dig");g.world.tile_pressed.emit(Vector2i(4,7));ordered=true
		if actor<0:
			actor=g.sim.workers.find_custom(func(w):return w.state=="hauling" and w.cargo=="crystal" and w.pos.distance_to(Vector2(base))<.78)
		if actor<0:continue
		g.world.render(g.sim,1./30.)
		var w:Dictionary=g.sim.workers[actor]
		var miner:Node3D=g.world.miners[actor]
		var p:Vector3=miner.position
		var distance:float=w.pos.distance_to(Vector2(base))
		if last!=Vector3.ZERO:assert(last.distance_to(p)<.12,"no snap on transfer or first steps out")
		last=p
		if not before and w.cargo=="crystal" and distance<.11:
			assert(p.y>.245 and p.z>base.y+.35)
			before=true;await shot(g,"01")
		if not deposited and g.sim.delivered_crystals>0:
			assert(before and p.y>.245 and p.z>base.y+.35)
			var hand:Node3D=miner.get_node("HandCargo")
			assert(not hand.visible)
			deposited=true
			# Use a normal player command to walk out onto an open tile.
			g.hud.select_mode("dig");g.world.miner_pressed.emit(actor);g.world.ground_command.emit(base+Vector2i.DOWN*2)
		if deposited and distance>.70:
			assert(p.y<.03);await shot(g,"02")
			print("M01_STORE_FRONT_OK real delivery, visible landing and continuous walk back to floor")
			g.queue_free();await process_frame;await process_frame;quit();return
	assert(false,"real handoff or exit absent")
func shot(g,id:String)->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():return
	g.light_rig.render(g.sim,g.world.terrain_revision());g.loose_resources.render(g.sim);g.hud.render(g.sim)
	await process_frame;await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(args[-1]+"/"+id+".png")==OK)
