extends "support/screen_player.gd"
# All gameplay changes go through the ordinary mouse, keyboard and campaign UI.
const HARD=Vector2i(23,4)
func click_tile(c:Vector2i,k:Key):
	for i in 120:
		var v:Vector2=g.world.cam.unproject_position(Vector3(c.x,.5,c.y))
		if Rect2(330,120,570,360).has_point(v):break
		if v.x<330:key(KEY_LEFT)
		elif v.x>900:key(KEY_RIGHT)
		elif v.y<120:key(KEY_UP)
		else:key(KEY_DOWN)
		g.world.render(g.sim,0.)
	cell(c,k)
func ready(phase:String,action:Callable,seconds:float=300.):
	# Plain wait, no AI/clock/world edits; batched at the game's fixed-tick boundary.
	for i in ceili(seconds*10):
		if action.call():break
		g._process(.1);frame+=3
	print("M10 ",phase," ",action.call()," t=",frame/30.," stock=",g.sim.crystals," ore=",g.sim.ore," status=",g.sim.message)
	assert(action.call(),phase)
func go():
	if FileAccess.file_exists(preload("res://game/mission_save.gd").SLOT) and not "--earned-profile" in OS.get_cmdline_user_args():
		push_error("Use an isolated, earned campaign.cfg without an active save slot.");quit(1);return
	root.size=Vector2i(1280,720)
	captures=DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().is_empty()
	g=Game.instantiate();root.add_child(g);await process_frame
	assert(Campaign.entry("m10",g.completed).unlocked and not g.completed.is_empty())
	await launch_row(9);assert(g.current_id=="m10");g.set_process(false);g._process(0.)
	assert(g.sim.workers.all(func(w):return w.belt_level==0 and w.tools==["drill"]))
	var store:Vector2i=g.sim.base
	click_tile(Vector2i(4,9),KEY_2);assert(g.sim.ore==0 and g.sim.roads.has(Vector2i(4,9)))
	for c in [Vector2i(8,7),Vector2i(13,8),Vector2i(17,5)]:
		click_tile(c,KEY_1);ready("north gate "+str(c),func():return g.sim.cells[c] in ["floor","rubble"])
	assert(g.sim.cells[Vector2i(4,9)]=="lava" and not g.sim.recovered_hq)
	click_tile(HARD,KEY_9);assert(not g.sim.blast_cells.has(HARD))
	for c in [Vector2i(2,4),Vector2i(4,4),Vector2i(11,6),Vector2i(19,6),Vector2i(20,6)]:click_tile(c,KEY_1)
	ready("five ore",func():return g.sim.ore==5)
	click_tile(store,KEY_7);assert(g.sim.structures[store].level==2)
	click_tile(store,KEY_1);assert(g.hud._explosives_action.is_visible_in_tree() and not g.hud._explosives_action.disabled)
	input_click(g.hud._explosives_action.get_global_rect().get_center())
	ready("trained specialist",func():return g.sim.workers.any(func(w):return w.get("explosives_expert",false)))
	key(KEY_F5);key(KEY_ESCAPE);assert(g.pause_menu.visible);await process_frame
	for b in g.pause_menu._buttons:
		if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
	await process_frame;assert(g.menu.visible);input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
	assert(g.current_id=="m10" and g.sim.workers.any(func(w):return w.get("explosives_expert",false)))
	g._process(.05);g.world.render(g.sim,0.);await process_frame
	click_tile(HARD,KEY_9);ready("abandoned headquarters revealed",func():return g.sim.revealed.has(g.sim.hq_cell))
	assert(not g.sim.recovered_hq and not g.sim.finished and "Дойдите" in g.hud._objective.text)
	await shot("00-sighted")
	ready("actual raider arrived",func():return g.sim.recovered_hq)
	assert("Накопите" in g.hud._objective.text)
	assert(g.sim.blast_count==1 and not g.sim.finished and g.sim.cells[Vector2i(23,13)]=="wall")
	await shot("01-recovered")
	var veins:Array=[]
	for c in g.sim.revealed:
		if g.sim.cells[c]=="crystal":veins.append(c)
	for c in veins:click_tile(c,KEY_1)
	ready("both goals, win",func():return g.sim.finished,900.)
	assert(not g.sim.failed and g.sim.crystals==15 and g.sim.rescued==0 and g.sim.cells[Vector2i(17,13)]=="wall")
	await shot("02-result")
	print("M10_SCREEN_OK: earned campaign unlock, genuine lava/road, transfer of five ore, actual training click, Continue, hard shortcut, HQ+15 stored")
	quit()
