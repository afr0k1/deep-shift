extends SceneTree
## Actual Frozen Frenzy: a rockfall creates ice rubble; the player walks over it.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
func _initialize() -> void: call_deferred("_test")
func _test() -> void:
	var game := Game.instantiate(); root.add_child(game)
	game.completed=Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m09");game.set_process(false)
	var end:=Vector2i(7,13)
	game.world.focus_cell(end,5.2,.6)
	var contacts:Array=[]
	game.world.miner_footfall.connect(func(cell,material):contacts.append([cell,material]))
	for tick in 200:
		_advance(game)
		if game.sim.cells.get(end)=="rubble":break
	assert(game.sim.cells[end]=="rubble" and game.sim.revealed.has(end) and contacts.is_empty())
	game.hud.select_mode("dig");game.world.miner_pressed.emit(0);game.world.ground_command.emit(end)
	for tick in 280:
		_advance(game)
		if game.sim.workers[0].cell==end and game.sim.workers[0].state=="idle":break
	assert(game.sim.workers[0].cell==end)
	assert(contacts.any(func(e):return e[1]=="frost") and contacts.any(func(e):return e==[end,"ice_rubble"]))
	assert(not contacts.any(func(e):return e[1] in ["rubble","ground"]))
	var n:=contacts.size()
	for tick in 12:game.world.render(game.sim,1./30.)
	assert(contacts.size()==n)
	print("M09_FROZEN_FOOTFALL_OK actual ",n," heel contacts: ",contacts)
	var path_cell:=Vector2i(3,12)
	game.hud.select_mode("road");game.world.tile_pressed.emit(path_cell)
	assert(game.sim.roads.get(path_cell,false),"Player must really construct the deck")
	game.hud.select_mode("dig");game.world.miner_pressed.emit(0);game.world.ground_command.emit(path_cell)
	contacts.clear()
	for i in 300:
		_advance(game)
		if game.sim.workers[0].cell==path_cell and game.sim.workers[0].state=="idle":break
	assert(contacts.has([end,"ice_rubble"]) and contacts.has([path_cell,"road"]))
	assert(contacts.has([game.sim.base,"ground"]), "the store slab is not generic snowy floor")
	print("M09_FROZEN_SURFACE_BOUNDARIES_OK: broken ice, cold floor, store and constructed power path")
	game.free();quit()
func _advance(game) -> void:
	game.sim.advance(1./30.);game._update_fog();game.world.render(game.sim,1./30.)
