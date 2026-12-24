extends SceneTree
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
const DECK:=Vector2i(11,12)
const RAW_BANK:=Vector2i(22,13)
var g

func _initialize():call_deferred("go")
func go():
	if DisplayServer.get_name()!="headless": root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("m22");g.set_process(false)
	var lead: Array=g.sim._route(g.sim.base,DECK,false)
	assert(lead.size()<=g.sim.ore and lead.back()==DECK)
	for cell in lead:
		for i in g.sim.workers.size():
			if g.sim.workers[i].cell!=cell:continue
			for adj in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
				var park:Vector2i=cell+adj
				if park in lead or g.sim.cells.get(park) not in ["floor","base"] or g.sim.workers.any(func(w):return w.cell==park):continue
				g.hud.select_mode("dig");g.world.miner_pressed.emit(i);g.world.ground_command.emit(park)
				assert(until(func():return g.sim.workers[i].cell==park,5.))
				break
		g.hud.select_mode("road");g.world.tile_pressed.emit(cell)
		assert(g.sim.roads.has(cell),str(cell)+" "+g.sim.message)
	refresh()
	assert(g.sim.roads.get(DECK,false))
	assert(until(func():return g.sim.cells[RAW_BANK]=="lava",12.))
	assert(g.sim.roads.get(DECK,false) and g.sim._erosion_bonus_cells.has(DECK))
	refresh()
	var hot:=heat_material(DECK)
	var ratio:float=g.sim.erosion_cracks[DECK]
	assert(is_equal_approx(hot.get_shader_parameter("thermal_stress"),ratio))
	assert(hot.get_shader_parameter("thermal_edges")!=Vector4.ZERO)
	var cool:MeshInstance3D=g.world._erosion_road_mesh(lead[0])
	assert(cool.get_surface_override_material(0)==null)
	assert(cool.mesh.surface_get_material(0)!=hot)
	var rock:ShaderMaterial=g.world._erosion_marks[DECK].material_override
	var clock:float=rock.get_shader_parameter("erosion_clock")
	g._open_pause_menu()
	for step in 4:refresh()
	assert(rock.get_shader_parameter("erosion_clock")==clock and is_equal_approx(hot.get_shader_parameter("thermal_stress"),ratio))
	g._close_pause_menu()
	assert(g._save_current_mission())
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	refresh()
	assert(g.world.visible and is_equal_approx(g.sim.erosion_cracks[DECK],ratio))
	assert(is_equal_approx(heat_material(DECK).get_shader_parameter("thermal_stress"),ratio))
	assert(until(func():return g.sim.erosion_cracks.get(DECK,0.)>=.88,5.))
	refresh()
	await capture("heat")
	assert(until(func():return g.sim.cells[DECK]=="lava",4.))
	refresh()
	assert(not g.sim.roads.has(DECK) and not g.world.roads.has(DECK) and not g.world._erosion_marks.has(DECK))
	await capture("lava")
	print("LAVA_ROAD_HEAT_OK actual M22 paid power path, other road unchanged, pause, Save/Continue, exposed bank earlier, real destruction")
	quit()
func heat_material(cell:Vector2i)->ShaderMaterial:
	return g.world._erosion_road_mesh(cell).get_surface_override_material(0) as ShaderMaterial
func refresh():
	g.world.render(g.sim,.05);g._sync_structure_inspection();g.hud.render(g.sim)
func until(check:Callable,seconds:float)->bool:
	for _i in ceili(seconds/.05):
		if check.call():return true
		if g.sim.failed:return false
		g.sim.advance(.05);g._update_fog()
	return check.call()
func capture(suffix:String):
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or args.is_empty() or not args[-1].ends_with(".png"):return
	var target:=Vector3(DECK.x-.3,.35,DECK.y)
	g.world.cam.position=target+Vector3(-3.2,4.35,-1.7)
	g.world.cam.look_at(target);g.world.refresh_cutaway()
	g.light_rig.render(g.sim,g.world.terrain_revision());g.loose_resources.render(g.sim)
	await process_frame;await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(args[-1].get_basename()+"-"+suffix+".png")==OK)
