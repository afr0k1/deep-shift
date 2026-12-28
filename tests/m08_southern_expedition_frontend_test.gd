extends "res://tests/m08_store_backup_frontend_test.gd"
# Actual southern approach, with an ordinary drill route remaining optional.
func go():
	await setup();var a:=OS.get_cmdline_user_args()
	if "before" in a:
		await launch_row(7,true);g.set_process(false);g._process(0.);var s=g.sim
		assert(g.current_id=="m08" and s.rescued==0 and s.active_worker_count()==3 and not s.strict_explosives_training and not s.workers.any(func(w):return w.get("explosives_expert",false)))
		assert(s.cells[South]=="wall" and not s.resource_priority.has("depot_quarry_kit"))
		cell(South,KEY_9)
		clock_until("former ordinary starter acts on southern wall with no specialist or depot parcel",func():return s.workers.any(func(w):return w.target==South and w.state in ["moving","blasting"]),15.)
		var i:int=s.workers.find_custom(func(w):return w.target==South);var w:Dictionary=s.workers[i]
		assert(i>=0 and not w.get("explosives_expert",false) and w.cargo.is_empty() and s.blast_cells.has(South));key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
		clock_until("old ordinary worker opens southern chamber without qualification",func():return s.blast_count==1 and s.rescued==1,35.)
		print("M08_PREVIOUS_UNTRAINED_SOUTHERN_OPENING ",[i,s.elapsed_ticks,s.rescued,s.oxygen_remaining]);quit();return
	if "veteran" in a or "school" in a:
		await launch_row(7,true);g.set_process(false);g._process(0.);var s=g.sim
		assert(g.current_id=="m08" and s.rescued==0 and s.active_worker_count()==3 and s.strict_explosives_training and s.resource_priority.has("depot_quarry_kit") and s.goal==0 and s.rescue_goal==3 and s.ore==5 and s.crystals==2)
		key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("обычным буром"));key(KEY_F4)
		cell(South,KEY_9);assert(not s.queued.has(South) and not s.blast_cells.has(South) and s.message.contains("специалиста"))
		var j:=-1
		if "veteran" in a:
			await click_order();clock_until("first genuine specialist arrives in campaign ship port",func():return s.active_worker_count()==4,8.)
			j=3;assert(s.workers[j].get("explosives_expert",false) and s.workers[j].get("driver",false) and s.rescued==0 and s.stranded.size()==3 and s.ore==5)
		else:
			cell(s.base,KEY_7)
			clock_until("Tool Store level II physically available after five ore",func():return s.structures[s.base].level==2,24.)
			assert(s.ore==0 and s.active_worker_count()==3 and s.workers.all(func(w):return not w.get("explosives_expert",false)))
			cell(s.base,KEY_1);await process_frame
			var action:Button=g.hud._explosives_action;assert(action.is_visible_in_tree() and not action.disabled);input_click(action.get_global_rect().get_center());await process_frame
			clock_until("actual training of starter before the southern job",func():return s.workers.any(func(w):return w.get("explosives_expert",false)),35.)
			j=s.workers.find_custom(func(w):return w.get("explosives_expert",false));assert(j>=0 and j<3)
		var worker:Dictionary=s.workers[j]
		await step_aside(j,Vector2i(5,11));assert(worker.state=="idle" and worker.cell==Vector2i(5,11))
		cell(South,KEY_9)
		clock_until("qualified field worker goes back to depot empty-handed, not to the southern gate",func():return worker.state=="collect_quarry_kit" and worker.pos!=Vector2(worker.cell),15.)
		assert(worker.path.back()==s.base and worker.target==South and worker.cargo=="" and s.rescued==0 and s.blast_count==0)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="m08" and slot.state.workers[j]==worker)
		print("M08_SOUTHERN_SPECIALIST_UNSUPPLIED_BEFORE_F5 ",[a,j,s.elapsed_ticks,s.ore,s.crystals,s.rescued,s.oxygen_remaining,worker.cell,worker.path]);quit();return
	var orig:=Save.read_slot();assert(not orig.is_empty());input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;assert(g.current_id=="m08" and orig.state.workers==s.workers and orig.state.revealed==s.revealed)
	if "old" in a:
		assert(not s.strict_explosives_training and not s.resource_priority.has("depot_quarry_kit") and s.blast_cells.has(South) and s.workers.all(func(w):return not w.get("explosives_expert",false)))
		clock_until("genuine old southern job still completes for its original worker",func():return s.blast_count==1 and s.rescued==1,35.);print("M08_OLD_SOUTHERN_SAME_UNTRAINED_ROUTE ",[s.elapsed_ticks,s.rescued,s.oxygen_remaining]);quit();return
	assert(s.strict_explosives_training);var j:int=s.workers.find_custom(func(w):return w.get("explosives_expert",false));assert(j>=0);var w:Dictionary=s.workers[j]
	if "issue" in a:
		assert(w.state=="collect_quarry_kit" and w.target==South and w.cargo=="")
		clock_until("actual same specialist collects the set at Tool Store and takes it to southern wall",func():return w.state=="carry_quarry_kit" and w.pos!=Vector2(w.cell),25.)
		assert(w.cargo=="quarry_kit" and w.target==South and w.path.back().distance_squared_to(South)==1 and s.cells[South]=="wall" and s.rescued==0)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers==s.workers and slot.state.revealed==s.revealed)
		for flaw in ["skill","destination","marker","strict","foreign","cargo","route","budget"]:
			var edit:Dictionary=slot.duplicate(true);var q:Dictionary=edit.state
			match flaw:
				"skill":q.workers[j].erase("explosives_expert")
				"destination":q.workers[j].target=North
				"marker":q.resource_priority.erase("depot_quarry_kit")
				"strict":q.strict_explosives_training=false
				"foreign":edit.mission_id="m07"
				"cargo":q.workers[j].cargo=""
				"route":q.workers[j].path=[q.base]
				"budget":q.oxygen_capacity=83.
			assert(Save._prepare(edit).is_empty(),flaw)
		print("M08_COLD_PHYSICAL_ISSUE_TO_SAME_PERSON ",[j,s.elapsed_ticks,w.cell,w.path,s.oxygen_remaining]);quit();return
	if "cancel" in a:
		assert(w.state=="carry_quarry_kit" and w.cargo=="quarry_kit");cell(South,KEY_9)
		assert(w.state=="return_quarry_kit" and w.cargo=="quarry_kit" and not s.queued.has(South))
		clock_until("unused field kit physically comes back",func():return w.state=="idle" and w.cell==s.base and w.cargo=="",35.)
		assert(s.blast_count==0 and s.rescued==0 and s.cells[South]=="wall" and s.stranded.size()==3);print("M08_COLD_WITHDRAW_SOUTHERN_ORDER_NO_FALSE_FIND ",[j,s.elapsed_ticks,s.oxygen_remaining]);quit();return
	assert(("win" in a or "loss" in a) and w.state=="carry_quarry_kit")
	clock_until("actual southern gallery opens and first missing person is discovered",func():return s.rescued==1 and s.blast_count==1,40.)
	assert(s.cells[South] in ["rubble","floor"] and s.cells[North]=="wall" and not s.finished and s.stranded.size()==2)
	cell(Last,KEY_1)
	var parallel:bool=j==3 and "loss" not in a
	if parallel:cell(North,KEY_1);assert(s.queued.has(Last) and s.queued.has(North))
	clock_until("two discoveries including the genuine southern rescue",func():return s.rescued==2,45.)
	assert(not s.finished and s.oxygen_remaining>0. and s.blast_count==1)
	if not parallel:cell(North,KEY_1)
	if "loss" in a:
		clock_until("larger team waiting for sequential drills really runs out of air",func():return s.failed,45.)
		assert(not s.finished and s.oxygen_remaining==0. and s.rescued==2 and s.blast_count==1 and s.workers.size()==6);print("M08_LATE_SEQUENTIAL_VETERAN_OXYGEN_LOSS ",[s.elapsed_ticks,s.rescued,s.workers.size()]);quit();return
	clock_until("third actual discovery wins, no return to HQ required",func():return s.finished,45.)
	assert(not s.failed and s.rescued==3 and s.blast_count==1 and s.oxygen_remaining>0. and s.active_worker_count()==(7 if j==3 else 6))
	print("M08_EXPEDITION_THREE_ACTUAL_DISCOVERIES_NO_FREE_EXPERT ",[j,s.elapsed_ticks,s.active_worker_count(),s.ore,s.crystals,s.oxygen_remaining]);quit()
