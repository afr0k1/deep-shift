extends SceneTree

const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const CASES := {
	"t01": [{"cell":Vector2i(6,2),"y":0.02}, {"cell":Vector2i(4,1),"wall":true}],
	"t02": [{"cell":Vector2i(2,3),"y":0.65}, {"cell":Vector2i(4,2),"wall":true}],
	"t03": [{"cell":Vector2i(2,3),"y":0.62}, {"cell":Vector2i(3,3),"y":0.03}, {"cell":Vector2i(4,3),"y":0.03}, {"cell":Vector2i(5,3),"y":0.03}],
	"t05": [{"cell":Vector2i(2,3),"y":0.65}, {"cell":Vector2i(4,2),"wall":true}],
	"t08": [{"cell":Vector2i(4,7),"y":0.03}, {"cell":Vector2i(4,6),"y":0.03}, {"cell":Vector2i(5,7),"y":0.03}],
	"m02": [{"cell":Campaign.PATH_TO_POWER_GATE,"wall":true}],
}

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	for size: Vector2i in [Vector2i(800,480),Vector2i(1280,800)]:
		root.size = size
		await process_frame
		if root.size != size:
			_fail("unexpected window size %s instead of %s" % [root.size,size])
			return
		for id: String in CASES:
			game.menu.mission_selected.emit(id)
			if game.current_id != id:
				_fail("couldn't open " + id)
				return
			await process_frame
			var compact_defense := id == "t08" and size.y < 640
			var elevation: float = 2.30 if id == "t02" else 1.03 if compact_defense else game.world.CAMERA_ELEVATION
			var initial_pan := Vector3(0,0,2.1) if compact_defense else Vector3.ZERO
			if not is_equal_approx(game.world.top_camera_elevation,elevation) or not game.world.pan.is_equal_approx(initial_pan):
				_fail("%s at %s inherited another mission's framing" % [id,size])
				return
			game.world.render(game.sim,0.0)
			for target: Dictionary in CASES[id]:
				var c: Vector2i = target.cell
				var y: float = game.world._wall_height(c) * 0.91 if target.get("wall",false) else target.y
				var center: Vector2 = game.world.cam.unproject_position(Vector3(c.x,y,c.y))
				var hit: Vector2i = game.world._pick(center)
				if hit != c:
					_fail("%s %s camera ray hit %s instead of %s" % [id, size, hit, c])
					return
			if id == "m02" and game.sim.revealed.has(Campaign.PATH_TO_POWER_RESERVE):
				_fail("camera exposed the surveyed annex")
				return
			game.hud.menu_requested.emit()
		if not await _test_timed_building_camera(game, size):
			return
	print("OPENING_CAMERA_TARGETS_OK: stock rays at 800x480 and 1280x800 for t01/t02/t03/t05/t06/t08/m02, timed work cells and hidden annex")
	quit(0)

# Verify the timed tutorial with the actual buildings already present:
# projecting onto an empty board would miss the Store or station interception.
func _test_timed_building_camera(game, size: Vector2i) -> bool:
	game.menu.mission_selected.emit("t06")
	await process_frame
	var cells := [Vector2i(3,7),Vector2i(3,6),Vector2i(3,5)]
	var modes := ["road","power_station","support_station"]
	for stage in cells.size():
		var tile: Vector2i = cells[stage]
		var at: Vector2 = game.world.cam.unproject_position(Vector3(tile.x,.03,tile.y))
		var hit: Vector2i = game.world._pick(at)
		if hit != tile:
			_fail("t06 %s stage %d camera ray hit %s instead of %s" % [size,stage,hit,tile])
			return false
		game.sim.action_at(tile,modes[stage])
		var ready := false
		for i in 550:
			game.sim.advance(.05)
			if game.sim.failed:
				break
			if stage == 0:
				ready = game.sim.roads.get(tile,false)
			else:
				ready = game.sim.structures.get(tile,{}).get("powered",false)
			if ready:
				break
		if not ready or game.sim.failed or game.sim.oxygen_remaining <= 0.0:
			_fail("t06 %s stage %d did not commission with air left" % [size,stage])
			return false
		game.world.render(game.sim,0.0)
	game.hud.menu_requested.emit()
	return true

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
