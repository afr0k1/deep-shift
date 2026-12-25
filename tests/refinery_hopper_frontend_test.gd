extends "res://tests/building_dependencies_frontend_test.gd"
const Save=preload("res://game/mission_save.gd")
const GAP:=Vector2i(2,8)
const AIR:=Vector2i(1,6)
const REFINERY:=Vector2i(2,9)
func hopper()->Node3D:
	return g.world.buildings[REFINERY].node.get_node_or_null("ore_refinery/RefineryHopper")
func progress()->float:
	for w in g.sim.workers:
		if w.state=="refinery_processing" and w.target==REFINERY:return w.progress
	return -1.
func toggle():
	act("dig",REFINERY);await process_frame;assert(g.hud._power_action.visible and not g.hud._power_action.disabled)
	input_click(g.hud._power_action.get_global_rect().get_center());await process_frame;g._process(0.)
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m18" and not g.sim.structures[REFINERY].powered and progress()>.4 and progress()<.7 and hopper().rotation.x==0.)
		var stock:Array=[g.sim.ore,g.sim.studs];var saved:float=progress()
		for n in 30:g._process(1./30.)
		assert(progress()==saved and hopper().rotation.x==0. and [g.sim.ore,g.sim.studs]==stock)
		await toggle();assert(g.sim.structures[REFINERY].powered and absf(hopper().rotation.x+.12)<.00001)
		clock_until("actual cast finishes after power restoration",func():return g.sim.workers.any(func(w):return w.state=="refinery_output" and w.cargo=="stud"),15.)
		assert(hopper().rotation.x==0. and hopper().get_meta("casting_progress")==-1.)
		clock_until("one actual block delivered after cold Continue",func():return g.sim.studs==stock[1]+1,20.)
		assert(g.sim.ore==stock[0]);print("REFINERY_HOPPER_COLD_OK no extra debit, restored phase and one real block delivery")
		quit();return
	g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame;await launch_row(17);g.set_process(false);g._process(0.)
	act("dig",GAP);clock_until("actual debris cleared",func():return g.sim.cells[GAP]=="floor",35.)
	act("road",GAP);assert(g.sim.structures[AIR].powered)
	act("dig",Vector2i(5,8))
	for c in [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2),Vector2i(3,4),Vector2i(5,4)]:act("dig",c)
	clock_until("actual materials",func():return g.sim.ore>=30 and g.sim.crystals>=3,45.)
	act("upgrade",AIR)
	g.hud.select_mode("ore_refinery")
	for n in 4:
		if g._dock_facing==Vector2i.UP:break
		g.hud.dock_orientation_requested.emit()
	assert(g._dock_facing==Vector2i.UP)
	act("ore_refinery",REFINERY);g._process(0.);assert(g.sim.structures[REFINERY].powered)
	if "baseline" not in args:assert(is_instance_valid(hopper()) and hopper().rotation.x==0.)
	if g.sim.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
	for c in g.sim.queued.duplicate():act("dig",c)
	act("dig",REFINERY);await process_frame;assert(g.hud._refinery_action.visible and not g.hud._refinery_action.disabled)
	var initial:int=g.sim.ore;input_click(g.hud._refinery_action.get_global_rect().get_center());g._process(0.);assert(g.sim.ore==initial-5)
	clock_until("real ore on move",func():return g.sim.workers.any(func(w):return w.state=="refinery_input" and w.cargo=="ore"),30.)
	if "baseline" not in args:assert(hopper().rotation.x==0. and hopper().get_meta("casting_progress")==-1.)
	clock_until("actual full input starts casting",func():return progress()>.45,90.)
	assert(progress()<.6 and g.world._refinery_glows.has(REFINERY))
	if "baseline" in args:
		assert(hopper()==null);print("REFINERY_HOPPER_BASELINE actual active cast, glow only; gray hopper geometry merged in static model");quit();return
	var h:=hopper();assert(absf(h.rotation.x+.12)<.00001 and absf(h.get_meta("casting_progress")-progress())<.00001)
	var tick:int=g.sim.elapsed_ticks;var saved:float=progress();var stock:Array=[g.sim.ore,g.sim.studs]
	key(KEY_ESCAPE);g._process(.5);g._process(.5);assert(g.sim.elapsed_ticks==tick and progress()==saved and absf(h.rotation.x+.12)<.00001)
	key(KEY_ESCAPE);g._process(0.);await toggle()
	assert(not g.sim.structures[REFINERY].powered and progress()==saved and hopper().rotation.x==0. and not g.world._refinery_glows.has(REFINERY))
	for n in 30:g._process(1./30.)
	assert(progress()==saved and [g.sim.ore,g.sim.studs]==stock)
	key(KEY_F5);assert(Save.read_slot().state.workers.any(func(w):return w.state=="refinery_processing" and w.progress==saved))
	print("REFINERY_HOPPER_WRITE_OK actual carried ore, casting p=",saved," tilt -.12, pause exact, dark home and source stock intact")
	quit()
