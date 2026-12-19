extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")
var signals := 0

func _initialize() -> void:
	var sim = Sim.new()
	var site := Vector2i(4,0)
	var plant := Vector2i(0,1)
	sim.load_mission({"rows":["BW....U", "......S", "SSSSSSM"],"goal":99,"ore":2,"crystals":2,"monster_delay":0.1})
	sim.action_at(plant,"power_station")
	sim.slug_drains[plant] = 15.0
	sim._update_power()
	sim.fog_enabled = true
	sim.revealed[site] = true
	assert(not sim.request_sonic_repellent(0,site))
	for cell in sim.cells:
		sim.revealed[cell] = true
	assert(sim.request_sonic_repellent(0,site) and sim.workers[0].state == "sonic_fetch")
	var file := "user://sonic_repellent_test.rrs"
	sim.advance(2.0)
	assert(sim.workers[0].state == "sonic_arming" and sim.workers[0].cell == site)
	assert(Save.write_slot("m-repellent",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	sim.sonic_repellent_activated.connect(func(cell): if cell == site: signals += 1)
	sim.advance(0.9)
	assert(signals == 1 and sim.monsters.size() == 2)
	var slug: Dictionary = sim.monsters.filter(func(m): return m.kind == "slug")[0]
	assert(slug.state == "retreating" and slug.has("sonic_retreat") and not slug.repelled)
	assert(sim.slug_drains[plant] > 0.0 and not sim.structures[plant].powered and sim.crystals == 1 and sim.monsters_repelled == 0)
	assert(Save.write_slot("m-repellent",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	sim.advance(3.0)
	slug = sim.monsters.filter(func(m): return m.kind == "slug")[0]
	assert(signals == 1 and slug.state == "roaming" and not slug.has("sonic_retreat"))
	assert(sim.monsters_repelled == 0 and not sim.structures[plant].powered)
	Save.delete_slot(file)
	print("PASS: physical repellent fetch/drop, exact active save, only temporary Slug retreat and grid unchanged")
	quit()
