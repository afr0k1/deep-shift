extends SceneTree
const Game:=preload("res://game/main.tscn")
const Rules:=preload("res://missions/drill_relay.gd")
const Save:=preload("res://game/mission_save.gd")
const Legacy:=preload("res://tests/t07_legacy_fixture.gd")
var game:Node
var audio_checks:=false
var capture:AudioEffectCapture
const VEHICLE_SAMPLES:=["drill_heavy_loop","drill_walker_loop","drill_crusher_loop"]

func _initialize()->void:call_deferred("_test")
func _test()->void:
	game=Game.instantiate();root.add_child(game);await process_frame
	root.size=Vector2i(1280,720)
	game.set_process(false)
	audio_checks=OS.get_environment("RR_T07_DRILL_AUDIO")=="1"
	if audio_checks:
		assert(DisplayServer.get_name()!="headless")
		game._apply_graphics({"music_volume":0,"sound_volume":75})
	Legacy.start(game)
	game.hud.save_requested.emit();game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(game.current_id=="t07" and game.sim.height==17 and game.sim.required_vehicle_kind=="granite_grinder" and not game.sim.classic_drill_relay())
	game.hud.menu_requested.emit();game.menu.mission_selected.emit("t07")
	assert(game.sim.classic_drill_relay() and game.sim.fog_enabled and game.sim.parked_vehicles.size()==3 and game.sim.workers.size()==1)
	assert(game.sim.workers[0].vehicle=="" and not game.sim.workers[0].get("driver",false))
	assert(game.sim.revealed.has(Rules.CLASSIC_HAND_FACE) and not game.sim.revealed.has(Rules.CLASSIC_DIGGER))
	game.hud.save_requested.emit()
	assert(Save.read_slot().state.parked_vehicles.size()==3,"fresh classic must be serializable")
	_order("dig",Rules.CLASSIC_FACES[0])
	assert(game.sim.queued.is_empty(),"no orders beyond first wall")
	_order("dig",Rules.CLASSIC_HAND_FACE)
	assert(_until(func():return game.sim.workers[0].state=="digging" and game.sim.workers[0].path.is_empty() and game.sim.workers[0].progress>.2,400))
	assert(game.sim.workers[0].vehicle=="")
	if DisplayServer.get_name()!="headless":
		var args:=OS.get_cmdline_user_args()
		if args.size()>0 and args[-1].ends_with(".png"):
			var center:Vector3=game.world.miners[0].global_position+Vector3(.32,.33,0)
			await _capture(center,args[-1].get_basename()+"-Hand.png")
	var progress:float=game.sim.workers[0].progress
	game.hud.save_requested.emit();game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(game.sim.classic_drill_relay() and is_equal_approx(game.sim.workers[0].progress,progress))
	assert(_until(func():return game.sim.cells[Rules.CLASSIC_HAND_FACE]=="floor",400))
	assert(game.sim.revealed.has(Rules.CLASSIC_DIGGER) and not game.sim.revealed.has(Rules.CLASSIC_GRINDER))
	var vehicles:=[Rules.CLASSIC_DIGGER,Rules.CLASSIC_GRINDER,Rules.CLASSIC_CRUSHER]
	for i in 3:
		if i>0:_dismount()
		_board(vehicles[i])
		assert(_until(func():return game.sim.workers[0].vehicle==Rules.VEHICLES[i],900))
		assert(game.sim.workers[0].get("driver",false))
		var face:Vector2i=Rules.CLASSIC_FACES[i]
		if audio_checks:
			game.world.focus_cell(face,6.2,-.25)
			game._stop_work_audio()
			_setup_audio_capture()
		_order("dig",face)
		assert(_until(func():return game.sim.workers[0].state=="digging" and game.sim.workers[0].path.is_empty() and game.sim.workers[0].progress>.12,900))
		assert(not game.sim.request_crusher_beam(0,face),"cutters must touch; no laser shortcuts in this lesson")
		if audio_checks:
			game._sync_mine_foley(.05)
			await _sample_drill(i)
		if i==0 and DisplayServer.get_name()!="headless":
			var args:=OS.get_cmdline_user_args()
			if args.size()>0 and args[-1].ends_with(".png"):
				var center:Vector3=game.world.miners[0].global_position+Vector3(.34,.32,0)
				await _capture(center,args[-1])
		assert(_until(func():return game.sim.cells[face]=="floor",400))
		if audio_checks:
			var release:String=VEHICLE_SAMPLES[i].replace("_loop","_release")
			assert(game._drill_release_voices.any(func(v):return v.playing and v.stream==game._sound_bank.get_stream(release)))
			print("VEHICLE_DRILL_RELEASE_OK ",release)
	game.world.vehicle_pressed.emit(0)
	game.world.ground_command.emit(Rules.CLASSIC_EXIT)
	assert(_until(func():return game.sim.workers[0].cell==Rules.CLASSIC_EXIT and game.sim.workers[0].state=="idle",900))
	_dismount()
	assert(game.sim.parked_vehicles[Rules.CLASSIC_EXIT].kind=="chrome_crusher")
	game.hud.save_requested.emit();game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(game.sim.classic_drill_relay() and game.sim.parked_vehicles.has(Rules.CLASSIC_EXIT))
	var parked:Node3D=game.world.parked[Rules.CLASSIC_EXIT]
	assert((parked.global_basis.z.normalized()).angle_to(Vector3.RIGHT)<.015,"saved Crusher lost its parked direction")
	var saved:=Save.read_slot()
	for bad in [-10,360,90.5,"90"]:
		var corrupt:=saved.duplicate(true)
		corrupt.state.parked_vehicles[Rules.CLASSIC_EXIT].yaw_deg=bad
		assert(not Save._valid_parked(corrupt.state,"t07"))
	# Approach on foot at a right angle to the parked chassis. Mounting and
	# reloading before driving must not substitute the pedestrian's heading.
	var side:=Rules.CLASSIC_EXIT+Vector2i.UP
	game.world.miner_pressed.emit(0);game.world.ground_command.emit(side)
	assert(_until(func():return game.sim.workers[0].cell==side and game.sim.workers[0].state=="idle",900))
	_board(Rules.CLASSIC_EXIT)
	assert(_until(func():return game.sim.workers[0].vehicle=="chrome_crusher",900))
	var facing:Vector3=game.world.fleets[0].global_basis.z.normalized()
	assert(facing.angle_to(Vector3.RIGHT)<.015)
	game.hud.save_requested.emit();game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(game.world.fleets[0].global_basis.z.normalized().angle_to(facing)<.015)
	saved=Save.read_slot()
	for bad in [-1,360,90.5,"90"]:
		var corrupt:=saved.duplicate(true);corrupt.state.workers[0].mounted_yaw_deg=bad
		assert(Save._prepare(corrupt).is_empty())
	game.world.vehicle_pressed.emit(0);game.world.ground_command.emit(side)
	assert(_until(func():return game.sim.workers[0].cell==side and game.sim.workers[0].state=="idle",900))
	assert(not game.sim.workers[0].has("mounted_yaw_deg"))
	assert(game.world.fleets[0].global_basis.z.normalized().angle_to(facing)>1.3)
	game.world.vehicle_pressed.emit(0);game.world.ground_command.emit(Rules.CLASSIC_EXIT)
	assert(_until(func():return game.sim.workers[0].cell==Rules.CLASSIC_EXIT and game.sim.workers[0].state=="idle",900))
	_dismount()
	_order("collect",Rules.CLASSIC_CRYSTAL)
	assert(_until(func():return game.sim.finished,1600))
	game._process(0.)
	assert(game.sim.delivered_crystals==1 and game.completed.has("t07"))
	print("CLASSIC_T07_NATIVE_RULES_OK legacy Continue, hand drill, actual 3 mounts and mining, hidden routes, mid-save and normal t07 victory")
	quit()
func _capture(center:Vector3,path:String)->void:
	game.light_rig.render(game.sim,game.world.terrain_revision());game.loose_resources.render(game.sim)
	game.world.cam.position=center+Vector3(-1.6,2.,1.8);game.world.cam.look_at(center);game.world.refresh_cutaway()
	await process_frame;await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(path)==OK)
func _setup_audio_capture()->void:
	if capture!=null:return
	capture=AudioEffectCapture.new();capture.buffer_length=30.
	AudioServer.add_bus()
	var bus:=AudioServer.get_bus_count()-1
	AudioServer.set_bus_name(bus,"Drill QA")
	AudioServer.set_bus_send(bus,game.MACHINE_BUS)
	for slot in game._drill_loop_slots["drill_heavy_loop"]:slot.voice.bus=&"Drill QA"
	AudioServer.add_bus_effect(bus,capture)

func _sample_drill(i:int)->void:
	var name:String=VEHICLE_SAMPLES[i]
	var slot:Dictionary=game._drill_loop_slots["drill_heavy_loop"].filter(func(s):return s.worker==0 and s.voice.playing)[0]
	assert(slot.sample==name and slot.voice.stream==game._sound_bank.get_stream(name))
	capture.clear_buffer()
	var dropped:=capture.get_discarded_frames()
	await create_timer(.24).timeout
	assert(capture.get_discarded_frames()==dropped)
	var frames:=capture.get_buffer(capture.get_frames_available())
	assert(frames.size()>2000)
	var square:=0.;var peak:=0.
	for frame in frames:
		square+=(frame.x*frame.x+frame.y*frame.y)*.5
		peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)))
	var rms:=sqrt(square/frames.size())
	assert(rms>.0005 and peak<.5)
	print("VEHICLE_DRILL_CONTACT_OK ",name," frames=",frames.size()," rms=",rms," peak=",peak)

func _tick()->void:
	game.sim.advance(.05);game._update_fog();game.world.render(game.sim,.05);game.hud.render(game.sim)
	if audio_checks:game._sync_mine_foley(.05)
func _until(check:Callable,n:int)->bool:
	for i in n:
		if check.call():return true
		_tick()
	return check.call()
func _order(mode:String,cell:Vector2i)->void:
	game.hud.select_mode(mode);game.world.tile_pressed.emit(cell)
func _dismount()->void:
	var cell:Vector2i=game.sim.workers[0].cell
	var held:Vector3=game.world.fleets[0].global_basis.z.normalized()
	game.world.vehicle_pressed.emit(0);game.hud.vehicle_dismount_requested.emit()
	assert(game.sim.workers[0].vehicle.is_empty())
	game.world.render(game.sim,0.)
	var parked:Node3D=game.world.parked[cell]
	assert(held.angle_to(parked.global_basis.z.normalized())<.015,"parked rig changed heading without movement")
func _board(cell:Vector2i)->void:
	game.world.miner_pressed.emit(0);game.world.parked_vehicle_pressed.emit(cell);game.hud.parked_board_requested.emit()
