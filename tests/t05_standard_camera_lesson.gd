extends "support/lesson_screen_player.gd"
func go():
	await launch_lesson(4)
	var store:Vector2i=g.sim.base
	var face:=Vector2i(4,2);var deposit:=Vector2i(5,2)
	assert(g.sim.structures[store].level==1)
	cell(face,KEY_9)
	assert(g.sim.cells[face]=="hard_rock" and not g.sim.blast_cells.has(face))
	cell(store,KEY_7)
	assert(g.sim.structures[store].level==2)
	cell(store,KEY_1);await press(g.hud._explosives_action)
	var learner:int=g.sim.workers.find_custom(func(w):return w.state=="training_explosives");assert(learner>=0)
	await checkpoint()
	clock_until("worker qualifies",func():return g.sim.workers[learner].get("explosives_expert",false),40.)
	await shot("t05-trained")
	cell(face,KEY_9);clock_until("actual opening",func():return g.sim.cells[face] in ["floor","rubble"],50.)
	assert(not g.sim.finished and g.sim.crystals==0)
	cell(deposit,KEY_1);clock_until("first delivered crystal",func():return g.sim.finished and g.sim.crystals==1,60.)
	await shot("t05-complete");print("T05_WINDOW_INPUT_OK one delivered, saved trainee");quit()
