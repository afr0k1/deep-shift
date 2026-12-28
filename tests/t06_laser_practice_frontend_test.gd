extends SceneTree
## Launch the real t06 card exercise; require stock delivery and keep its slot independent.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
const Laser := Vector2i(5,3)
const Hard := Vector2i(7,3)
const Crystal := Vector2i(8,3)
var game

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if DisplayServer.get_name()!="headless":root.size=Vector2i(1280,720)
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var sounds:Array[String]=[]
	game.sim.mechanism_audio_event.connect(func(cue,_cell):sounds.append(cue))
	assert(Campaign.catalog([]).size() == 33 and Campaign.TRAINING.size() == 8)
	assert(not Campaign.PLAYABLE.has(Campaign.LASER_PRACTICE_ID))
	game.menu.mission_selected.emit("t06")
	game.hud.save_requested.emit()
	var main := Save.read_slot()
	assert(main.mission_id == "t06" and main.state.oxygen_remaining == 60.0)
	game.hud.menu_requested.emit()
	show_practice("Практика: супертелепорт")
	assert(game.current_id == Campaign.ADVANCED_PRACTICE_ID and game.sim.require_building == "super_teleport")
	game.hud.save_requested.emit()
	var super_slot := Save.read_slot(game.ADVANCED_PRACTICE_SLOT)
	assert(super_slot.mission_id == Campaign.ADVANCED_PRACTICE_ID)
	game.hud.menu_requested.emit()
	show_practice("Практика: горный лазер")
	assert(game.current_id == Campaign.LASER_PRACTICE_ID and game.sim.oxygen_remaining < 0)
	assert(game.sim.crystals == 1 and game.sim.goal == 1 and game.sim.structures[Laser].powered)
	var crew_count:int=game.sim.workers.size()
	game.world.render(game.sim)
	_check_art(false,true,crew_count)

	assert(game.sim.revealed.has(Hard) and not game.sim.revealed.has(Crystal))
	assert(game.hud._objective.text.contains("Резать породу"))
	click(Laser)
	assert(game._selected_structure == Laser and game.hud._stationary_mining_button.visible)
	var aim: Button = game.hud._stationary_mining_button
	game.hud._power_action.pressed.emit()
	assert(aim.disabled and not game.sim.structures[Laser].powered)
	game.world.render(game.sim)
	_check_art(false,false,crew_count)
	assert(game.hud._objective.text.contains("Включите питание"))
	aim.pressed.emit()
	assert(not game._stationary_mining_aim and game.sim.crystals == 1 and game.sim.cells[Hard] == "hard_rock")
	game.hud._power_action.pressed.emit()
	assert(not aim.disabled and game.sim.structures[Laser].powered)
	game.world.render(game.sim)
	_check_art(false,true,crew_count)
	aim.pressed.emit()
	assert(game._stationary_mining_aim)
	assert(game.hud._objective.text.contains("твёрдую стену"))
	click(Crystal)
	assert(game.sim.cells[Crystal] == "crystal" and game.sim.crystals == 1 and game.sim.stationary_mining_pulses(Laser) == 0)
	assert(game._stationary_mining_aim and sounds.is_empty())
	var capture:=DisplayServer.get_name()!="headless" and OS.get_cmdline_user_args().has("--capture-installation")
	var args:=OS.get_cmdline_user_args()
	if capture:
		_camera()
		await process_frame
	click(Hard)
	assert(game.sim.cells[Hard] == "floor" and game.sim.crystals == 0 and game.sim.stationary_mining_pulses(Laser) == 1)
	assert(game.sim.discharged_crystals==0 and not game.hud._discharged.visible)
	assert(sounds==["mining_pulse_station"])
	assert(game.world.has_node("StationaryMiningPulse") and not game.world.has_node("StationaryMiningPulseTwin"))
	if capture:
		game._update_fog()
		game.world.render(game.sim)
		_camera()
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1].replace(".png","-Single.png"))==OK)

	assert(not game._stationary_mining_aim and not game.sim.finished and game.sim.delivered_crystals == 0)
	game._update_fog()
	assert(game.sim.revealed.has(Crystal))
	game.hud.save_requested.emit()
	var laser_slot := Save.read_slot(game.LASER_PRACTICE_SLOT)
	assert(laser_slot.mission_id == Campaign.LASER_PRACTICE_ID and laser_slot.state.structures[Laser].mining_pulses == 1)
	assert(laser_slot.state.discharged_crystals==0)
	assert(Save.read_slot() == main and Save.read_checkpoint("t06") == main and Save.read_slot(game.ADVANCED_PRACTICE_SLOT) == super_slot)
	game.hud.menu_requested.emit()
	show_practice("Продолжить лазер")
	assert(game.current_id == Campaign.LASER_PRACTICE_ID and game.sim.crystals == 0 and game.sim.stationary_mining_pulses(Laser) == 1)
	assert(game.world._mining_visuals.is_empty())
	click(Laser)
	assert(aim.visible and not aim.disabled)
	aim.pressed.emit()
	assert(game.hud._objective.text.contains("открывшуюся жилу"))
	click(Crystal)
	assert(game.sim.cells[Crystal] == "floor" and game.sim.piles.get(Crystal,{}).crystal == 1)
	assert(sounds==["mining_pulse_station","mining_pulse_station"])
	assert(game.sim.stationary_mining_pulses(Laser) == 0 and not game.sim.finished and game.sim.delivered_crystals == 0)
	game._process(0.)
	assert(game.sim.discharged_crystals==1 and game.hud._discharged.visible and game.hud._discharged.text=="Разряж. 1")
	assert(game.hud._objective.text.contains("добытый кристалл"))
	assert(wait_until(func(): return game.sim.finished,45))
	game._process(0.0)
	assert(game.sim.delivered_crystals == 1 and game.sim.crystals == 1 and game.completed.is_empty())
	assert(Save.read_slot() == main and Save.read_slot(game.ADVANCED_PRACTICE_SLOT) == super_slot and game.completed_practices==[Campaign.LASER_PRACTICE_ID] and preload("res://game/campaign_slots.gd").profile(1).practices==[Campaign.LASER_PRACTICE_ID])
	game.hud.menu_requested.emit()
	show_practice("Сначала")
	assert(not game.sim.finished and game.sim.crystals == 1 and game.sim.cells[Hard] == "hard_rock")
	game.hud.select_mode("upgrade")
	click(Laser)
	assert(game.sim.ore == 0 and game.sim.stationary_mining_capacity(Laser) == 4)
	game.world.render(game.sim)
	_check_art(true,true,game.sim.workers.size())
	if capture:
		_camera()
		await process_frame

	game.hud.select_mode("dig")
	click(Laser)
	aim.pressed.emit()
	click(Hard)
	assert(game.sim.crystals == 0 and game.sim.stationary_mining_pulses(Laser) == 3)
	assert(game.sim.discharged_crystals==0)
	assert(game.world.has_node("StationaryMiningPulse") and game.world.has_node("StationaryMiningPulseTwin") and game.world._mining_visuals.size()==2)
	assert(sounds.count("mining_pulse_station")==3 and game.sim.workers.size()==crew_count)
	if capture:
		game._update_fog()
		game.world.render(game.sim)
		_camera()
		var marks:Array=game.world._mining_visuals.duplicate()
		var old_scales:Array=marks.map(func(mark):return mark.scale)
		game.world.animation_paused=true
		await create_timer(.23).timeout
		assert(marks.all(func(mark):return is_instance_valid(mark)))
		assert(marks.map(func(mark):return mark.scale)==old_scales)
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
		game.world.animation_paused=false

	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "t06" and game.sim.oxygen_remaining == 60.0 and game.sim.require_building == "support_station")
	print("T06_LASER_PRACTICE_OK two pulses/one crystal, power and fog rejection, staged delivery, optional four-pulse upgrade, distinct slots")
	quit(0)

func _camera()->void:
	var center:=Vector3(Laser.x+.36,.56,Laser.y)
	game.world.cam.position=center+Vector3(-.8,4.7,-3.3)
	game.world.cam.look_at(center)
	game.world.refresh_cutaway()

func _check_art(twin:bool,powered:bool,count:int)->void:
	var node:Node3D=game.world.buildings[Laser].node.find_child("MiningLaser",true,false)
	assert(node!=null)
	var head:=node.find_child("Head",true,false) as Node3D
	assert(head!=null and head.position.y>.80)
	assert(head.get_node_or_null("BeamOrigin")!=null)
	assert((head.get_node_or_null("BeamOriginSecond")!=null)==twin)
	var figures:=node.find_children("DecorativeOperator","Node3D",true,false)
	assert(figures.size()==(2 if twin else 1))
	assert(figures.all(func(f):return f.get_meta("decorative_only",false)) and game.sim.workers.size()==count)
	assert((node.find_child("StatusLight",true,false) as Node3D).visible==powered)
	assert((node.find_child("IdleLight",true,false) as Node3D).visible!=powered)
	var foundation:=false
	for mesh in node.find_children("*","MeshInstance3D",true,false):
		for ix in mesh.mesh.get_surface_count():
			var m=mesh.get_surface_override_material(ix)
			if m is ShaderMaterial and m.shader.resource_path.ends_with("teleport_foundation.gdshader"):foundation=true
	assert(foundation)

func click(p: Vector2i) -> void:
	game.world.tile_pressed.emit(p)

func show_practice(caption: String) -> void:
	game.menu._list("training")
	assert(game.menu._rows.size() == 8)
	game.menu._rows[5].pressed.emit()
	var super_button := find_button(game.menu._brief,"Практика: супертелепорт")
	if super_button == null: super_button = find_button(game.menu._brief,"Продолжить практику")
	if super_button == null: super_button = find_practice_start(game.menu._brief,Campaign.ADVANCED_PRACTICE_ID)
	var laser_button := find_button(game.menu._brief,"Практика: горный лазер")
	if laser_button == null: laser_button = find_button(game.menu._brief,"Продолжить лазер")
	if laser_button == null: laser_button = find_practice_start(game.menu._brief,Campaign.LASER_PRACTICE_ID)
	var main_button := find_button(game.menu._brief,"Начать заново")
	assert(super_button != null and laser_button != null and main_button != null)
	assert(super_button.position.y + super_button.size.y < laser_button.position.y)
	assert(laser_button.position.y + laser_button.size.y < main_button.position.y)
	var launch := find_button(game.menu._brief,caption)
	assert(is_instance_valid(launch) and launch.visible and not launch.disabled)
	launch.pressed.emit()

func find_practice_start(node:Node,id:String)->Button:
	if node is Button and node.get_meta("practice_id","")==id and node.get_meta("practice_action","")=="start":return node
	for child in node.get_children():
		var found:=find_practice_start(child,id)
		if found!=null:return found
	return null

func find_button(node: Node, caption: String) -> Button:
	if node is Button and node.text == caption: return node
	for child in node.get_children():
		var found := find_button(child,caption)
		if found != null: return found
	return null

func wait_until(condition: Callable, seconds: float) -> bool:
	for i in ceili(seconds/.05):
		if condition.call(): return true
		game.sim.advance(.05)
		game._update_fog()
	return condition.call()
