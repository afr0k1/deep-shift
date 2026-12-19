extends SceneTree
const Game=preload("res://game/main.tscn")
var game
var index := -1
func _initialize():
	call_deferred("_test")
func _test():
	game=Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.menu.mission_selected.emit("t04")
	for order in [["road",Vector2i(1,3)],["power_station",Vector2i(1,2)],["teleport_pad",Vector2i(1,1)],["support_station",Vector2i(2,1)]]:
		_act(order[0],order[1])
	_act("dig",Vector2i(2,1))
	game.hud._transport_action.pressed.emit()
	for i in 130: game.sim.advance(.05)
	_act("vehicle_truck",Vector2i(1,1))
	for i in 140: game.sim.advance(.05)
	game._process(0.0)
	index=game.sim.workers.find_custom(func(w): return w.vehicle=="small_truck")
	assert(index>=0)
	var rig:Node3D=game.world.fleets[index]
	var wheel:Node3D=rig.find_child("Wheel0",true,false)
	var orient := wheel.basis
	await _sample("idle")
	_order(Vector2i(6,1))
	assert(_move_to(Vector2i(4,1),false))
	assert(not wheel.basis.is_equal_approx(orient))
	await _sample("drive")
	assert(_move_to(Vector2i(6,1),true))
	var heading:float=game.world.miners[index].rotation.y
	_order(Vector2i(6,4))
	assert(_move_to(Vector2i(6,3),false))
	assert(absf(angle_difference(heading,game.world.miners[index].rotation.y))>1.0)
	await _sample("turn")
	print("T04_TRUCK_WHEEL_ROUNDNESS_OK normal tread and hub clearance at rest, motion, and corner")
	quit(0)

func _sample(label:String):
	var rig:Node3D=game.world.fleets[index]
	var truck:Node3D=game.world.miners[index]
	var wheel:Node3D=rig.find_child("Wheel0",true,false)
	var b := wheel.global_basis
	print("T04 TRUCK ",label," pos=",truck.global_position," rig scale=",rig.scale," wheel radius-scale y/z ",b.y.length(),"/",b.z.length()," axle=",wheel.rotation.x)
	for i in 4:
		var tire: Node3D = rig.find_child("Wheel%d" % i,true,false)
		var basis := tire.global_basis
		assert(is_equal_approx(basis.y.length(),basis.z.length()))
		assert(absf(basis.z.normalized().dot(basis.y.normalized())) < .00001)
		assert(is_equal_approx(basis.x.length(),rig.scale.x*1.053))
		assert(is_equal_approx(basis.y.length(),rig.scale.y*1.053))
		var hub := rig.to_local(tire.global_position)
		var expected := Vector3(-.334 if i%2==0 else .334,.155*1.053,.437 if i<2 else -.427)
		assert(hub.distance_squared_to(expected)<.00001,"the scale sleeve cannot move the axle")
	if DisplayServer.get_name()=="headless" or OS.get_environment("RR_TRUCK_VIEW").is_empty(): return
	var camera:Camera3D=game.world.cam
	var center:=truck.global_position
	camera.fov=38.0
	var view := OS.get_environment("RR_TRUCK_VIEW")
	if view=="side":
		camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		camera.size=2.49
		camera.position=center+truck.global_basis*Vector3(-3.04,.34,0.)
		camera.look_at(center+Vector3(0,.34,0))
	else:
		camera.projection=Camera3D.PROJECTION_PERSPECTIVE
		camera.position=center+truck.global_basis*(Vector3(-4.8,3.2,2.2) if view=="normal" else Vector3(-2.51,1.45,1.02))
		camera.look_at(center+Vector3(0,.27,0))
	if game.world.has_method("refresh_cutaway"): game.world.refresh_cutaway()
	await process_frame
	await RenderingServer.frame_post_draw
	var prefix:=OS.get_cmdline_user_args()[-1]
	assert(root.get_texture().get_image().save_png(prefix+"-"+label+".png")==OK)

func _move_to(p:Vector2i, settled:bool)->bool:
	for i in 700:
		var w:Dictionary=game.sim.workers[index]
		if w.cell==p and (not settled or w.state=="idle"): return true
		game.sim.advance(.05)
		game._update_fog()
		game.world.render(game.sim)
	return false

func _order(p:Vector2i):
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(index)
	game.world.ground_command.emit(p)
	assert(game.sim.workers[index].state=="direct_move",game.sim.message)

func _act(mode:String,point:Vector2i):
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(point)
