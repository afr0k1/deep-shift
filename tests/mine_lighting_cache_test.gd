extends SceneTree

const Lighting = preload("res://game/visual/mine_lighting.gd")

class CountedRig extends Lighting:
	var scans := 0
	func _scan_terrain(sim, fog: bool) -> void:
		scans += 1
		super._scan_terrain(sim,fog)

class TestMine extends RefCounted:
	var width := 36
	var height := 36
	var fog_enabled := true
	var cells: Dictionary = {}
	var revealed: Dictionary = {}
	var structures: Dictionary = {}

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var camera := Camera3D.new()
	root.add_child(camera)
	var rig := CountedRig.new()
	root.add_child(rig)
	rig.setup(camera)
	var sim := TestMine.new()
	for x in sim.width:
		for z in sim.height:
			sim.cells[Vector2i(x,z)] = "floor"
	var molten := Vector2i(12,14)
	var gem := Vector2i(15,17)
	var powered := Vector2i(19,20)
	sim.cells[molten] = "lava"
	sim.cells[gem] = "crystal"
	sim.structures[powered] = {"kind":"support_station","powered":false}
	sim.revealed[gem] = true
	sim.revealed[powered] = true
	rig.render(sim,0)
	assert(rig.scans==1 and _has(rig,gem) and not _has(rig,molten))
	for i in 12: rig.render(sim,0)
	assert(rig.scans==1)
	sim.structures[powered]["powered"] = true
	rig.render(sim,0)
	assert(rig.scans==1 and _has(rig,powered))
	sim.structures[powered]["powered"] = false
	rig.render(sim,0)
	assert(rig.scans==1 and not _has(rig,powered))
	sim.revealed[molten] = true
	rig.render(sim,1)
	assert(rig.scans==2 and _has(rig,molten))
	sim.revealed.erase(gem)
	rig.render(sim,2)
	assert(rig.scans==3 and not _has(rig,gem))
	sim.fog_enabled = false
	rig.render(sim,2)
	assert(rig.scans==4 and _has(rig,gem))
	rig.set_quality("low")
	rig.render(sim,2)
	assert(rig.scans==5)
	rig.render(TestMine.new(),2)
	assert(rig.scans==6 and not _has(rig,molten))
	# Existing unversioned callers must still see mutations immediately.
	rig.render(sim)
	sim.cells.erase(molten)
	rig.render(sim)
	assert(rig.scans==8 and not _has(rig,molten))
	var begin := Time.get_ticks_usec()
	for i in 200: rig.render(sim,2)
	var cached := Time.get_ticks_usec()-begin
	begin=Time.get_ticks_usec()
	for i in 200: rig.render(sim)
	var uncached := Time.get_ticks_usec()-begin
	print("MINE_LIGHTING_CACHE_OK cached ",cached," us vs ",uncached," us unversioned over 200 frames")
	quit()

func _has(rig: CountedRig, pos: Vector2i) -> bool:
	for lamp in rig._spill:
		if lamp.visible and Vector2i(roundi(lamp.position.x),roundi(lamp.position.z))==pos:
			return true
	return false
