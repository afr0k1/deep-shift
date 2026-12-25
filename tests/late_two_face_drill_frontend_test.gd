extends "res://tests/support/screen_player.gd"
const Save=preload("res://game/mission_save.gd")
const Sim=preload("res://game/mine_sim.gd")
var face:=Vector2i.ZERO
var effects:Array=[]
func focus_tile(c:Vector2i):g.world.focus_cell(c,8.0);g.world.render(g.sim,0.)
func move_miner(i:int,c:Vector2i):
	key(KEY_1);g.world.miner_pressed.emit(i);g.world.ground_command.emit(c)
	clock_until("real miner walks to independent face "+str(c),func():return g.sim.workers[i].state=="idle" and g.sim.workers[i].cell==c,70.)
func shift_wall():
	var at:=screen_cell(face)
	for n in 12:
		if at.is_finite():break
		key(KEY_Q);g.world.render(g.sim,0.);at=screen_cell(face)
	assert(at.is_finite())
	var motion:=InputEventMouseMotion.new();motion.position=at;root.push_input(motion,true)
	for pressed in [true,false]:
		var click:=InputEventMouseButton.new()
		click.position=at;click.button_index=MOUSE_BUTTON_LEFT;click.shift_pressed=true;click.pressed=pressed
		root.push_input(click,true)
func active_faces()->Array:
	return g.sim.workers.filter(func(w):return w.target==face and w.state=="digging" and w.path.is_empty() and w.stun<=0.)
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	var m23:bool="m23" in args
	face=Vector2i(10,15) if m23 else Vector2i(10,12)
	var first:=Vector2i(10,6) if m23 else Vector2i(10,7)
	if "read" in args or "cancel" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id==("m23" if m23 else "m13") and g.sim.assisted_drill_work.has(face) and active_faces().size()==2)
		assert(g.hud._tools["dig"][0].tooltip_text.contains("Shift+ЛКМ"))
		focus_tile(face)
		if "cancel" in args:
			cell(face,KEY_1);g._process(0.)
			assert(not g.sim.queued.has(face) and not g.sim.assisted_drill_work.has(face) and g.sim.workers.all(func(w):return w.target!=face))
			cell(face,KEY_1)
			clock_until("ordinary solo active again",func():return active_faces().size()==1,8.)
			var w:Dictionary=active_faces()[0]
			var prev:float=w.progress;var t:int=g.sim.elapsed_ticks
			for n in 30:g._process(1./30.)
			assert(active_faces().size()==1 and absf(w.progress-prev-float(g.sim.elapsed_ticks-t)*Sim.STEP/g.sim._dig_duration(w))<.001 and g.sim.cells[face]=="wall")
			print("LATE_DRILL_CANCEL_SOLO_OK ",g.current_id," existing solo rate unchanged after whole order cancelled")
			quit();return
		var previous:float=g.sim.assisted_drill_work[face]
		g.sim.excavation_sound.connect(func(c,p):if p==face:effects.append(c))
		clock_until("cold actual shared wall completes once",func():return g.sim.cells[face]=="floor",15.)
		assert(effects==["dig"] and not g.sim.assisted_drill_work.has(face) and not g.sim.queued.has(face) and g.sim.workers.all(func(w):return w.target!=face))
		print("LATE_DRILL_COLD_OK ",g.current_id," restored ratio=",previous," actual single cut")
		quit();return
	g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame;await launch_row(22 if m23 else 12);g.set_process(false);g._process(0.)
	assert(g.current_id==("m23" if m23 else "m13") and g.sim.cells[face]=="wall")
	if g.sim.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
	g.hud.select_mode("power_station");g.world.tile_pressed.emit(Vector2i(2,8));g.hud.select_mode("energy_fence");g.world.tile_pressed.emit(Vector2i(2,9));g._process(0.)
	focus_tile(first);cell(first,KEY_1)
	clock_until("ordinary first divider opens",func():return g.sim.cells[first]=="floor",45.)
	assert(g.sim.revealed.has(face+Vector2i.LEFT) and g.sim.revealed.has(face+Vector2i.RIGHT) and g.sim.cells[face]=="wall")
	move_miner(0,face+Vector2i.LEFT);move_miner(1,face+Vector2i.RIGHT)
	focus_tile(face);cell(face,KEY_1)
	clock_until("real first hand driller active",func():return active_faces().size()==1,8.)
	assert(g.sim.workers[0].cell==face+Vector2i.LEFT and g.sim.workers[1].cell==face+Vector2i.RIGHT)
	if "baseline" in args:
		assert(not g.sim.can_assign_drill_helper(face) and not g.hud._tools["dig"][0].tooltip_text.contains("Shift+ЛКМ"))
		shift_wall();g._process(0.)
		assert(not g.sim.assisted_drill_work.has(face) and not g.sim.queued.has(face))
		print("LATE_DRILL_BASELINE_DISABLED ",g.current_id," actual opposite faces and active driller, Shift cancels instead of assisting")
		quit();return
	assert(g.sim.can_assign_drill_helper(face) and g.hud._tools["dig"][0].tooltip_text.contains("Shift+ЛКМ") and g.sim.may_try_drill_helper(face))
	var hint_point:=screen_cell(face)
	assert(hint_point.is_finite())
	var motion:=InputEventMouseMotion.new();motion.position=hint_point;root.push_input(motion,true)
	g.world.render(g.sim,0.);await process_frame
	assert(g.world._field_tip.visible and g.world._field_tip.text.contains("Shift+ЛКМ"))
	shift_wall();g._process(0.)
	assert(g.sim.assisted_drill_work.has(face) and g.sim.queued.has(face))
	clock_until("real two miners simultaneously drill opposite faces",func():return active_faces().size()==2,8.)
	var workers:=active_faces()
	assert(workers.map(func(w):return w.cell).has(face+Vector2i.LEFT) and workers.map(func(w):return w.cell).has(face+Vector2i.RIGHT))
	var prior:float=g.sim.assisted_drill_work[face];var ticks:int=g.sim.elapsed_ticks
	for n in 30:g._process(1./30.)
	var expected:float=float(g.sim.elapsed_ticks-ticks)*Sim.STEP*(1./g.sim._dig_duration(workers[0])+1./g.sim._dig_duration(workers[1]))
	assert(is_equal_approx(g.sim.assisted_drill_work[face]-prior,expected) and g.sim.assisted_drill_work[face]<1.)
	shift_wall();g._process(0.)
	assert(g.sim.queued.has(face) and active_faces().size()==2)
	key(KEY_F5);assert(Save.read_slot().state.assisted_drill_work.has(face))
	print("LATE_DRILL_TWO_FACE_SAVED ",g.current_id," physical positions=",workers.map(func(w):return w.cell)," common real increment=",expected," ratio=",g.sim.assisted_drill_work[face])
	quit()
