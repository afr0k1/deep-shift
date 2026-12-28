extends "res://tests/support/screen_player.gd"

const Save=preload("res://game/mission_save.gd")
const ENTRY:=Vector2i(4,4)
const EAST_GATE:=Vector2i(11,2)
const FAR_SEAM:=Vector2i(15,2)
const HIDDEN_SOUTH:=Vector2i(17,10)
const START_FLOOR:=Vector2i(3,5)
const EAST_FLOOR:=Vector2i(14,2)
var baseline:=0

func count(expected:int)->void:
	var actual:int=g.sim.expedition_areas_discovered()
	assert(actual==expected,"expected %s areas, got %s at tick %s"%[expected,actual,g.sim.elapsed_ticks])
	print("M01_AREA_HISTORY areas=",actual," t=",g.sim.elapsed_ticks)

func radar_probe()->void:
	var before:int=g.sim.expedition_areas_discovered()
	var known:Dictionary=g.sim.revealed.duplicate()
	var t:int=g.sim.elapsed_ticks
	key(KEY_M);g._process(0.)
	assert(g.radar.visible)
	assert(g.sim.revealed==known and g.sim.elapsed_ticks==t and g.sim.expedition_areas_discovered()==before)
	key(KEY_M);assert(not g.radar.visible)

func frame_at(p:Vector2i)->void:
	assert(g.sim.revealed.has(p))
	key(KEY_M);g._process(0.)
	var point:Vector2=g.radar.panel.get_global_rect().position+g.radar._map_point(Vector2(p))*g.radar.panel.scale
	assert(g.radar.panel.get_global_rect().has_point(point))
	input_click(point);key(KEY_M);g.world.render(g.sim,0.)

func move_person(i:int,dest:Vector2i)->void:
	frame_at(g.sim.workers[i].cell)
	assert(click_worker_pixel(i))
	frame_at(dest)
	var at:=screen_cell(dest)
	for j in 12:
		if at.is_finite():break
		key(KEY_Q);g.world.render(g.sim,0.);at=screen_cell(dest)
	assert(at.is_finite() and g._selected_miner==i)
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new();e.position=at;e.global_position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=pressed;root.push_input(e,true)
	assert(g.sim.workers[i].target==dest)
	clock_until("real repeat crossing to "+str(dest),func():return g.sim.workers[i].cell==dest and g.sim.workers[i].state=="idle",55.)

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var args:=OS.get_cmdline_user_args()
	if "fresh" in args:
		await launch_row(0,true);g.set_process(false);g._process(0.)
		assert(g.current_id=="m01" and not g.sim.revealed.has(g.sim.base) and not g.sim.revealed.has(FAR_SEAM))
		count(0);radar_probe()
		cell(ENTRY,KEY_1)
		clock_until("real first barrier reveals existing depot area",func():return g.sim.revealed.has(g.sim.base),40.)
		assert(g.sim.expedition_walls_opened()==1 and not g.sim.revealed.has(FAR_SEAM))
		count(1);radar_probe()
		cell(EAST_GATE,KEY_1)
		clock_until("actual partial drill in second barrier",func():return g.sim.workers.any(func(w):return w.target==EAST_GATE and w.state=="digging" and w.progress>.23),40.)
		assert(g.sim.cells[EAST_GATE]=="wall" and not g.sim.revealed.has(FAR_SEAM) and g.sim.expedition_walls_opened()==1)
		count(1)
		key(KEY_F5)
		var slot:=Save.read_slot();assert(slot.mission_id=="m01" and not slot.state.finished and slot.state.workers.any(func(w):return w.target==EAST_GATE and w.progress>.23))
		print("M01_AREA_HISTORY_PARTIAL_F5_OK first area only, partial second gate")
		quit();return
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	assert(g.current_id=="m01" and not g.sim.finished)
	if "finish" in args:
		assert(g.sim.cells[EAST_GATE]=="wall" and g.sim.queued.has(EAST_GATE) and not g.sim.revealed.has(FAR_SEAM))
		count(1);frame_at(EAST_GATE);cell(EAST_GATE,KEY_1)
		assert(not g.sim.queued.has(EAST_GATE) and not g.sim.revealed.has(FAR_SEAM));count(1)
		cell(EAST_GATE,KEY_1)
		clock_until("real second gallery opened after cold cancellation and renewed drilling",func():return g.sim.revealed.has(FAR_SEAM),50.)
		assert(g.sim.expedition_walls_opened()==2 and not g.sim.revealed.has(HIDDEN_SOUTH));count(2);radar_probe()
		clock_until("crew free for repeat passage",func():return g.sim.workers.all(func(w):return w.state=="idle"),20.)
		move_person(0,EAST_FLOOR);count(2)
		move_person(0,START_FLOOR);count(2)
		key(KEY_F5);assert(Save.read_slot().state.cells[EAST_GATE]=="floor")
		print("M01_AREA_HISTORY_TWO_GALLERIES_F5_OK cold cancellation, two real areas, crossed twice without extra credit")
		quit();return
	assert("win" in args and g.sim.revealed.has(FAR_SEAM) and not g.sim.revealed.has(HIDDEN_SOUTH))
	count(2);radar_probe()
	for c in [Vector2i(4,7),Vector2i(3,2),Vector2i(8,3),Vector2i(7,2),Vector2i(7,6)]:
		frame_at(c);cell(c,KEY_1)
	clock_until("three delivered near crystals",func():return g.sim.crystals==3 and g.sim.queued.is_empty(),150.)
	count(2)
	for c in [FAR_SEAM,Vector2i(18,3)]:
		frame_at(c);cell(c,KEY_1)
	clock_until("actual five crystal win",func():return g.sim.finished,150.)
	assert(g.sim.crystals==5 and not g.sim.revealed.has(HIDDEN_SOUTH));count(2)
	button_ledger()
	await process_frame
	assert(g.hud._ledger.visible and g.hud._ledger.text.contains("Новых сухих областей: 2"))
	print("M01_AREA_HISTORY_ACTUAL_WIN_OK ",g.hud._ledger.text)
	quit()

func button_ledger()->void:
	assert(g.hud._ledger_button.is_visible_in_tree())
	input_click(g.hud._ledger_button.get_global_rect().get_center())
