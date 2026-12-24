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
