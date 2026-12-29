extends "res://tests/campaign_playthrough.gd"
# Reuse actual finale route/actions up to the west stock checkpoint, without
# altering simulation state or injecting resources. Unlocking is a QA fixture.
func _test_game()->void:
	var game=GAME.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed=CAMPAIGN.PLAYABLE.keys()
	game.completed.erase("m25")
	_test_finale(game)

func _test_finale(game)->void:
	_start(game, "m25")
	if not _expect(game.sim.goal == 50 and game.sim.stored_crystal_goal and game.sim.monster_goal == 0
			and game.sim.monsters.size() == 3 and not game.sim.finished,
			"Rocky Horror uses current stock with three threats but no invented boss check"):
		return
	# Let one real raid reach the unattended caches before building an optional defense.
	game.hud.priority_requested.emit("toggle_auto_collect")
	var before_raid: int = game.sim.crystals + _m25_open_crystals(game)
	for step in range(1200):
		_ticks(game, 1)
		if game.sim.crystals + _m25_open_crystals(game) < before_raid:
			break
	if not _expect(game.sim.crystals + _m25_open_crystals(game) == before_raid - 1
			and game.sim.delivered_crystals == 0 and not game.sim.finished,
			"an actual Rock Monster raid reduces the recoverable budget before any defense or hauling"):
		return
	# A retreat window keeps the power chain behind the fence, rather
	# than constructing it beneath a monster already raiding the depot.
	_order(game, "power_station", Vector2i(3,9))
	if not _expect(_until(game,35.0,func():return game.sim.monsters.all(func(m):return m.cell.y<5 and m.pos.y<5.)), "the first real raid retreats north before the new defense is constructed"):return
	for cell in [Vector2i(4,8),Vector2i(4,7),Vector2i(4,6)]:
		_order(game, "road", cell)
	_order(game, "energy_fence", Vector2i(4,5))
	game.hud.priority_requested.emit("toggle_auto_collect")
	# Bank the safer western and middle material before the ground reserve
	# is exposed. Digging every face on both sides at once creates an
	# unattended buffet for the genuine eastern patrol.
	game.hud.priority_requested.emit("prioritize_haul")
	_order(game,"dig",Vector2i(11,14))
	if not _expect(_until(game,35.,func():return game.sim.cells[Vector2i(11,14)] in ["rubble","floor"]),"first open only the central southern corridor"):return
	for wave in 140:
		game._update_fog()
		var choices:Array=game.sim.revealed.keys().filter(func(p):return p.x<23 and game.sim.cells[p] in ["crystal","ore"] and not game.sim.queued.has(p) and game.sim._route(game.sim.base,p,true,false,false,true)!=null)
		choices.sort_custom(func(a,b):return a.distance_squared_to(game.sim.base)<b.distance_squared_to(game.sim.base))
		for p in choices.slice(0,maxi(0,7-game.sim.queued.size())):_order(game,"dig",p)
		_ticks(game,100)
		if game.sim.cells.keys().filter(func(p):return p.x<23 and game.sim.cells[p]=="crystal").is_empty() and game.sim.workers.all(func(w):return w.state=="idle") and game.sim.piles.keys().all(func(p):return p.x>=23):break
	if not _expect(not game.sim.resource_priority.get("finale_cavern_patrol",false) and game.sim.cells[Vector2i(23,7)]=="hard_rock" and game.sim.crystals>=40,"the western stock is real before the remaining cavern opens"):return
	print("M25_WESTERN_STOCK_SECURED ",[game.sim.elapsed_ticks,game.sim.crystals,game.sim.delivered_crystals,game.sim.ore])
	assert(game._save_current_mission() and not game._valid_slot().is_empty())
	print("M25_ACTIVE_PERF_SEED_READY t=",game.sim.elapsed_ticks," stock=",game.sim.crystals," crew=",game.sim.workers.size())
	quit()
