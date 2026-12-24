extends SceneTree
## Natural three-layer pile, actual floor order, independent ray/mesh check.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
var g
func _initialize()->void:call_deferred("_test")
func tick()->void:
	g.sim.advance(1./30.);g._update_fog();g.world.render(g.sim,1./30.)
func move_to(cell:Vector2i)->void:
	g.hud.select_mode("dig");g.world.miner_pressed.emit(0);g.world.ground_command.emit(cell)
func _test()->void:
	g=Game.instantiate();root.add_child(g);g.completed=Campaign.PLAYABLE.keys()
	g.menu.mission_selected.emit("m09");g.set_process(false)
	var end:=Vector2i(7,13);g.world.focus_cell(end,5,.9)
	for t in 200:
		tick()
		if g.sim.cells.get(end)=="rubble":break
	move_to(end)
	var last:=0.;var biggest_step:=0.;var mid:=false
	for t in 280:
		tick()
		var height:float=g.world.miners[0].position.y
		biggest_step=maxf(biggest_step,absf(height-last));last=height
		if height>.045 and height<.15:mid=true
		if g.sim.workers[0].cell==end and g.sim.workers[0].state=="idle":break
	assert(g.sim.workers[0].cell==end and g.sim.rubble_depth[end]==3)
	var faces:PackedVector3Array=g.world.terrain[end].mesh.get_faces()
	var top:=0.
	for i in range(0,faces.size(),3):
		var hit=Geometry3D.ray_intersects_triangle(Vector3(0,2,0),Vector3.DOWN,faces[i],faces[i+1],faces[i+2])
		if hit!=null:top=maxf(top,hit.y)
	assert(top>.25 and absf(top-last)<.025,"Miner at centre must follow the actual ore/ice mesh, not a prescribed box")
	assert(mid and biggest_step<.13,"Entering the pile should rise gradually")
	g.hud.save_requested.emit();g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	g.world.render(g.sim,0);assert(g.sim.workers[0].cell==end and absf(g.world.miners[0].position.y-last)<.001)
	move_to(Vector2i(5,13))
	for t in 200:
		tick()
		if g.sim.workers[0].state=="idle":break
	assert(g.sim.workers[0].cell==Vector2i(5,13) and absf(g.world.miners[0].position.y)<.001)
	print("M09_RUBBLE_FOOT_SUPPORT_OK centre %.4f, ray %.4f, largest entry step %.4f; restored & returned to flat ground" % [last,top,biggest_step])
	Save.delete_slot();g.queue_free();await process_frame;await process_frame;quit()
