extends "res://tests/m06_reinforcement_frontend_test.gd"
const OUT:=Vector2i(6,4)
func go():
	await setup();var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(5,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;assert(g.current_id=="m06")
	if "old" in a:
		assert(not s.resource_priority.has("depot_quarry_kit") and not s.workers.any(func(k):return k.cargo=="quarry_kit"));key(KEY_F5);assert(not Save.read_slot().state.resource_priority.has("depot_quarry_kit"));print("M06_QUARRY_HISTORIC_OK no retroactive package rule on real old M06");quit();return
	assert(s.resource_priority.get("depot_quarry_kit",false) and not s.finished and not s.recovered_vehicle)
	if "fresh" in a:
		assert(not s.revealed.has(HARD));s.action_at(HARD,"dynamite");assert(not s.queued.has(HARD))
		cell(WEAK,KEY_1);clock_until("ordinary passage and opaque hard gate",func():return s.revealed.has(HARD),70.)
		cell(HARD,KEY_9);assert(not s.queued.has(HARD) and s.blast_count==0)
		clock_until("real stock delivered then free crew",func():return s.ore==20 and s.crystals==2 and s.workers.all(func(k):return k.state=="idle"),150.)
		cell(s.base,KEY_7);cell(s.base,KEY_1);await process_frame
		input_click(g.hud._explosives_action.get_global_rect().get_center());clock_until("actual licensed course",func():return s.workers.any(func(k):return k.get("explosives_expert",false)),60.)
		var j:int=s.workers.find_custom(func(k):return k.get("explosives_expert",false));var w:Dictionary=s.workers[j]
		g.world.focus_cell(w.cell,8.,-.7);g.world.render(s,0.);assert(click_worker_pixel(j));g.world.ground_command.emit(OUT);clock_until("specialist waits away from old depot",func():return w.cell==OUT and w.state=="idle",35.)
		cell(HARD,KEY_9);clock_until("empty-handed specialist walks away from wall back to store",func():return w.state=="collect_quarry_kit" and w.pos!=Vector2(w.cell),15.)
		assert(w.path.back()==s.base and w.cargo=="" and w.target==HARD and s.cells[HARD]=="hard_rock" and not s.revealed.has(RIG))
		g.world.render(s,.01);assert(g.world.miners[j].get_node_or_null("QuarryKitParcel")==null and g.hud._objective.text.contains("на склад"))
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="m06" and slot.state.workers[j].state=="collect_quarry_kit")
		for issue in ["target","cargo","qualification","away","duplicate"]:
			var x:=slot.duplicate(true);var q:Dictionary=x.state.workers[j]
			match issue:
				"target":q.target=WEAK
				"cargo":q.cargo="quarry_kit"
				"qualification":q.erase("explosives_expert")
				"away":q.path=[OUT]
				"duplicate":x.state.workers[(j+1)%s.workers.size()]=q.duplicate(true)
			assert(Save._prepare(x).is_empty())
		print("M06_QUARRY_EMPTY_ROUTE_OK real specialist at far wall first walks empty-handed back to original store; no rig or completed wall");quit();return
	var j:int=s.workers.find_custom(func(k):return k.get("explosives_expert",false));assert(j>=0);var w:Dictionary=s.workers[j]
	if "two" in a:
		assert(w.state=="idle" and w.cell.distance_squared_to(s.base)>1 and not s.queued.has(HARD))
		cell(s.base,KEY_1);await process_frame
		assert(g.hud._explosives_action.is_visible_in_tree() and not g.hud._explosives_action.disabled);input_click(g.hud._explosives_action.get_global_rect().get_center())
		clock_until("second real specialist in store",func():return s.workers.filter(func(k):return k.get("explosives_expert",false)).size()==2,60.)
		var second:int=s.workers.find_custom(func(k):return k.get("explosives_expert",false) and not is_same(w,k));var b:Dictionary=s.workers[second]
		assert(b.state=="idle" and b.cell.distance_squared_to(s.base)<w.cell.distance_squared_to(s.base) and w.cell.distance_squared_to(HARD)<b.cell.distance_squared_to(HARD))
		cell(HARD,KEY_9);clock_until("store-side specialist claims only kit",func():return b.state=="carry_quarry_kit" and b.cargo=="quarry_kit",10.)
		assert(w.state=="idle" and s.workers.filter(func(k):return k.cargo=="quarry_kit").size()==1)
		key(KEY_F5);assert(Save.read_slot().state.workers[second].cargo=="quarry_kit")
		print("M06_QUARRY_TWO_SPECIALISTS_OK wall-side worker left free; licensed worker at source takes single reserved case");quit();return
	if "cancel_before" in a:
		assert(w.state=="collect_quarry_kit" and w.cargo=="");cell(HARD,KEY_9);clock_until("no quarry order while empty",func():return w.state=="idle",10.)
		assert(not s.queued.has(HARD) and w.cargo=="" and s.cells[HARD]=="hard_rock" and not s.revealed.has(RIG));key(KEY_F5)
		print("M06_QUARRY_CANCEL_BEFORE_OK no issued item, no opened wall or stranded job");quit();return
	if "pickup" in a:
		clock_until("item is genuinely issued at home",func():return w.state=="carry_quarry_kit",30.)
		assert(w.cell==s.base and w.pos==Vector2(s.base) and w.cargo=="quarry_kit" and w.path.back().distance_squared_to(HARD)==1)
		clock_until("specialist carries closed case on real route",func():return w.cell!=s.base and w.pos!=Vector2(w.cell),24.)
		g.world.render(s,.01);assert(g.world.miners[j].get_node("QuarryKitParcel").is_visible_in_tree() and s.blast_count==0 and s.cells[HARD]=="hard_rock" and s.ore==15 and s.crystals==2)
		key(KEY_F5);assert(Save.read_slot().state.workers[j].cargo=="quarry_kit");print("M06_QUARRY_ITEM_IN_TRANSIT_OK physical dispatch at Tool Store, actual carried visual at wall approach, no room revealed");quit();return
	if "cancel_loaded" in a:
		assert(w.state=="carry_quarry_kit" and w.cargo=="quarry_kit" and w.pos!=Vector2(w.cell));var oldpos:Vector2=w.pos
		cell(HARD,KEY_9);assert(w.state=="return_quarry_kit" and w.target==s.base and w.cargo=="quarry_kit" and w.pos==oldpos and w.path.back()==s.base and not s.queued.has(HARD))
		cell(HARD,KEY_9);assert(not s.queued.has(HARD) and s.blast_count==0 and not s.revealed.has(RIG));key(KEY_F5)
		assert(Save.read_slot().state.workers[j].state=="return_quarry_kit");print("M06_QUARRY_COLD_RETURN_OK cancel retains moving case and position until physical return, no instant second order");quit();return
	if "return" in a:
		assert(w.state=="return_quarry_kit");clock_until("unused kit returned",func():return w.state=="idle" and w.cell==s.base,30.)
		assert(w.cargo=="" and s.ore==15 and s.crystals==2 and s.cells[HARD]=="hard_rock")
		cell(HARD,KEY_9)
	if "finish" in a:
		assert(w.state=="recovery_return" or s.workers.any(func(k):return k.state=="recovery_return"));clock_until("authentic rig home after cold Continue",func():return s.finished and s.recovered_vehicle,60.)
		assert(s.blast_count==1 and s.workers.any(func(k):return k.get("driver",false) and k.get("recovery_rig",false) and k.cell==s.base));print("M06_QUARRY_AUTHENTIC_WIN_OK specialist visits warehouse once per assignment; true driver brought named objective vehicle home, not just sighted");quit();return
	clock_until("wall stage only at adjacent square",func():return w.state=="blasting",70.)
	assert(w.cell.distance_squared_to(HARD)==1 and w.cargo=="" and s.cells[HARD]=="hard_rock" and not s.revealed.has(RIG))
	clock_until("one quarry job opened actual route",func():return s.blast_count==1 and s.revealed.has(RIG),35.)
	assert(not s.recovered_vehicle and not s.finished and s.workers.all(func(k):return k.cargo!="quarry_kit"));cell(SUPPORT,KEY_5)
	clock_until("real support station",func():return s.structures.get(SUPPORT,{}).get("powered",false),85.);cell(SUPPORT,KEY_1);await process_frame
	clock_until("driver course available",func():return g.hud._transport_action.is_visible_in_tree() and not g.hud._transport_action.disabled,80.)
	input_click(g.hud._transport_action.get_global_rect().get_center());clock_until("actual driver in recovered machine",func():return s.workers.any(func(k):return k.state=="recovery_return" and k.get("driver",false)),80.)
	key(KEY_F5);assert(not Save.read_slot().state.recovered_vehicle);print("M06_QUARRY_DRIVER_PENDING_OK wall exactly once, actual training and boarding; save before rig returns");quit()
