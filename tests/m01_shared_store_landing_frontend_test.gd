extends SceneTree
# Identical player actions on both frozen source versions. A headless game emits measurable
# world-space positions; a native renderer writes the exact same instants to PNG.
const Game=preload("res://game/main.tscn")
var g
func _initialize():call_deferred("go")
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false);g.menu.mission_selected.emit("m01")
	g.hud.select_mode("dig");g.world.tile_pressed.emit(Vector2i(4,4))
	for c in g.sim.cells:
		if g.sim.cells[c] not in ["dirt","loose","soil","crystal","ore","soft","earth","loose_rock"] or c==Vector2i(4,4) or not g.sim.revealed.has(c):continue
		g.hud.select_mode("dig");g.world.tile_pressed.emit(c)
	var base:Vector2i=g.sim.base
	g.world.focus_cell(base,3.8,0.2)
	var ordered:=false
	var mind:=20.;var overlapping:=0
	var stats:Array=[]
	var reload_pose:Array=[]
	var held_was_visible:=false
	for i in 1501:
		g.sim.advance(1./30.);g._update_fog()
		if not ordered and g.sim.cells.get(Vector2i(4,4)) in ["floor","rubble"]:
			g.hud.select_mode("dig");g.world.tile_pressed.emit(Vector2i(4,7));ordered=true
		g.world.render(g.sim,1./30.)
		for a in g.world.miners.size():
			for b in range(a+1,g.world.miners.size()):
				var ma:Node3D=g.world.miners[a];var mb:Node3D=g.world.miners[b]
				if not ma.visible or not mb.visible or minf(ma.position.y,mb.position.y)<.24:continue
				var distance:=ma.position.distance_to(mb.position)
				mind=minf(mind,distance)
				if distance<.12:overlapping+=1
		if i in [858,880,895,960,1100]:
			var ps:Array=[]
			for j in g.world.miners.size():ps.append([j,g.sim.workers[j].state,g.sim.workers[j].cargo,g.world.miners[j].position])
			print("FRAME ",i," ECON ",g.sim.delivered_crystals," ",g.sim.ore," POS ",ps)
			if not OS.get_cmdline_user_args().is_empty() and DisplayServer.get_name()!="headless":
				var pivot:=Vector3(base.x,.24,base.y+.35)
				g.world.cam.position=pivot+Vector3(.8,1.15,1.95)
				g.world.cam.look_at(pivot);g.world.refresh_cutaway()
				g.light_rig.render(g.sim,g.world.terrain_revision());g.hud.render(g.sim);g.loose_resources.render(g.sim)
				await process_frame;await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1]+"/f"+str(i)+".png")

		if i==858:
			var actor:Node3D=g.world.miners[2]
			var held:=actor.get_node("HandCargo") as Node3D
			assert(g.sim.workers[2].cargo=="ore" and held.is_visible_in_tree() and g.sim.workers[1].cargo=="")
			assert(held.global_position.distance_to(actor.global_position)<.8)
			held_was_visible=true
		if i==1100:
			for mi in [1,2]:reload_pose.append(g.world.miners[mi].global_position)
		if i%150==0:stats.append([i,g.sim.ore,g.sim.crystals,g.sim.delivered_crystals])
	print("DECK_GEOMETRY min=",mind," overlaps=",overlapping," progression=",stats)

	assert(overlapping==0 and mind>=.17,"mine delivered by two real workers: visible models must not fuse at the store")
	assert(held_was_visible and g.sim.delivered_crystals==1 and g.sim.crystals==1 and g.sim.ore==1)
	assert(g.sim.workers[1].cell==base and g.sim.workers[2].cell==base)
	assert(not g.world.miners[1].get_node("HandCargo").visible and not g.world.miners[2].get_node("HandCargo").visible)
	g.hud.save_requested.emit();g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	g.world.render(g.sim,1./30.)
	var ma:Node3D=g.world.miners[1];var mb:Node3D=g.world.miners[2]
	print("RESTORE_DECK ",ma.global_position," ",mb.global_position)
	assert(ma.global_position.distance_to(mb.global_position)>=.17 and minf(ma.position.y,mb.position.y)>=.24)
	assert(g.sim.delivered_crystals==1 and g.sim.crystals==1 and g.sim.ore==1)
	g.hud.time_requested.emit("pause")
	var pos:=ma.position;g._process(.05);g._process(.05);assert(pos.is_equal_approx(ma.position))
	print("M01_CREW_LANDING_OK parallel ore/crystal approach, separated workers and held cargo, full stock, pause/Continue")
	quit()

