extends SceneTree
## Enter the optional range from the existing card and compare two genuinely identical walls.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
const Support := Vector2i(3,4)
const Pad := Vector2i(4,3)
const DrillFace := Vector2i(7,3)
const BeamFace := Vector2i(10,3)
const BeamPosition := Vector2i(8,3)
const Crystal := Vector2i(11,3)
var game
var capture_dir: String
var before := false

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if FileAccess.file_exists(Save.SLOT) or FileAccess.file_exists("user://crusher_practice.rrs") or not Save.read_checkpoint("t07").is_empty():
		push_error("Run the Chrome route test in a fresh test profile.")
		quit(1)
		return
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty(): capture_dir=args[-1]
	before=OS.get_environment("RR_CRUSHER_BASELINE")=="1"
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	assert(Campaign.catalog([]).size() == 33 and Campaign.TRAINING.size() == 8)
	assert(not Campaign.PLAYABLE.has(Campaign.CRUSHER_PRACTICE_ID))
	preload("res://tests/t07_legacy_fixture.gd").start(game)
	assert(game.sim.required_vehicle_kind == "granite_grinder" and game.sim.goal == 1)
	game.hud.save_requested.emit()
	var primary := Save.read_slot()
	assert(primary.mission_id == "t07" and Save.read_checkpoint("t07") == primary)
	game.hud.menu_requested.emit()
	_show_practice("Практика: Chrome Crusher")
	assert(game.current_id == Campaign.CRUSHER_PRACTICE_ID and game.sim.oxygen_remaining < 0)
	assert(game.sim.cells[DrillFace] == "hard_rock" and game.sim.cells[BeamFace] == "hard_rock")
	assert(game.sim.structures[Pad].powered and game.sim.structures[Pad].level == 1)
	_hint("Улучшите запитанный супертелепорт")
	assert(game.sim.crystals == 6 and game.sim.delivered_crystals == 0 and not game.sim.finished)
	_act("vehicle_chrome_crusher",Pad)
	assert(game.sim.crystals == 6 and not game.sim.workers.any(func(w): return w.boarding_vehicle == "chrome_crusher"))
	_act("upgrade",Pad)
	assert(game.sim.structures[Pad].level == 2 and game.sim.ore == 0)
	_hint("Обучите водителя")
	_act("vehicle_chrome_crusher",Pad)
	assert(game.sim.crystals == 6 and not game.sim.workers.any(func(w): return w.boarding_vehicle == "chrome_crusher"))
	_act("dig",Support)
	assert(game.hud._transport_action.visible and not game.hud._transport_action.disabled)
	game.hud._transport_action.pressed.emit()
	assert(_wait(func(): return game.sim.workers.any(func(w): return w.get("driver",false))))
	_hint("Выберите Chrome Crusher")
	_act("vehicle_chrome_crusher",Pad)
	assert(game.sim.crystals == 1)
	assert(_wait(func(): return game.sim.workers.any(func(w): return w.vehicle == "chrome_crusher")))
	var rig: int = game.sim.workers.find_custom(func(w): return w.vehicle == "chrome_crusher")
	_act("dig",DrillFace)
	assert(_wait(func(): return game.sim.workers[rig].state == "digging"),"the real rig must use its mechanical drill")
	assert(game.sim.workers[rig].target == DrillFace and game.sim._dig_duration(game.sim.workers[rig]) > 0.0)
	game.world.render(game.sim)
	await _at_work(rig,DrillFace,"straight-work")
	assert(_wait(func(): return game.sim.cells[DrillFace] == "floor"))
	assert(game.sim.crystals == 1 and game.sim.workers[rig].get("crusher_pulses",0) == 0)
	assert(game.sim.revealed.has(BeamFace) and not game.sim.revealed.has(Crystal) and not game.sim.finished)
	_hint("Подведите Chrome Crusher")
	_select_rig(rig)
	_act("crusher_beam",BeamFace)
	assert(game.sim.cells[BeamFace] == "hard_rock" and game.sim.crystals == 1 and game.sim.workers[rig].get("crusher_pulses",0) == 0)
	_select_rig(rig)
	game.world.ground_command.emit(Vector2i(6,4))
	assert(_wait(func(): return game.sim.workers[rig].cell == Vector2i(6,4) and game.sim.workers[rig].state == "idle"))
	_select_rig(rig)
	game.world.ground_command.emit(BeamPosition)
	var prior := game.world.miners[rig].rotation.y as float
	print("START CORNER ",game.sim.workers[rig].cell," route=",game.sim.workers[rig].path," yaw=",prior)
	var snapped := false
	var incoming_north:=false
	for k in 100:
		game.sim.advance(.05)
		game._update_fog()
		game.world.render(game.sim)
		var moment := game.world.miners[rig] as Node3D
		# A slow real route may cross two simulation steps in one render:
		# the heading may rotate through an intermediate angle, rather
		# than exactly one 90-degree jump. Check the actual two legs.
		if moment.position.z>3.1 and absf(angle_difference(moment.rotation.y,PI))<.2:
			incoming_north=true
		prior=moment.rotation.y
		if not snapped and incoming_north and absf(angle_difference(moment.rotation.y,PI*.5))<.2 and moment.position.x>=6.0 and moment.position.z<=3.1:
			snapped = true
			print("CRUSHER NARROW TURN center=",moment.position," yaw=",moment.rotation.y)
			await _sample(rig,"tight-turn")
	assert(snapped,"route must genuinely turn into neck")

	assert(_wait(func(): return game.sim.workers[rig].cell == BeamPosition and game.sim.workers[rig].state == "idle"))
	_select_rig(rig)
	assert(game.hud._mode_selectable("crusher_beam"))
	var native := game.world.fleets[rig] as Node3D
	game.world.render(game.sim)
	var beam := native.find_child("BeamOrigin",true,false) as Marker3D
	var beam_local:Vector3=game.world.miners[rig].to_local(beam.global_position)
	assert(beam_local.distance_to(Vector3(-.145455,.7923,.116912))<.00002)
	for side in [-1,1]:
		for i in 3:
			var axle:Node3D=native.find_child("Wheel%s%d" % ["Left" if side<0 else "Right",i],true,false)
			assert(axle.position.is_equal_approx(Vector3(side*.467,.229,.474-i*.454)))
	assert(native.scale.distance_to(Vector3(.956938,.922352,1.016627))<.00002)
	if not before:
		assert(absf((native.find_child("DrillCarriage",true,false) as Node3D).position.z-.027)<.0005)
	print("CRUSHER BEAM LOCAL MARKER ",beam_local," scale=",native.scale)
	await _sample(rig,"narrow-travel")
	# Save while branch is identical. A separate actual work session on east
	# hard rock is used for matched native photographs before reloading beam.
	game.hud.save_requested.emit()
	_act("dig",BeamFace)
	assert(_wait(func(): return game.sim.workers[rig].state=="digging"))
	await _at_work(rig,BeamFace,"narrow-work")
	game.hud.menu_requested.emit()
	_show_practice("Продолжить практику")
	assert(game.sim.cells[BeamFace]=="hard_rock")
	_select_rig(rig)
	var step: int = game.sim.elapsed_ticks
	_act("crusher_beam",BeamFace)
	assert(game.sim.cells[BeamFace] == "floor" and game.sim.elapsed_ticks == step, "the paid beam cuts immediately")
	assert(game.sim.crystals == 0 and game.sim.workers[rig].crusher_pulses == 3 and game.sim.blast_count == 0)
	assert(not game.sim.finished and game.sim.delivered_crystals == 0)
	game.hud.save_requested.emit()
	var practice := Save.read_slot(game.CRUSHER_PRACTICE_SLOT)
	assert(practice.mission_id == Campaign.CRUSHER_PRACTICE_ID and practice.state.workers[rig].crusher_pulses == 3)
	assert(Save.read_slot() == primary and Save.read_checkpoint("t07") == primary)
	game.hud.menu_requested.emit()
	_show_practice("Продолжить практику")
	assert(game.current_id == Campaign.CRUSHER_PRACTICE_ID and game.sim.workers[rig].crusher_pulses == 3 and game.sim.crystals == 0)
	assert(game.sim.revealed.has(Crystal) and game.sim.cells[Crystal] == "crystal")
	_act("dig",Crystal)
	assert(_wait(func(): return game.sim.finished))
	game._process(0.0)
	assert(game.sim.delivered_crystals == 1 and game.hud._victory.visible and game.completed.is_empty())
	assert(game.completed_practices==[Campaign.CRUSHER_PRACTICE_ID] and preload("res://game/campaign_slots.gd").profile(1).practices==[Campaign.CRUSHER_PRACTICE_ID] and Save.read_slot() == primary and Save.read_checkpoint("t07") == primary)
	game.hud.menu_requested.emit()
	_show_practice("Сначала")
	assert(game.sim.crystals == 6 and not game.sim.finished and game.sim.cells[DrillFace] == "hard_rock")
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "t07" and game.sim.required_vehicle_kind == "granite_grinder" and game.sim.goal == 1)
	print("T07_CHROME_CRUSHER_CONTACT_FRONTEND_OK real straight/narrow faces, true turn, unchanged optics and paid beam")
	quit(0)

func _hint(fragment: String) -> void:
	game._process(0.0)
	assert(game.hud._objective.text.contains(fragment),game.hud._objective.text)

func _select_rig(index: int) -> void:
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(index)
	assert(game._selected_vehicle == index)

func _act(mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _show_practice(caption: String) -> void:
	game.menu._list("training")
	assert(game.menu._rows.size() == 8)
	game.menu._rows[6].pressed.emit()
	var launch := _button(game.menu._brief,caption)
	var primary := _button(game.menu._brief,"Начать заново")
	assert(is_instance_valid(launch) and launch.visible and not launch.disabled and is_instance_valid(primary))
	assert(launch.position.y + launch.size.y < primary.position.y)
	launch.pressed.emit()

func _button(node: Node,caption: String) -> Button:
	if node is Button and node.text == caption:
		return node
	for child in node.get_children():
		var found := _button(child,caption)
		if found != null:
			return found
	return null

func _wait(condition: Callable) -> bool:
	for i in 1000:
		if condition.call(): return true
		game.sim.advance(.05)
		game._update_fog()
		game.world.render(game.sim)
	return condition.call()

func _at_work(index:int, target:Vector2i, label:String) -> void:
	while float(game.sim.workers[index].progress) < .48:
		game.sim.advance(.05)
		game._update_fog()
		game.world.render(game.sim)
	var rig: Node3D = game.world.fleets[index]
	var drill := rig.find_child("DrillHead",true,false) as Node3D
	var tile := game.world.terrain[target] as Node3D
	var heading:=Vector3.BACK.rotated(Vector3.UP,rig.global_rotation.y)
	var origin:=drill.global_position-heading*(drill.global_position-rig.global_position).dot(heading)
	var contact:=ray(tile,origin,heading)
	var span:=bounds_axis(drill,origin,heading)
	var left:=heading.rotated(Vector3.UP,-PI*.5)
	var stage:Node3D=rig.find_child("Chassis",true,false)
	var chassis_span:=bounds_axis(stage,origin,heading)
	print("CONTACT ",label," actual=",contact," tip span=",span," gap=",contact-span.y," left/right chassis=",bounds_axis(stage,origin,left)," front/rear chassis=",chassis_span," pos=",rig.global_position," yaw=",rig.global_rotation.y)
	assert(rig.global_position.is_equal_approx(Vector3(game.sim.workers[index].pos.x,0.0,game.sim.workers[index].pos.y)))
	if not before:
		assert(absf(contact-span.y)<.020 and span.x < contact-.12)
		assert((drill.get_parent() as Node3D).position.z > .05)
	else:
		assert(span.x>contact+.20)
	await _sample(index,label)

func ray(node:Node3D,origin:Vector3,heading:Vector3) -> float:
	var nearest:=INF
	if node is MeshInstance3D and node.mesh != null:
		var faces:PackedVector3Array=node.mesh.get_faces()
		for i in range(0,faces.size(),3):
			var hit:Variant=Geometry3D.ray_intersects_triangle(origin,heading,node.to_global(faces[i]),node.to_global(faces[i+1]),node.to_global(faces[i+2]))
			if hit != null:
				var distance:float=(hit-origin).dot(heading)
				if distance>=0:
					nearest=minf(nearest,distance)
	for child in node.get_children():
		if child is Node3D: nearest=minf(nearest,ray(child,origin,heading))
	return nearest

func bounds_axis(node:Node3D,origin:Vector3,axis:Vector3)->Vector2:
	var bounds:=Vector2(INF,-INF)
	if node is MeshInstance3D and node.mesh != null:
		for i in node.mesh.get_surface_count():
			for p in node.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				var d:float=(node.to_global(p)-origin).dot(axis)
				bounds=Vector2(minf(bounds.x,d),maxf(bounds.y,d))
	for child in node.get_children():
		if child is Node3D:
			var span:=bounds_axis(child,origin,axis)
			bounds=Vector2(minf(bounds.x,span.x),maxf(bounds.y,span.y))
	return bounds

func _sample(index:int,label:String) -> void:
	if DisplayServer.get_name()=="headless" or capture_dir.is_empty(): return
	var rig:Node3D=game.world.fleets[index]
	var p:=rig.global_position
	var camera:Camera3D=game.world.cam
	camera.fov=40.0
	camera.position=p+Vector3(-2.8,4.4,2.4)
	camera.look_at(p+Vector3(.30,.38,0))
	if game.world.has_method("refresh_cutaway"): game.world.refresh_cutaway()
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(capture_dir+"-"+label+".png")==OK)
