extends "res://tests/m18_stud_refinery_frontend_test.gd"
const AIR18:=Vector2i(1,6)
const GAP18:=Vector2i(2,8)
var current_receipts:Array=[]
func confirm(b:Button):
	var d:Window=g._evacuation_dialog
	input_click(Vector2(d.position)+b.get_global_transform_with_canvas()*(b.size/2.));await process_frame;await process_frame;g._process(0.)
func inspect18(p:Vector2i):
	order(p,Vector2i.UP,"dig");await process_frame;g._process(0.);assert(g._selected_structure==p,str([p,g._selected_structure]))
func auto18(on:bool):
	if g.sim.auto_collect==on:return
	if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
	assert(g.hud._auto_button.is_visible_in_tree());input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame
	assert(g.sim.auto_collect==on)
func cast_block():
	var s=g.sim;var before:int=s.studs
	await inspect18(FIRST);assert(g.hud._refinery_action.is_visible_in_tree() and not g.hud._refinery_action.disabled)
	input_click(g.hud._refinery_action.get_global_rect().get_center());await process_frame
	clock_until("real refinery processing",func():return s.workers.any(func(w):return w.target==FIRST and w.state=="refinery_processing"),90.)
	await inspect18(FIRST);assert(g.hud._return_action.is_visible_in_tree() and g.hud._return_action.disabled and not s.building_return_error(FIRST).is_empty())
	clock_until("actual building stud deposited",func():return s.studs==before+1,60.)
func go():
	await setup()
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(17,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;assert(g.current_id=="m18")
	if "fresh" in a:
		assert(s.field_building_return())
		order(GAP18,Vector2i.UP,"dig");clock_until("real cleared energy gap",func():return s.cells[GAP18]=="floor",40.)
		order(GAP18,Vector2i.UP,"road");assert(s.structures[AIR18].powered)
		await inspect18(AIR18);assert(s.building_return_value(AIR18)==Vector2i.ZERO and not g.hud._return_action.is_visible_in_tree())
		var ore_before:int=s.ore
		for c in [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2),Vector2i(3,4),Vector2i(5,4),Vector2i(7,4)]:order(c,Vector2i.UP,"dig")
		clock_until("real raw refinery budget",func():return s.ore>=30 and s.crystals>=8,120.)
		order(AIR18,Vector2i.UP,"upgrade")
		var bank:Vector2i=Vector2i(s.ore,s.crystals)
		order(FIRST,Vector2i.UP)
		assert(s.structures.has(FIRST) and s.structures[FIRST].powered and s.building_return_value(FIRST)==Vector2i(20,3))
		assert(Vector2i(s.ore,s.crystals)==bank-Vector2i(20,3))
		# Complete initial ore collection and further actual nearby ore seams.
		for c in [Vector2i(5,6),Vector2i(7,6),Vector2i(7,8),Vector2i(8,8),Vector2i(1,3)]:
			if s.revealed.has(c) and s.cells.get(c)=="ore":order(c,Vector2i.UP,"dig")
		clock_until("twenty raw ore for four casts",func():return s.ore>=20,100.)
		for n in 4:await cast_block()
		assert(s.studs==4)
		await auto18(false)
		var where:=choose_anchor();assert(where.size()==2)
		var second:Vector2i=where[0];var direction:Vector2i=where[1]
		var bank2:Vector2i=Vector2i(s.ore,s.crystals)
		order(second,direction)
		# A raw-ore bank >=20 would select raw recipe. Four presses consumed
		# it; only the actual reusable blocks pay this distinct factory.
		assert(s.construction_sites.has(second) and s.construction_sites[second].studs==4)
		clock_until("fully built block-funded second refinery",func():return s.structures.get(second,{}).get("powered",false),100.)
		await inspect18(second);assert(s.building_return_value(second)==Vector2i.ZERO and not g.hud._return_action.is_visible_in_tree())
		assert(s.crystals==bank2.y-3 and s.studs==0)
		clock_until("workers free before return",func():return s.workers.all(func(w):return w.state=="idle"),70.)
		await inspect18(FIRST);assert(g.hud._return_action.visible and not g.hud._return_action.disabled,s.building_return_error(FIRST))
		var before:Array=[s.ore,s.crystals,s.delivered_crystals,s.expedition_ore_delivered(),s.expedition_buildings_completed(),s.elapsed_ticks]
		input_click(g.hud._return_action.get_global_rect().get_center());await process_frame
		assert(g._evacuation_dialog.visible);await confirm(g._evacuation_dialog.get_cancel_button());assert(s.structures.has(FIRST) and not s.piles.has(FIRST))
		input_click(g.hud._return_action.get_global_rect().get_center());await process_frame;await confirm(g._evacuation_dialog.get_ok_button())
		assert(not s.structures.has(FIRST) and s.piles[FIRST]=={"ore":20,"crystal":3,"return_crystal":3})
		assert(before==[s.ore,s.crystals,s.delivered_crystals,s.expedition_ore_delivered(),s.expedition_buildings_completed(),s.elapsed_ticks])
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.piles[FIRST].ore==20 and slot.state.expedition_economy_history.return_piles[FIRST]==20)
		print("M18_RAW_REFINERY_RETURN_F5_OK paid20+3, busy rejected; other stud-paid refinery retained, initial support never returnable; stock=",before," returned pile=",s.piles[FIRST]);quit();return
	assert("finish" in a and not s.structures.has(FIRST) and s.piles[FIRST].ore==20 and s.piles[FIRST].return_crystal==3)
	assert(not s.auto_collect)
	var before:=[s.ore,s.crystals,s.delivered_crystals,s.expedition_ore_delivered(),s.expedition_buildings_completed()]
	order(FIRST,Vector2i.UP,"collect")
	clock_until("all returned ore and crystals carried physically to bank",func():return s.ore==before[0]+20 and s.crystals==before[1]+3,160.)
	assert(s.delivered_crystals==before[2] and s.expedition_ore_delivered()==before[3] and not s.piles.has(FIRST))
	print("M18_RETURNED_REFINERY_RECEIPT_OK stock=",before," -> ",[s.ore,s.crystals,s.delivered_crystals,s.expedition_ore_delivered()])
	# Re-erect an ore-paid factory on its released footprint with the actual
	# recovered materials; construction count is cumulative and increments.
	order(FIRST,Vector2i.UP);assert(s.structures.has(FIRST) and s.structures[FIRST].powered and s.building_return_value(FIRST)==Vector2i(20,3))
	assert(s.ore==before[0] and s.crystals==before[1] and s.expedition_buildings_completed()==before[4]+1)
	await auto18(true)
	for gate in [Vector2i(10,7),Vector2i(21,12)]:
		survey_toward(gate);order(gate,Vector2i.UP,"dig");clock_until("actual gallery opening",func():return s.cells[gate] in ["floor","rubble"],65.)
	for wave in 155:
		if s.finished or s.failed:break
		var jobs:Array=s.revealed.keys().filter(func(v):return s.cells.get(v)=="crystal" and not s.queued.has(v) and s._route(s.base,v,true)!=null)
		jobs.sort_custom(func(x,y):return x.distance_squared_to(s.base)<y.distance_squared_to(s.base))
		for tile in jobs.slice(0,maxi(0,10-s.queued.size())):order(tile,Vector2i.UP,"dig")
		for step in 110:
			if s.finished or s.failed:break
			g._process(1./30.);frame+=1
	assert(s.finished and not s.failed and s.crystals==35 and g.hud._victory.visible and s.structures[AIR18].powered)
	print("M18_PAID_REFINERY_RETURN_WIN_OK stock=",s.crystals," mined=",s.delivered_crystals," ore_receipts=",s.expedition_ore_delivered()," builds=",s.expedition_buildings_completed());quit()
