extends SceneTree
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
## Headless by default. RR_DIGGER_BASELINE=1 checks pre-change geometry.
## A windowed renderer and optional PNG prefix capture the same native route.
const BAY := Vector2i(9,13)
const DIRT := Vector2i(9,14)
const EXIT := Vector2i(9,10)
const WEST := Vector2i(8,10)
var game
var out_prefix: String
var candidate := false

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var args := OS.get_cmdline_user_args()
	candidate = OS.get_environment("RR_DIGGER_BASELINE") != "1"
	out_prefix = args[-1] if not args.is_empty() else ""
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	preload("res://tests/t07_legacy_fixture.gd").start(game)
	assert(game.current_id == "t07" and game.sim.parked_vehicles[BAY].kind == "small_digger")
	game.hud.select_mode("dig")
	game.world.miner_pressed.emit(0)
	game.world.ground_command.emit(Vector2i(9,11))
	assert(until(func(): return game.sim.workers[0].cell == Vector2i(9,11) and game.sim.workers[0].state == "idle"))
	drill(Vector2i.DOWN,Vector2i(9,12))
	assert(until(func(): return game.sim.cells[Vector2i(9,12)] == "floor"))
	key(KEY_F1)
	game.world.parked_vehicle_pressed.emit(BAY)
	assert(not game.hud._parking_action.disabled)
	game.hud._parking_action.pressed.emit()
	assert(until(func(): return game.sim.workers[0].vehicle == "small_digger"))
	game._process(0.0)
	game.world.vehicle_pressed.emit(0)
	drill(Vector2i.DOWN,DIRT)
	for i in range(1,9):
		tick()
		if i in [3,5,8]: await sample("south-"+str(i),2,13.5)
	assert(until(func(): return game.sim.cells[DIRT] == "floor"))
	drive(DIRT)
	for i in 8: tick(.01)
	assert(game.sim.workers[0].state == "direct_move")
	await sample("travel")
	assert(until(func(): return game.sim.workers[0].state == "idle"))
	drive(EXIT)
	assert(until(func(): return game.sim.workers[0].cell == Vector2i(9,12)))
	await sample("tight-drive")
	assert(until(func(): return game.sim.workers[0].cell == EXIT and game.sim.workers[0].state == "idle"))
	drill(Vector2i.LEFT,WEST)
	for i in 6: tick()
	await sample("west",0,8.5)
	assert(until(func(): return game.sim.cells[WEST] == "floor"))
	drive(BAY)
	for i in 8: tick(.02)
	assert(game.sim.workers[0].state == "direct_move")
	await sample("tight-turn")
	print("T07_DIGGER_CONTACT_TWO_FACES_OK candidate=",candidate)
	quit(0)

func until(done: Callable) -> bool:
	for i in 550:
		if done.call(): return true
		tick()
	return false

func tick(dt := .05) -> void:
	game.sim.advance(dt)
	game._update_fog()
	game.world.render(game.sim)

func drive(p:Vector2i) -> void:
	key(KEY_F1)
	game.world.vehicle_pressed.emit(0)
	game.world.ground_command.emit(p)
	assert(game.sim.workers[0].state == "direct_move")

func drill(dir: Vector2i,target:Vector2i) -> void:
	key(KEY_F2)
	for j in 4:
		if game.world.follow_cursor_direction(0) == dir: break
		key(KEY_LEFT)
	assert(game.world.camera_worker == 0 and game.world.follow_cursor_direction(0) == dir)
	key(KEY_UP)
	assert(game.sim.workers[0].target == target)
	assert(until(func(): return game.sim.workers[0].state == "digging"))

func key(k:Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode=k
		e.physical_keycode=k
		e.pressed=down
		root.push_input(e,true)

func extent(node:Node3D,axis:int) -> Vector2:
	var out := Vector2(INF,-INF)
	if node is MeshInstance3D and node.mesh != null and node.visible:
		for i in node.mesh.get_surface_count():
			for v in node.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				var coordinate:float=(node.global_transform*v)[axis]
				out.x=minf(out.x,coordinate)
				out.y=maxf(out.y,coordinate)
	for child in node.get_children():
		if child is Node3D:
			var inner := extent(child,axis)
			out=Vector2(minf(out.x,inner.x),maxf(out.y,inner.y))
	return out

func sample(label:String,axis:=2,face:=0.0) -> void:
	var rig: Node3D = game.world.fleets[0]
	var bit:Node3D=rig.find_child("Bit",true,false)
	var right:Node3D=rig.find_child("BitRight",true,false)
	var wheel:Node3D=rig.find_child("Wheel0",true,false)
	var chassis:Node3D=rig.find_child("Chassis",true,false)
	var bed:Node3D=rig.find_child("TipBed",true,false)
	var ext := extent(bit,axis)
	var rr := extent(right,axis)
	print("DIGGER ",label," center=",rig.global_position," yaw=",rig.global_rotation.y," progress=",game.sim.workers[0].progress," axis=",axis," span=",ext," ",rr," spin=",bit.rotation.x," axle=",wheel.global_position," wheel_roll=",wheel.rotation.x," chassis=",extent(chassis,axis)," bed=",extent(bed,axis))
	if face != 0.0:
		assert(absf(bit.rotation.x) > .1 and is_equal_approx(bit.rotation.x,-right.rotation.x))
		for span: Vector2 in [ext,rr]:
			var near := span.y if axis == 2 else span.x
			var far := span.x if axis == 2 else span.y
			if candidate:
				assert(absf(face-near) < .03 and absf(face-far) > .18)
			else:
				assert(far > face+.2 if axis == 2 else far < face-.2)
	assert(rig.global_position.is_equal_approx(Vector3(game.sim.workers[0].pos.x,0.0,game.sim.workers[0].pos.y)))
	assert(is_equal_approx(wheel.global_position.y,.171529))
	if DisplayServer.get_name()=="headless" or out_prefix.is_empty(): return
	var camera:Camera3D=game.world.cam
	var follow:int=game.world.camera_worker
	game.world.camera_worker=-1
	var center:=Vector3(9.0,.35,13.6)
	camera.fov=40.0
	camera.position=Vector3(7.9,7.0,12.0)
	if label in ["west","tight-drive","tight-turn"]:
		center=rig.global_position+Vector3(0,.35,0)
		camera.position=rig.global_position+(Vector3(3.6,6.5,-1.9) if label=="west" else Vector3(-1.4,6.8,-1.6))
	camera.look_at(center)
	if game.world.has_method("refresh_cutaway"): game.world.refresh_cutaway()
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(out_prefix+"-"+label+".png")==OK)
	game.world.camera_worker=follow
