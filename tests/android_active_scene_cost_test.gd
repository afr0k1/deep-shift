extends SceneTree
# Cold-start actual checkpoint; drive the identical frame count and compare
# simulation digest. All costs are headless Linux script proxies, not GPU.
const Game:=preload("res://game/main.tscn")
const Save:=preload("res://game/mission_save.gd")
func _initialize()->void:call_deferred("_test")
func bench(name:String,fn:Callable,iterations:int=100)->void:
	var samples:Array[float]=[]
	for repeat in 5:
		var started:=Time.get_ticks_usec()
		for n in iterations:fn.call()
		samples.append(float(Time.get_ticks_usec()-started)/iterations)
	samples.sort()
	print("ACTIVE_COMPONENT_US ",name," median=",samples[2]," all=",samples)
func texture_add(tex:Variant, textures:Dictionary)->void:
	if tex is Texture2D:textures[tex.get_instance_id()]=Vector2i(tex.get_width(),tex.get_height())
func materials_add(mat:Material,materials:Dictionary,textures:Dictionary)->void:
	if mat==null or materials.has(mat.get_instance_id()):return
	materials[mat.get_instance_id()]=true
	if mat is BaseMaterial3D:
		for key in ["albedo_texture","normal_texture","metallic_texture","roughness_texture","emission_texture","occlusion_texture","heightmap_texture"]:
			texture_add(mat.get(key),textures)
	elif mat is ShaderMaterial and mat.shader!=null:
		for uniform in mat.shader.get_shader_uniform_list():texture_add(mat.get_shader_parameter(uniform.name),textures)
	if mat.next_pass!=null:materials_add(mat.next_pass,materials,textures)
func scene_stats(game)->void:
	var count:=0
	var center_in_frustum:=0
	var surfaces:=0
	var materials:Dictionary={}
	var textures:Dictionary={}
	for node in game.world.find_children("*","MeshInstance3D",true,false):
		if not node.is_visible_in_tree() or node.mesh==null:continue
		count+=1
		if game.world.cam.is_position_in_frustum(node.global_position):center_in_frustum+=1
		surfaces+=node.mesh.get_surface_count()
		for i in node.mesh.get_surface_count():materials_add(node.get_active_material(i),materials,textures)
	var rgba_proxy:=0
	for dims:Vector2i in textures.values():rgba_proxy+=dims.x*dims.y*4
	print("ACTIVE_SCENE visible_mesh_nodes=",count," center_frustum_proxy=",center_in_frustum," surfaces=",surfaces," unique_materials=",materials.size()," referenced_2d_textures=",textures.size()," rgba8_base_proxy_bytes=",rgba_proxy," static_memory_monitor=",Performance.get_monitor(Performance.MEMORY_STATIC)," gpu_draw_calls_unavailable=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
func _test()->void:
	root.size=Vector2i(1280,720)
	var game:=Game.instantiate();root.add_child(game);await process_frame
	game.set_process(false)
	var slot:=Save.read_slot()
	assert(slot.mission_id=="m25" and slot.state.elapsed_ticks==4443)
	game.menu._continue_button.pressed.emit()
	await process_frame
	assert(game.current_id=="m25" and game.sim.elapsed_ticks==4443 and not game.paused)
	game.world._frame_board(game.sim)
	game._process(0.0)
	scene_stats(game)
	var times:Array[float]=[]
	for i in 300:
		var started:=Time.get_ticks_usec()
		game._process(1./30.)
		times.append(float(Time.get_ticks_usec()-started))
	times.sort()
	var data:=Save.capture(game.current_id,game.sim)
	var bytes:=var_to_bytes(data)
	var hashing:=HashingContext.new();hashing.start(HashingContext.HASH_SHA256);hashing.update(bytes);var digest:=hashing.finish().hex_encode()
	print("ACTIVE_LOOP_US median=",times[times.size()/2]," p95=",times[floori(times.size()*.95)]," t=",game.sim.elapsed_ticks," stock=",game.sim.crystals," delivered=",game.sim.delivered_crystals," digest=",digest," roads=",game.sim.roads.size()," structures=",game.sim.structures.size()," geometry_passes=",game.world.touch_road_geometry_passes)
	scene_stats(game)
	# Isolate likely hot functions at the final valid live state; no render
	# commands change the simulation's actual stock/work queue.
	var sim=game.sim
	bench("static_terrain",func():game.world._sync_static_terrain(sim,false))
	bench("infrastructure",func():game.world._sync_infrastructure(sim))
	bench("hud_render",func():game.hud.render(sim))
	bench("inspection",func():game._sync_structure_inspection())
	bench("world_render",func():game.world.render(sim,1./30.),30)
	bench("light_rig",func():game.light_rig.render(sim,game.world.terrain_revision()))
	bench("construction",func():game.construction.render(sim))
	bench("loose_resources",func():game.loose_resources.render(sim))
	quit()
