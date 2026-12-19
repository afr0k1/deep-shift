extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func _initialize() -> void:
	var sim = Sim.new()
	var den := Vector2i(3,0)
	var data := {"rows":["BW...","....."],"goal":99,"ore":2,"crystals":10,
		"stock_slug_dens":[den],"stock_slug_seed":17,"stock_slug_cadence":1.0}
	sim.load_mission(data)
	sim.delivered_crystals = 50
	sim.advance(5.0)
	assert(sim.monsters.is_empty() and sim.stock_slug.rng == 17)
	sim.crystals = 11
	sim.advance(0.5)
	var remaining: float = sim.stock_slug.remaining
	sim.action_at(Vector2i(0,1),"power_station")
	assert(sim.crystals == 10)
	sim.advance(4.0)
	assert(sim.monsters.is_empty() and sim.stock_slug.remaining == remaining and sim.stock_slug.rng == 17)
	sim.crystals = 11
	sim.fog_enabled = true
	sim.advance(3.0)
	assert(sim.stock_slug.remaining == remaining)
	sim.revealed[den] = true
	sim.cells[den] = "lava"
	sim.advance(3.0)
	assert(sim.stock_slug.remaining == remaining)
	sim.cells[den] = "floor"
	var file := "user://stock_slug_test.rrs"
	assert(Save.write_slot("m-stock",sim,file) == OK)
	var resumed = Sim.new()
	assert(Save.restore(resumed,Save.read_slot(file)))
	for branch in [sim,resumed]:
		branch.advance(0.6)
		assert(branch.monsters.size() == 1 and branch.monsters[0].kind == "slug")
		assert(branch.stock_slug.rng == 820607 and branch.population_slug.is_empty())
	assert(Save.capture("m-stock",sim) == Save.capture("m-stock",resumed))
	data["oxygen_seconds"] = 20.0
	data.crystals = 11
	sim.load_mission(data)
	sim.fog_enabled = false
	sim.oxygen_remaining = 5.0
	sim.advance(2.0)
	assert(sim.monsters.is_empty() and sim.stock_slug.rng == 17)
	Save.delete_slot(file)
	print("PASS: stored thresholds, spend/fog/blocked-den pause, low air and deterministic restore")
	_migrate_v13_carrier()
	quit()

func _migrate_v13_carrier() -> void:
	var file := "res://tests/fixtures/pre_stock_slug_v13.rrs"
	var raw: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes(file).slice(Save.HEADER_BYTES))
	assert(raw.version == 13 and raw.state.workers[0].state == "carrier_stowed")
	var migrated := Save.read_slot(file)
	assert(migrated.version == Save.VERSION and migrated.state.stock_slug.is_empty())
	var sim = Sim.new()
	assert(Save.restore(sim,migrated))
	sim.advance(5.0)
	sim.request_carrier_unload(1,Vector2i(7,0))
	assert(sim.workers.size() == 2 and sim.workers[0].vehicle == "small_digger" and sim.workers[0].cell == Vector2i(7,0))
	print("PASS: authentic v13 loaded carrier migrates and unloads exactly once")
