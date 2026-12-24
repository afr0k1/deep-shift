extends SceneTree
const Game:=preload("res://game/main.tscn")
func _initialize():call_deferred("_test")
func _test():
	var game=Game.instantiate();root.add_child(game);await process_frame
	game.completed=["m01"];game.menu.mission_selected.emit("m02");game.set_process(false)
	assert(game._path_to_power_hint().contains("7 →"))
	# Purpose-built state matrix; the separate path_to_power_frontend_test drives
	# the real mission. Supply carriers are outbound and must not count as income.
	var s=game.sim;var w=s.workers[0];s.ore=0
	w.state="hauling";w.cargo="ore";w.cargo_units=["ore","ore","ore"]
	assert(game._path_to_power_shortage("2/5","ore",2).contains("Груз в пути: 3"))
	assert(not game._path_to_power_shortage("1/5","ore",5).contains("Груз в пути"))
	w.state="supply_deliver"
	assert(not game._path_to_power_shortage("2/5","ore",2).contains("Груз в пути"))
	w.state="collecting";w.cargo="";w.cargo_units=[];w.pile_kind="ore";s.ore=1
	assert(game._path_to_power_shortage("2/5","ore",2).contains("уже забирают"))
	w.state="idle";s.ore=0
	assert(game._path_to_power_shortage("2/5","ore",2).contains("G →"))
	assert(not game._path_to_power_shortage("5/5","crystal",2).contains("галерее"))
	print("M02_MATERIAL_ADVICE_OK: inbound units, outbound exclusion, reservations, revealed stock and no hidden gallery")
	quit()
