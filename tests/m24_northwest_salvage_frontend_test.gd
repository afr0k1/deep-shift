extends "res://tests/m24_hold_hazard_seam_frontend_test.gd"
const NW:=Vector2i(1,3)
const PAD:=Vector2i(2,3)
const SPILL:=[Vector2i(6,3),Vector2i(5,3),Vector2i(4,3),Vector2i(3,3),PAD]
const SUPPLY:=[Vector2i(24,2),Vector2i(26,2),Vector2i(28,2),Vector2i(26,6)]
func potential(s)->int:
	var count:=0
	for p in s.cells:
		if s.cells[p]=="crystal":count+=int(s.staged_seams.get(p,1))
	return count
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "before" in a:
		await launch_row(23,true);g.set_process(false);g._process(0.)
		var s=g.sim;assert(g.current_id=="m24" and s.crystals==5 and s.goal==45 and potential(s)==72 and s.staged_seams.size()==1)
		assert(s.cells[NW]=="floor" and s.cells[Vector2i(7,3)]=="floor" and SPILL.all(func(p):return s.cells[p]=="floor" and not s._erosion_cells.has(p)) and SUPPLY.all(func(p):return s.cells[p]=="crystal"))
		assert(s.cells[Vector2i(2,2)]=="crystal" and s.revealed.has(Vector2i(2,2)))
		await auto_haul(false);await use_mode(Vector2i(2,2),KEY_1)
		clock_until("ordinary unthreatened northwest crystal falls",func():return s.piles.get(Vector2i(2,2),{}).get("crystal",0)==1,45.)
		steps(600)
		assert(s.piles[Vector2i(2,2)].crystal==1 and SPILL.all(func(p):return s.cells[p]=="floor") and not s.failed)
		key(KEY_F5);assert(Save.read_slot().state.cells[NW]=="floor")
		print("M24_BEFORE_SALVAGE_NO_NORTHWEST_RICH_HOST_OR_APPROACH_THREAT real uncollected crystal still dry tick=",s.elapsed_ticks," bank=",s.crystals);quit();return
	if "fresh" in a:
		await launch_row(23,true);g.set_process(false);g._process(0.)
		var s=g.sim;assert(g.current_id=="m24" and s.crystals==5 and s.goal==45 and potential(s)==72 and s.staged_seams.size()==2)
		assert(s.cells[NW]=="crystal" and s.revealed.has(NW) and s.staged_seam_material(NW)=="crystal" and s.staged_seam_remaining(NW)==4 and s.cells[Vector2i(7,3)]=="lava" and SPILL.all(func(p):return s.cells[p]=="floor" and s._erosion_cells.has(p)) and SUPPLY.all(func(p):return s.cells[p]=="wall"))
		await auto_haul(false);await use_mode(NW,KEY_1)
		clock_until("first northern crystal physically chipped before independent lava arrives",func():return s.staged_seam_remaining(NW)==3,30.)
		assert(s.piles[PAD].crystal==1 and s.crystals==5 and s.delivered_crystals==0 and s.staged_seam_remaining(CAP)==4)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="m24" and slot.state.workers==s.workers and slot.state._erosion_age==s._erosion_age and slot.state.staged_seams[NW]==3 and slot.state.piles[PAD].crystal==1)
		print("M24_NORTHWEST_FIRST_CRYSTAL_NOT_YET_BANKED actual tick ",s.elapsed_ticks," front ",SPILL.map(func(p):return s.cells[p])," pending ",s.piles[PAD]);quit();return
	var orig:=Save.read_slot();assert(not orig.is_empty())
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;assert(g.current_id=="m24" and orig.state.workers==s.workers and orig.state._erosion_age==s._erosion_age and orig.state.piles==s.piles)
	if "old" in a:
		assert(not s.resource_priority.has("northwest_salvage") and s.cells[NW]=="floor" and SPILL.all(func(p):return s.cells[p]=="floor" and not s._erosion_cells.has(p)))
		assert(s.piles[Vector2i(2,2)].crystal==1 and s.crystals==5);steps(600);assert(SPILL.all(func(p):return s.cells[p]=="floor") and not s.failed);print("M24_HISTORICAL_NORTHWEST_REMAINS_DRY_WITH_REAL_OLD_PILE");quit();return
	if "post" in a:
		assert(s.northwest_seam_cut_off(NW) and s.staged_seam_remaining(NW)==1 and s.staged_seam_remaining(CAP)==4 and not s.queued.has(NW))
		key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("На северо-западе") and g.pause_menu._brief_progress.text.contains("На складе: %d/45"%s.crystals));key(KEY_F4)
		var tested:=0
		for flaw in ["marker","early_age","dry_gap","reintroduced","missing_host","wrong_mission","new_pile","new_order"]:
			var edit:Dictionary=orig.duplicate(true);var q:Dictionary=edit.state
			match flaw:
				"marker":q.resource_priority.erase("northwest_salvage")
				"early_age":q._erosion_age[PAD]=1.
				"dry_gap":q.cells[SPILL[0]]="floor"
				"reintroduced":q.cells[SUPPLY[0]]="crystal"
				"missing_host":q.staged_seams.erase(NW)
				"wrong_mission":edit.mission_id="m17"
				"new_pile":q.piles[PAD]={"ore":0,"crystal":1}
				"new_order":q.queued.append(NW)
			assert(Save._prepare(edit).is_empty(),flaw);tested+=1
		print("M24_POST_FLOOD_COLD_F4_AND_INVALID_STATES ",[s.crystals,s.delivered_crystals,tested])
		quit();return
	var payouts:Array=[];var taken:Array=[];var drowned:Array=[];var losses:Array=[]
	s.crystal_lost.connect(func(p,stock,after):losses.append([g.sim.elapsed_ticks,p,stock,after]))
	s.staged_seam_yielded.connect(func(p,f,r):if p==NW:payouts.append([g.sim.elapsed_ticks,f,r]))
	s.depot_crystal_delivered.connect(func(p):taken.append([g.sim.elapsed_ticks,p,g.sim.crystals]))
	s.erosion_front_breached.connect(func(points):for p in points:
		if p in SPILL:drowned.append([g.sim.elapsed_ticks,p]))
	var haul:bool="carry" in a
	if haul:await auto_haul(true)
	clock_until("the independent wave floods the northwest workface with eastern cap intact",func():return s.cells[PAD]=="lava",65.)
	print("M24_NW_BRANCH_OBSERVATION ",[haul,s.elapsed_ticks,s.crystals,s.delivered_crystals,payouts,taken,drowned,s.staged_seam_remaining(NW),s.piles.get(PAD),s.workers.map(func(w):return [w.cell,w.state,w.cargo])])
	assert(SPILL.all(func(p):return s.cells[p]=="lava") and not s.piles.has(PAD) and s.staged_seam_remaining(CAP)==4 and s.cells[FACE]=="floor" and not s.failed and s.staged_seam_remaining(NW) in [1,2])
	assert(not s.queued.has(NW))
	await use_mode(NW,KEY_1);assert(not s.queued.has(NW) and s.message.contains("рабочую площадку"))
	steps(240)
	var bank_raids:int=losses.filter(func(e):return e[2]).size()
	assert(s.crystals==5+s.delivered_crystals-bank_raids)
	if haul:assert(s.delivered_crystals==2 and taken.size()==2 and taken[0][2]==6 and taken[1][2]==7)
	else:assert(s.delivered_crystals==0 and taken.is_empty())
	print("M24_SEPARATE_DEPOSIT_AND_MONSTER_RAID_LOG ",[taken,losses,s.crystals])
	assert(s.workers.all(func(w):return s.cells[w.cell]!="lava" and w.target!=NW) and not s.failed)
	key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.cells[PAD]=="lava" and slot.state.workers==s.workers and slot.state.crystals==s.crystals)
	print("M24_NORTHWEST_COLD_BRANCH_COMPLETE haul=",haul," true stock=",s.crystals," delivered=",s.delivered_crystals," lost_or_inaccessible=",s.staged_seam_remaining(NW)," roster=",s.workers.size());quit()
