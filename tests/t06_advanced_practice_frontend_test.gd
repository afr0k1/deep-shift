extends SceneTree
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
const Plant := Vector2i(4,3)
const Support := Vector2i(4,4)
const Road := Vector2i(5,4)
const Super := Vector2i(6,5)
const OtherRoad := Vector2i(5,5)
const Recharge := Vector2i(6,2)
var game
func _initialize() -> void: call_deferred("_test")
func _test() -> void:
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	assert(Campaign.catalog([]).size()==33 and Campaign.TRAINING.size()==8)
	assert(not Campaign.PLAYABLE.has(Campaign.ADVANCED_PRACTICE_ID))
	# User's normal t06 resume stays top-level, while two independent slots coexist.
	game.menu.mission_selected.emit("t06")
	assert(game.current_id=="t06" and game.sim.oxygen_remaining==60 and game.sim.ore==5 and game.sim.crystals==2)
	game.hud.save_requested.emit()
	var primary_slot := Save.read_slot()
	assert(primary_slot.mission_id=="t06" and Save.read_checkpoint("t06")==primary_slot)
	game.hud.menu_requested.emit()
	_show_practice("Практика: супертелепорт")
	assert(game.current_id==Campaign.ADVANCED_PRACTICE_ID and game.sim.oxygen_remaining<0)
	assert(game.sim.structures.size()==3 and not game.sim.structures[Plant].powered and game.sim.require_building=="super_teleport")
	assert(wait_until(func(): return game.sim.ore >= 35 and game.sim.crystals >= 7,150))
	act("super_teleport",Vector2i(4,4))
	assert(game.sim.construction_sites.is_empty(), "cannot bypass the power and advanced-building prerequisite")
	charge(Plant)
	assert(wait_until(func(): return game.sim.structures[Plant].powered,60))
	act("support_station",Support)
	game.world.render(game.sim,.05);game.construction.render(game.sim)
	assert(game.world._prior_assembly_sites.get(Support)=="support_station")
	assert(wait_until(func(): return game.sim.structures.get(Support,{}).get("powered",false),60))
	game.world.render(game.sim,.05);game.construction.render(game.sim)
	var job:Dictionary=game.world._assembly_jobs[Support]
	assert(job.kind=="support_station" and not job.model.visible and not game.sim.finished)
	var kit:Node3D=job.node
	var roof:Node3D=kit.find_child("VentRoof",true,false)
	var intake:Node3D=kit.find_child("IntakeLeft",true,false)
	assert(not roof.visible and not intake.visible)
	var expected:AABB=game.world._local_mesh_bounds(job.model,job.model.transform)
	game.world.BUILDING_ASSEMBLY.pose(kit,1.15)
	var exact:AABB=game.world._local_mesh_bounds(kit,kit.transform)
	assert(exact.position.distance_to(expected.position)<.001 and exact.size.distance_to(expected.size)<.001)
	game.world.BUILDING_ASSEMBLY.pose(kit,0.)
	for frame in 29:
		game.sim.advance(1./30.);game.world.render(game.sim,1./30.);game.construction.render(game.sim)
	assert(roof.visible and roof.position.y>.22 and intake.visible and is_zero_approx(intake.position.y))
	var hold:=roof.position
	game.world.animation_paused=true
	game.world.render(game.sim,.05)
	assert(roof.position.is_equal_approx(hold))
	game.world.animation_paused=false
	var shot:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and shot.size()>0 and shot[-1].ends_with(".png"):
		root.size=Vector2i(1280,720)
		game.hud.render(game.sim);game.light_rig.render(game.sim,game.world.terrain_revision());game.loose_resources.render(game.sim)
		var center:=Vector3(Support.x,.86,Support.y)
		game.world.cam.position=center+Vector3(1.7,2.4,2.1);game.world.cam.look_at(center);game.world.refresh_cutaway()
		await process_frame;await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(shot[-1].get_basename()+"-Intake.png")==OK)
	game.sim.advance(.35);game.world.render(game.sim,.05)
	assert(job.model.visible and not game.world._assembly_jobs.has(Support) and game.sim.structures[Support].powered)
	var rotor:Node3D=job.model.find_child("VentRotorLeft",true,false)
	assert(rotor!=null and rotor.is_visible_in_tree())
	var rotor_pose:=rotor.basis
	# Industrial mechanisms use active simulation time, not wall time.
	# This test disables the main process; drive and render genuine ticks.
	var rotor_ticks:int=game.sim.elapsed_ticks
	await create_timer(.15).timeout
	assert(game.sim.elapsed_ticks==rotor_ticks and rotor.basis.is_equal_approx(rotor_pose))
	for frame in 5:
		game.sim.advance(1./30.)
		game.world.render(game.sim,1./30.)
	assert(game.sim.elapsed_ticks==rotor_ticks+5 and not rotor.basis.is_equal_approx(rotor_pose))
	print("SUPPORT_STATION_ASSEMBLY_OK actual charged site, exact modules, visible operational intake, pause")
	assert(not game.sim.finished)
	act("road",Road)
	assert(wait_until(func(): return game.sim.roads.get(Road,false),35))
	act("road",OtherRoad)
	assert(wait_until(func():return game.sim.roads.get(OtherRoad,false),35))
	var live_deck := _road_mesh(true)
	game.hud.select_mode("super_teleport")
	while game._dock_facing!=Vector2i.LEFT:
		game.hud.dock_orientation_requested.emit()
	act("super_teleport",Super)
	assert(not game.sim.construction_sites.has(Super), "powered Support I is not enough")
	act("upgrade",Support)
	assert(game.sim.structures[Support].level==2 and not game.sim.finished)
	var power_reset := "--no-reset" not in OS.get_cmdline_user_args()
	if power_reset:
		# Exercise genuine power loss, discharged crystal delivery, and recharge before advancing.
		assert(wait_until(func(): return not game.sim.structures[Plant].powered and game.sim.discharged_crystals==1,260))
		assert(not game.sim.finished and not game.sim.failed and not game.sim.structures[Support].powered)
		var dark_deck := _road_mesh(false)
		assert(live_deck.get_aabb() == dark_deck.get_aabb() and live_deck != dark_deck,
			"without power only the conductor changes, not the physical path")
		charge(Recharge)
		assert(wait_until(func(): return game.sim.discharged_crystals==0 and game.sim.workers.all(func(w): return w.state=="idle"),75))
		charge(Plant)
		assert(wait_until(func(): return game.sim.structures[Support].powered,60))
		assert(_road_mesh(true) == live_deck)
	act("super_teleport",Super)
	assert(game.sim.construction_sites.has(Super) and not game.sim.finished and not game.sim.structures.has(Super))
	assert(wait_until(func(): return game.sim.construction_sites[Super].delivered>=3,60))
	game.hud.save_requested.emit()
	var practice := Save.read_slot(game.ADVANCED_PRACTICE_SLOT)
	assert(practice.mission_id==Campaign.ADVANCED_PRACTICE_ID and Save.read_slot()==primary_slot and Save.read_checkpoint("t06")==primary_slot)
	game.hud.menu_requested.emit()
	_show_practice("Продолжить практику")
	assert(game.current_id==Campaign.ADVANCED_PRACTICE_ID and game.sim.construction_sites[Super].delivered>=3)
	assert(wait_until(func(): return game.sim.finished,135))
	game._process(0.0)
	assert(game.sim.structures[Super].kind=="super_teleport" and game.sim.structures[Super].powered and game.completed.is_empty())
	assert(Save.read_slot()==primary_slot and Save.read_checkpoint("t06")==primary_slot and game.completed_practices==[Campaign.ADVANCED_PRACTICE_ID] and preload("res://game/campaign_slots.gd").profile(1).practices==[Campaign.ADVANCED_PRACTICE_ID])
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and args[-1].ends_with(".png") and DisplayServer.get_name()!="headless":
		var center := Vector3(3.9,0.0,3.8)
		game.world.cam.position = center + Vector3(-2.8,8.0,-5.7)
		game.world.cam.look_at(center)
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id=="t06" and game.sim.oxygen_remaining==60 and game.sim.goal==0 and game.sim.require_building=="support_station")
	var start: float = game.sim.elapsed_active_seconds()
	for order in [["road",Vector2i(3,7)],["power_station",Vector2i(3,6)],["support_station",Vector2i(3,5)]]:
		var cell: Vector2i = order[1]
		act(order[0],cell)
		assert(wait_until(func(): return game.sim.roads.get(cell,false) or game.sim.structures.get(cell,{}).get("powered",false),40))
	game._process(0.0)
	assert(game.sim.finished and game.completed==["t06"] and game.sim.oxygen_remaining>15)
	print("T06_ADVANCED_PRACTICE_OK: reset=",power_reset,", staged Super, independent slots, stock t06 wins after ",game.sim.elapsed_active_seconds()-start)
	quit()

func _road_mesh(powered: bool) -> Mesh:
	game._process(0.0)
	assert(game.sim.roads.has(Road) and game.sim.roads[Road] == powered)
	var path: Dictionary = game.world.roads[Road]
	assert(path.powered == powered)
	var deck := path.node.get_child(0) as MeshInstance3D
	var colors: PackedColorArray = deck.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var charge_visible := false
	for color in colors:
		charge_visible = charge_visible or color.a > .1
	assert(charge_visible == powered)
	return deck.mesh

func _show_practice(caption:String) -> void:
	game.menu._list("training")
	assert(game.menu._rows.size()==8)
	game.menu._rows[5].pressed.emit()
	var launch := find_button(game.menu._brief,caption)
	assert(is_instance_valid(launch) and launch.visible)
	launch.pressed.emit()

func find_button(node:Node,caption:String) -> Button:
	if node is Button and node.text==caption: return node
	for child in node.get_children():
		var found := find_button(child,caption)
		if found!=null: return found
	return null

func charge(cell:Vector2i) -> void:
	act("dig",cell)
	assert(game.hud._energy_action.visible and not game.hud._energy_action.disabled)
	game.hud._energy_action.pressed.emit()
func act(mode:String,cell:Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)
func wait_until(done:Callable,seconds:float) -> bool:
	for i in ceili(seconds/.05):
		if done.call(): return true
		if game.sim.failed: return false
		game.sim.advance(.05)
	return done.call()
