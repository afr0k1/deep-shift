extends SceneTree
# Structural art must never enter navigable or unoccupied cells.
const View := preload("res://game/mine_view.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var world := View.new()
	# The shared entrance pad was not authored as part of the auxiliary GLB.
	root.add_child(world)
	for facing in [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
		for powered in [false,true]:
			var p := Node3D.new()
			world.add_child(p)
			world._plant_installation(p,facing,powered,true)
			var model := p.get_child(p.get_child_count()-1) as Node3D
			var live := model.find_child("LiveBus",true,false) as Node3D
			var idle := model.find_child("IdleBus",true,false) as Node3D
			assert(live.visible == powered and idle.visible != powered)
			var forward := Vector3(facing.x,0,facing.y)
			var side := Vector3(-facing.y,0,facing.x)
			var main_tile := Vector2i(-facing.x,-facing.y)
			var aux_tile := Vector2i(roundi((-forward+side).x),roundi((-forward+side).z))
			var inspect := _check(model,[main_tile,aux_tile])
			assert(inspect.has(aux_tile) and inspect.has(main_tile))
			p.free()
	world.free()
	print("POWER_BAY_AUX_GEOMETRY_OK four facings/two occupied body cells; entrance clear, powered indicators exclusive")
	quit(0)

func _check(node:Node3D,cells:Array[Vector2i]) -> Dictionary:
	var seen := {}
	if node is MeshInstance3D and node.mesh != null:
		for s in node.mesh.get_surface_count():
			for v in node.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var world_poly:Vector3=node.to_global(v)
				var tile:=Vector2i(roundi(world_poly.x),roundi(world_poly.z))
				assert(tile in cells,str(tile)+" artwork outside permitted body tiles")
				seen[tile]=true
	for child in node.get_children():
		if child is Node3D:
			seen.merge(_check(child,cells))
	return seen
