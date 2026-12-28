extends "res://tests/m06_reinforcement_frontend_test.gd"
const NORTH:=Vector2i(7,2)
const SOUTH:=Vector2i(7,4)

func train():
	var s=g.sim
	cell(s.base,KEY_1);await process_frame
	var b:Button=g.hud._explosives_action
	assert(b.visible and not b.disabled)
	var n:int=s.workers.filter(func(w):return w.get("explosives_expert",false)).size()
	input_click(b.get_global_rect().get_center());await process_frame
	clock_until("actual explosive specialist course",func():return s.workers.filter(func(w):return w.get("explosives_expert",false)).size()==n+1,60.)

func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	if "fresh" in args:await launch_row(5,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	var s=g.sim
	assert(g.current_id=="m06" and s.resource_priority.get("depot_quarry_kit",false) and not s.finished and not s.recovered_vehicle)
	if "fresh" in args:
		assert(not s.revealed.has(RIG))
		cell(WEAK,KEY_1)
		clock_until("real ordinary entrance breach",func():return s.revealed.has(HARD),70.)
		clock_until("actual first mineral stock and idle crew",func():return s.ore==20 and s.crystals==2 and s.workers.all(func(w):return w.state=="idle"),150.)
		cell(s.base,KEY_7)
		await train()
		assert(s.ore==15 and s.crystals==2 and s.blast_count==0 and s.revealed.has(HARD) and not s.revealed.has(RIG))
		for p in [NORTH,SOUTH]:assert(s.revealed.has(p) and s.cells[p]==("solid_rock" if "old" in args else "hard_rock"))
		key(KEY_F5)
		var slot:=Save.read_slot()
		assert(slot.state.cells==s.cells and slot.state.workers==s.workers)
		if not "old" in args:
			for fault in ["marker","side_solid","premature_open","frame"]:
				var bad:=slot.duplicate(true)
				match fault:
					"marker":bad.state.resource_priority.erase("three_quarry_faces")
					"side_solid":bad.state.cells[NORTH]="solid_rock"
					"premature_open":bad.state.cells[SOUTH]="floor"
					"frame":bad.state.cells[Vector2i(7,1)]="floor"
				assert(Save._prepare(bad).is_empty(),fault)
			assert(Save.read_slot().state.cells==s.cells)
			print("M06_THREE_FACES_BAD_SLOT_CASES_OK four rejected copies")
		print("M06_THREE_FACES_PREWORK_F5 t=",s.elapsed_ticks," faces=",s.cells[NORTH],"/",s.cells[HARD],"/",s.cells[SOUTH]," stock=",s.ore,"/",s.crystals)
		quit();return
	assert(s.workers.any(func(w):return w.get("explosives_expert",false)))
	if not ("recover" in args or "finish" in args):assert(s.blast_count==0 and not s.revealed.has(RIG))
	if "old" in args:
		key(KEY_F4);assert(g.pause_menu.reading_brief and not g.pause_menu._brief_text.text.contains("достаточно одного прохода"));key(KEY_F4)
		for p in [NORTH,SOUTH]:
			assert(s.cells[p]=="solid_rock" and s.revealed.has(p))
			cell(p,KEY_9)
			assert(not s.queued.has(p) and s.blast_count==0 and not s.workers.any(func(w):return w.target==p and w.state in ["collect_quarry_kit","carry_quarry_kit","blasting"]))
		cell(HARD,KEY_9)
		assert(s.queued.has(HARD) and s.cells[HARD]=="hard_rock" and s.blast_count==0 and not s.revealed.has(RIG))
		print("M06_THREE_FACES_OLD_COLD_OK no side orders, central actual order, no discovery")
		quit();return
	assert(s.resource_priority.get("three_quarry_faces",false))
	var selected:=NORTH if "north" in args else SOUTH
	var opposite:=SOUTH if selected==NORTH else NORTH
	if "order" in args:
		assert(s.cells[NORTH]=="hard_rock" and s.cells[HARD]=="hard_rock" and s.cells[SOUTH]=="hard_rock")
		assert(g.hud._objective.text.contains("любую из трёх"),g.hud._objective.text)
		key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("достаточно одного прохода"));key(KEY_F4)
		cell(selected,KEY_9);assert(g._recovery_objective_hint().contains("Заряд назначен"));g._process(0.)
		assert(s.queued.has(selected) and not s.queued.has(HARD) and not s.queued.has(opposite) and g.hud._objective.text.contains("Заряд назначен"),g.hud._objective.text)
		clock_until("real specialist collects own kit and walks to side face",func():return s.workers.any(func(w):return w.target==selected and w.state=="carry_quarry_kit" and w.cargo=="quarry_kit" and w.pos!=Vector2(s.base)),30.)
		var i:int=s.workers.find_custom(func(w):return w.target==selected and w.state=="carry_quarry_kit")
		assert(i>=0 and s.workers[i].get("explosives_expert",false) and s.workers[i].path.back().distance_squared_to(selected)==1 and s.blast_count==0)
		assert(g.hud._objective.text.contains("несёт комплект") and not s.revealed.has(RIG),g.hud._objective.text)
		key(KEY_F5);assert(Save.read_slot().state.workers[i].cargo=="quarry_kit")
		print("M06_THREE_FACES_SIDE_KIT_F5 selected=",selected," specialist=",i," hint=",g.hud._objective.text)
	elif "recover" in args:
		assert(s.workers.any(func(w):return w.target==selected and w.state=="carry_quarry_kit" and w.cargo=="quarry_kit"))
		clock_until("single alternate face opens real route",func():return s.blast_count==1 and s.revealed.has(RIG),60.)
		assert(s.cells[selected] in ["floor","rubble"] and s.cells[HARD]=="hard_rock" and s.cells[opposite]=="hard_rock" and not s.finished and not s.recovered_vehicle)
		cell(SUPPORT,KEY_5)
		clock_until("paid support built through actual delivery",func():return s.structures.get(SUPPORT,{}).get("powered",false),85.)
		cell(SUPPORT,KEY_1);await process_frame
		clock_until("real driver course accessible",func():return g.hud._transport_action.visible and not g.hud._transport_action.disabled,80.)
		input_click(g.hud._transport_action.get_global_rect().get_center());await process_frame
		clock_until("trained driver physically boards objective vehicle",func():return s.workers.any(func(w):return w.state=="recovery_return" and w.get("driver",false) and w.get("recovery_rig",false)),90.)
		assert(not s.finished and not s.recovered_vehicle and s.blast_count==1 and s.cells[HARD]=="hard_rock" and s.cells[opposite]=="hard_rock")
		key(KEY_F5);print("M06_THREE_FACES_DRIVER_F5 selected=",selected," central and opposite untouched")
	elif "finish" in args:
		assert(s.blast_count==1 and s.cells[HARD]=="hard_rock" and s.cells[opposite]=="hard_rock" and s.workers.any(func(w):return w.state=="recovery_return"))
		clock_until("driver brings actual Small Digger home after cold Continue",func():return s.finished and s.recovered_vehicle,60.)
		assert(s.blast_count==1 and s.cells[HARD]=="hard_rock" and s.cells[opposite]=="hard_rock" and s.workers.any(func(w):return w.get("recovery_rig",false) and w.get("driver",false) and w.cell==s.base))
		print("M06_THREE_FACES_REAL_WIN chosen=",selected," one face, actual Small Digger at HQ")
	elif "two" in args:
		await train()
		assert(s.workers.filter(func(w):return w.get("explosives_expert",false)).size()==2)
		cell(NORTH,KEY_9);cell(SOUTH,KEY_9)
		assert(s.queued.has(NORTH) and s.queued.has(SOUTH) and not s.queued.has(HARD))
		clock_until("two distinct specialists carry two independent real kits",func():return s.workers.filter(func(w):return w.state=="carry_quarry_kit" and w.cargo=="quarry_kit").size()==2,20.)
		var n:int=s.workers.find_custom(func(w):return w.target==NORTH and w.cargo=="quarry_kit")
		var j:int=s.workers.find_custom(func(w):return w.target==SOUTH and w.cargo=="quarry_kit")
		assert(n>=0 and j>=0 and n!=j and s.blast_count==0)
		cell(NORTH,KEY_9)
		assert(not s.queued.has(NORTH) and s.queued.has(SOUTH) and s.workers[n].state=="return_quarry_kit" and s.workers[j].state=="carry_quarry_kit")
		clock_until("one kit returned while independent alternate job opens",func():return s.blast_count==1 and s.workers[n].cargo=="" and s.revealed.has(RIG),60.)
		assert(s.cells[NORTH]=="hard_rock" and s.cells[HARD]=="hard_rock" and s.cells[SOUTH] in ["floor","rubble"] and not s.finished)
		key(KEY_F5)
		print("M06_THREE_FACES_TWO_REAL_OK two qualified kits, cancel only north, south opens, actual rig found")
	else:assert(false,"required mode")
	g.queue_free();await process_frame;await process_frame;quit()
