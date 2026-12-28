extends "res://tests/m17_dual_staged_crystals_frontend_test.gd"
# Both physical first-stage crystals, from opposite sides, delivered to one
# paid field generator. Neither excavation nor the owner's pickup is a receipt.
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var cold:bool="cold" in OS.get_cmdline_user_args()
	if cold:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	else:await launch_row(16,true)
	g.set_process(false);g._process(0.);var s=g.sim;listen()
	var intakes:Array=[];s.resource_handled.connect(func(cue,p):if cue in ["deposit_crystal","store_crystal_seat"]:intakes.append([g.sim.elapsed_ticks,cue,p]))
	assert(g.current_id=="m17" and s.goal==30 and not s.failed and s.stock_lava_ambushes.all(func(w):return not w.triggered))
	if not cold:
		await no_auto()
		var plant:Vector2i=visible_site("power_station");assert(plant!=Vector2i(-1,-1))
		await use_mode(plant,KEY_3)
		assert(s.structures.get(plant,{}).get("kind","")=="power_station" and s.structures[plant].powered and s.crystals==1 and s.delivered_crystals==0)
		await use_mode(NORTH,KEY_1);await click_map(SOUTH)
		clock_until("opposite sources release first loose crystal",func():return s.staged_seam_remaining(NORTH)==3 and s.staged_seam_remaining(SOUTH)==3,30.)
		assert(yields.size()==2 and loose(NORTH)==1 and loose(SOUTH)==1 and intakes.is_empty() and s.crystals==1)
		var a:int=worker_at(NORTH);var b:int=worker_at(SOUTH)
		if a<0:a=s.workers.find_custom(func(w):return w.state=="digging" and w.target==NORTH)
		if b<0:b=s.workers.find_custom(func(w):return w.state=="digging" and w.target==SOUTH)
		assert(a>=0 and b>=0 and a!=b)
		await click_map(NORTH);await click_map(SOUTH)
		assert(not s.queued.has(NORTH) and not s.queued.has(SOUTH))
		await select_shift_pick(a,available_face(NORTH));await select_shift_pick(b,available_face(SOUTH))
		clock_until("two miners physically carry the two loose crystals",func():return s.workers[a].cargo=="crystal" and s.workers[b].cargo=="crystal",8.)
		assert(s.workers[a].path.back()==plant and s.workers[b].path.back()==plant and loose(NORTH)==0 and loose(SOUTH)==0 and s.crystals==1 and s.delivered_crystals==0 and intakes.is_empty())
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.state.workers[a].cargo_units==["crystal"] and slot.state.workers[b].cargo_units==["crystal"] and slot.state.crystals==1)
		print("M17_TWO_SEAM_COURIERS_F5_OK workers ",a,"/",b," cargo held, plant ",plant," ticks ",s.elapsed_ticks," bank ",s.crystals);quit();return
	var plant:Vector2i=Vector2i(-1,-1)
	for p in s.structures:
		if s.structures[p].kind=="power_station":plant=p
	var owners:Array=[]
	for i in s.workers.size():
		if s.workers[i].cargo=="crystal":
			assert(s.workers[i].cargo_units==["crystal"] and s.workers[i].path.back()==plant);owners.append(i)
	assert(owners.size()==2 and plant!=Vector2i(-1,-1) and s.crystals==1 and s.delivered_crystals==0 and s.staged_seam_remaining(NORTH)==3 and s.staged_seam_remaining(SOUTH)==3)
	clock_until("both southern and northern cargos enter generator",func():return s.crystals==3,30.)
	assert(s.delivered_crystals==2 and intakes.size()==2 and receipt_ticks.is_empty() and yields.is_empty() and notices.is_empty())
	assert(intakes.all(func(e):return e[1]=="deposit_crystal" and e[2]==plant) and owners.all(func(i):return s.workers[i].cargo=="" and s.workers[i].cell==plant))
	steps(20);assert(intakes.size()==2 and s.crystals==3 and s.delivered_crystals==2 and s.stock_lava_ambushes.all(func(w):return not w.triggered))
	print("M17_TWO_SEAM_PLANT_RECEIPTS_OK ",intakes," same powered generator, no Tool Store receipt or cold replay; bank 1 to 3; both uncut seams still three");quit()
