extends Node3D
## Draw a deposit only while a physical pile still exists on an explored tile.
const ART = preload("res://game/visual/pile_art.gd")
var art = ART.new()
var _nodes: Dictionary = {}
var _amounts: Dictionary = {}

func render(sim) -> void:
	for cell in _nodes.keys():
		if not sim.piles.has(cell) or (sim.fog_enabled and not sim.revealed.has(cell)):
			_remove(cell)
	for cell in sim.piles:
		if sim.fog_enabled and not sim.revealed.has(cell):
			continue
		var stock: Dictionary = sim.piles[cell]
		var count := Vector2i(int(stock.ore), int(stock.crystal))
		var lift := -0.010
		if sim.cells.get(cell,"") == "rubble":
			var levels: Dictionary = sim.get("rubble_depth") if "rubble_depth" in sim else {}
			lift = .044+.042*int(levels.get(cell,1))
		if _amounts.get(cell, Vector2i(-1,-1)) == count:
			_nodes[cell].position.y = lift
			continue
		_remove(cell)
		var model: Node3D = art.pile(count.x, count.y, hash(cell))
		add_child(model)
		model.position = Vector3(cell.x,lift,cell.y)
		_nodes[cell] = model
		_amounts[cell] = count

func _remove(cell: Vector2i) -> void:
	if not _nodes.has(cell):
		return
	_nodes[cell].hide() # Deferred deletion must not render both old and new counts.
	_nodes[cell].queue_free()
	_nodes.erase(cell)
	_amounts.erase(cell)

# On a deliberate click only. Use the triangles displayed at this exact seed and
# stock count; a neighbouring crystal must never masquerade as an ore specimen.
func specimen_at(cell:Vector2i,cam:Camera3D,screen:Vector2)->String:
	var node:MeshInstance3D=_nodes.get(cell)
	if not is_instance_valid(node) or not node.is_visible_in_tree() or node.mesh==null:return ""
	var origin:=node.to_local(cam.project_ray_origin(screen))
	var ray:Vector3=node.global_transform.basis.inverse()*cam.project_ray_normal(screen)
	if node.mesh.get_aabb().intersects_ray(origin,ray)==null:return ""
	var closest:=INF;var kind:=""
	for surface in node.mesh.get_surface_count():
		var material:=node.mesh.surface_get_material(surface)
		var crystal:bool=art.glass.has(material)
		if not crystal and not art.metals.has(material):continue
		var arrays:=node.mesh.surface_get_arrays(surface)
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var indices=arrays[Mesh.ARRAY_INDEX]
		var count:int=indices.size() if indices!=null else vertices.size()
		for j in range(0,count,3):
			var a:Vector3=vertices[indices[j] if indices!=null else j]
			var b:Vector3=vertices[indices[j+1] if indices!=null else j+1]
			var c:Vector3=vertices[indices[j+2] if indices!=null else j+2]
			var hit=Geometry3D.ray_intersects_triangle(origin,ray,a,b,c)
			if hit==null:continue
			var distance:=origin.distance_squared_to(hit)
			if distance<closest:closest=distance;kind="crystal" if crystal else "ore"
	return kind
