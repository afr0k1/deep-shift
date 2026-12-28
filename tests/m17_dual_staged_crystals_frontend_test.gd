extends "res://tests/selected_driller_hold_frontend_test.gd"
# North and south independent staged crystal seams on the actual M17 map.
# Real ordinary clicks, actual tool work, cold saves, ordinary physical
# mineral collection, and the original stock-triggered monster waves.
const NORTH:=Vector2i(7,4)
const SOUTH:=Vector2i(7,12)
const REMOVED:=[Vector2i(9,4),Vector2i(11,4),Vector2i(12,2),Vector2i(9,12),Vector2i(11,12),Vector2i(8,14)]
const GATE:=Vector2i(13,10)
var yields:Array=[]
var notices:Array=[]
var generic:Array=[]
var receipt_ticks:Array=[]

func no_auto():
	if not g.hud._auto_button.is_visible_in_tree():
		input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
	assert(g.hud._auto_button.is_visible_in_tree() and g.sim.auto_collect)
	input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(not g.sim.auto_collect)
func enable_auto():
	if not g.hud._auto_button.is_visible_in_tree():
		input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
	assert(g.hud._auto_button.is_visible_in_tree() and not g.sim.auto_collect)
	input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(g.sim.auto_collect)

func listen():
	g.sim.staged_seam_yielded.connect(func(p,foot,left):if p in [NORTH,SOUTH]:yields.append([g.sim.elapsed_ticks,p,foot,left]))
	g.sim.crystal_excavated.connect(func(p):if p in [NORTH,SOUTH] or p.distance_squared_to(NORTH)==1 or p.distance_squared_to(SOUTH)==1:notices.append([g.sim.elapsed_ticks,p]))
	g.sim.excavation_sound.connect(func(cue,p):if p in [NORTH,SOUTH]:generic.append([cue,p,g.sim.elapsed_ticks]))
	g.sim.depot_crystal_delivered.connect(func(p):receipt_ticks.append([g.sim.elapsed_ticks,p]))

func worker_at(p:Vector2i)->int:return g.sim.workers.find_custom(func(k):return k.target==p and k.state=="digging" and k.path.is_empty() and k.progress>0.)
func faces(p:Vector2i)->Array:
	var out:Array=[]
	for d:Vector2i in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]:
		var f:=p+d
		if g.sim.piles.get(f,{}).get("crystal",0)>0:out.append(f)
	return out
func loose(p:Vector2i)->int:
	var total:=0
	for f:Vector2i in faces(p):total+=int(g.sim.piles[f].crystal)
	return total
func stock_guard():
	var s=g.sim
	assert(s.crystals==2 and s.delivered_crystals==0 and not s.stock_lava_ambushes[0].triggered and not s.stock_lava_ambushes[1].triggered and s.monsters.is_empty() and s.oxygen_remaining>0. and not s.finished and not s.failed and s.cells[GATE]=="wall" and not s.auto_collect)
func budget()->Vector2i:
	var s=g.sim;var total:int=s.crystals;var west:int=s.crystals
	for p:Vector2i in s.cells:
		if s.cells[p]!="crystal":continue
		var amount:=maxi(1,s.staged_seam_remaining(p));total+=amount
		if p.x<13:west+=amount
	for p:Vector2i in s.piles:
		total+=int(s.piles[p].get("crystal",0))
		if p.x<13:west+=int(s.piles[p].get("crystal",0))
	return Vector2i(west,total)
func use_mode(tile:Vector2i,k:Key):
	key(k);await click_map(tile)
func select_shift_pick(i:int,p:Vector2i):
	await hold_click(i)
	var at:=aim(p);assert(at.is_finite(),"Actual loose pile visible "+str(p))
	var matched:=[false];var watch:=func(c):matched[0]=c==p
	g.world.pile_command.connect(watch)
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=at;e.global_position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.shift_pressed=true;e.pressed=down;root.push_input(e,true)
	g.world.pile_command.disconnect(watch)
	g._process(0.);await process_frame
	assert(matched[0] and g.sim.workers[i].state=="collecting" and g.sim.workers[i].pile_cell==p and g.sim.workers[i].pile_kind=="crystal")
func available_face(p:Vector2i)->Vector2i:
	for f:Vector2i in faces(p):
		if g.sim._available_pile(f).crystal>0:return f
	return Vector2i(-1,-1)
func idle_picker()->int:
	return g.sim.workers.find_custom(func(k):return k.state=="idle" and k.vehicle=="" and k.cargo=="" and k.cargo_units.is_empty())
func visible_site(kind:String)->Vector2i:
	var s=g.sim;var nearby:Array=s.cells.keys()
	nearby.sort_custom(func(a:Vector2i,b:Vector2i):return a.distance_squared_to(s.base)<b.distance_squared_to(s.base))
	for p:Vector2i in nearby:
		if s.single_cell_placement_preview(p,kind).get("role","")=="valid" and aim(p).is_finite():return p
	return Vector2i(-1,-1)

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(16,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;listen()
	assert(g.current_id=="m17" and s.goal==30 and s.oxygen_remaining>0. and not s.finished and not s.failed and s.cells[GATE]=="wall")
	if "legacy" in a:
		assert(not s.resource_priority.has("staged_crystal_pair") and s.staged_seam_remaining(NORTH)==0 and s.staged_seam_remaining(SOUTH)==0 and s.cells[NORTH]=="crystal" and s.cells[SOUTH]=="crystal")
		assert(REMOVED.all(func(p):return s.cells[p]=="crystal"))
		var slot:=Save.read_slot();var n:=worker_at(NORTH);var q:=worker_at(SOUTH);assert(n>=0 and q>=0 and n!=q)
		assert(s.workers[n].progress==slot.state.workers[n].progress and s.workers[q].progress==slot.state.workers[q].progress and s.elapsed_ticks==slot.state.elapsed_ticks)
		clock_until("old two independent ordinary cuts finish after cold",func():return s.cells[NORTH] in ["floor","rubble"] and s.cells[SOUTH] in ["floor","rubble"],35.)
		assert(s.piles[NORTH].crystal==1 and s.piles[SOUTH].crystal==1 and yields.is_empty() and notices.size()==2 and notices.map(func(k):return k[1]).has(NORTH) and notices.map(func(k):return k[1]).has(SOUTH))
		stock_guard();print("M17_DUAL_SEAMS_LEGACY_ONE_EACH_OK genuine #60 old partial save gives only one each, previous singleton cells preserved, bank2 and ambush false");quit();return
	assert(s.resource_priority.get("staged_crystal_pair",[])==[NORTH,SOUTH] and s.staged_seam_material(NORTH)=="crystal" and s.staged_seam_material(SOUTH)=="crystal")
	if "fresh" in a:
		assert(budget()==Vector2i(25,53) and REMOVED.all(func(p):return s.cells[p]=="wall") and s.staged_seam_remaining(NORTH)==4 and s.staged_seam_remaining(SOUTH)==4)
		assert(s.revealed.has(NORTH) and s.revealed.has(SOUTH) and not s.piles.has(NORTH) and not s.piles.has(SOUTH))
		await no_auto();stock_guard()
		await click_map(NORTH);await click_map(SOUTH)
		clock_until("two distinct physical staged cuts begin concurrently",func():return worker_at(NORTH)>=0 and worker_at(SOUTH)>=0,35.)
		var n:=worker_at(NORTH);var q:=worker_at(SOUTH);assert(n!=q)
		for p in [NORTH,SOUTH]:
			var w:Dictionary=s.workers[worker_at(p)]
			assert(w.cell.distance_squared_to(p)==1 and s.cells[w.cell]=="floor" and s.revealed.has(w.cell) and s._route(s.base,w.cell,false,false,false,true)!=null and w.tools.has("drill"))
		assert(yields.is_empty() and notices.is_empty() and loose(NORTH)==0 and loose(SOUTH)==0)
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id=="m17" and slot.state.staged_seams[NORTH]==4 and slot.state.staged_seams[SOUTH]==4 and slot.state.workers[n].progress==s.workers[n].progress and slot.state.workers[q].progress==s.workers[q].progress)
		print("M17_DUAL_SEAMS_CONCURRENT_F5_OK true separate workers ",n,"/",q," faces ",s.workers[n].cell,"/",s.workers[q].cell," tick ",s.elapsed_ticks," west25 total53 unchanged, bank2");quit();return
	if "first" in a:
		var n:=worker_at(NORTH);var q:=worker_at(SOUTH);assert(n>=0 and q>=0 and n!=q)
		var slot:=Save.read_slot();assert(s.workers[n].progress==slot.state.workers[n].progress and s.workers[q].progress==slot.state.workers[q].progress and s.elapsed_ticks==slot.state.elapsed_ticks)
		stock_guard();clock_until("first independent yield from both actual seams",func():return s.staged_seam_remaining(NORTH)==3 and s.staged_seam_remaining(SOUTH)==3,65.)
		assert(s.cells[NORTH]=="crystal" and s.cells[SOUTH]=="crystal" and loose(NORTH)==1 and loose(SOUTH)==1 and yields.size()==2 and yields.map(func(k):return k[1]).has(NORTH) and yields.map(func(k):return k[1]).has(SOUTH) and notices==yields.map(func(k):return [k[0],k[2]]) and generic.is_empty())
		stock_guard();key(KEY_F5);var slot2:=Save.read_slot();assert(slot2.state.staged_seams[NORTH]==3 and slot2.state.staged_seams[SOUTH]==3)
		print("M17_DUAL_SEAMS_FIRST_EACH_OK real independent events ",yields," loose1+1 no bank trigger, cold first yield");quit();return
	if "pause_one" in a:
		assert(s.staged_seam_remaining(NORTH)==3 and s.staged_seam_remaining(SOUTH)==3 and loose(NORTH)==1 and loose(SOUTH)==1)
		stock_guard();await click_map(NORTH)
		assert(not s.queued.has(NORTH) and s.queued.has(SOUTH) and not s.workers.any(func(k):return k.target==NORTH and k.state in ["moving","digging"]))
		await speed_controls(2.0)
		clock_until("south alone reaches next actual layer at real 2x",func():return s.staged_seam_remaining(SOUTH)==2,45.)
		assert(s.staged_seam_remaining(NORTH)==3 and loose(NORTH)==1 and loose(SOUTH)==2 and yields.size()==1 and yields[0][1]==SOUTH and yields[0][3]==2 and notices==[[yields[0][0],yields[0][2]]] and generic.is_empty())
		stock_guard();key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.staged_seams[NORTH]==3 and slot.state.staged_seams[SOUTH]==2 and not slot.state.queued.has(NORTH) and slot.state.queued.has(SOUTH))
		print("M17_DUAL_SEAMS_ONE_CANCELLED_2X_OK north actual LMB canceled at remaining3/loose1, south alone advances at actual 2x tick ",s.elapsed_ticks," remaining2");quit();return
	if "remaining" in a:
		stock_guard();assert(s.staged_seam_remaining(NORTH)==3 and s.staged_seam_remaining(SOUTH)==2 and not s.queued.has(NORTH) and loose(NORTH)==1 and loose(SOUTH)==2)
		if g.speed!=1.:await speed_controls(1.)
		await click_map(NORTH)
		clock_until("both independent seams finish actual remaining sections",func():return s.staged_seam_remaining(NORTH)==0 and s.staged_seam_remaining(SOUTH)==0,145.)
		assert(s.cells[NORTH]=="rubble" and s.cells[SOUTH]=="rubble" and not s.queued.has(NORTH) and not s.queued.has(SOUTH) and loose(NORTH)==4 and loose(SOUTH)==4)
		assert(yields.size()==5 and yields.filter(func(k):return k[1]==NORTH).map(func(k):return k[3])==[2,1,0] and yields.filter(func(k):return k[1]==SOUTH).map(func(k):return k[3])==[1,0] and notices==yields.map(func(k):return [k[0],k[2]]) and generic.is_empty())
		stock_guard();key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.staged_seams[NORTH]==0 and slot.state.staged_seams[SOUTH]==0 and slot.state.crystals==2 and slot.state.delivered_crystals==0 and not slot.state.stock_lava_ambushes[0].triggered)
		print("M17_DUAL_SEAMS_EIGHT_LOOSE_OK exact 4+4 after independent cancel and cold, events ",yields," no bank or monster trigger");quit();return
	if "dispatch" in a:
		stock_guard();assert(loose(NORTH)==4 and loose(SOUTH)==4 and s.staged_seam_remaining(NORTH)==0 and s.staged_seam_remaining(SOUTH)==0)
		for p:Vector2i in faces(NORTH):await use_mode(p,KEY_G)
		clock_until("four actual north crystals deposited at shared Tool Store",func():return s.crystals==6 and s.delivered_crystals==4,100.)
		assert(loose(NORTH)==0 and loose(SOUTH)==4 and not s.stock_lava_ambushes[0].triggered and s.monsters.is_empty())
		# Three genuine individual pickup requests leave exactly one loose
		# crystal, avoiding a possible simultaneous bank9→11 deposit.
		for k in 3:
			var i:=idle_picker();var p:=available_face(SOUTH);assert(i>=0 and p!=Vector2i(-1,-1))
			await select_shift_pick(i,p)
		clock_until("three individual physical south deliveries leave bank nine",func():return s.crystals==9 and s.delivered_crystals==7,100.)
		assert(loose(SOUTH)==1 and not s.stock_lava_ambushes[0].triggered and s.monsters.is_empty())
		var final_i:=idle_picker();var final_p:=available_face(SOUTH);assert(final_i>=0 and final_p!=Vector2i(-1,-1))
		await select_shift_pick(final_i,final_p)
		clock_until("last south crystal physically carried, not yet in stock",func():return s.workers[final_i].state=="hauling" and s.workers[final_i].cargo=="crystal",40.)
		assert(loose(SOUTH)==0 and s.crystals==9 and s.delivered_crystals==7 and not s.stock_lava_ambushes[0].triggered and s.monsters.is_empty() and receipt_ticks.size()==7)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.crystals==9 and slot.state.workers[final_i].cargo=="crystal" and not slot.state.stock_lava_ambushes[0].triggered)
		print("M17_DUAL_SEAMS_BANK9_CARRY_OK seven actual deposits and eighth in hands; bank9/ambush false, F5 worker ",final_i);quit();return
	assert("win" in a and s.crystals==9 and s.delivered_crystals==7 and not s.stock_lava_ambushes[0].triggered and s.monsters.is_empty())
	var loaded:int=s.workers.find_custom(func(k):return k.state=="hauling" and k.cargo=="crystal");assert(loaded>=0)
	var slot:=Save.read_slot();assert(s.workers[loaded].pos==slot.state.workers[loaded].pos and s.workers[loaded].path==slot.state.workers[loaded].path and s.elapsed_ticks==slot.state.elapsed_ticks)
	clock_until("actual final physical deposit triggers the first original threshold",func():return s.crystals==10 and s.delivered_crystals==8 and s.stock_lava_ambushes[0].triggered,70.)
	assert(receipt_ticks.size()==1 and receipt_ticks[0][1]==s.base and s.monsters.size()==1 and s.monsters[0].den==Vector2i(6,8) and not s.finished and not s.stock_lava_ambushes[1].triggered)
	var threshold_tick:int=s.elapsed_ticks
	clock_until("first actually announced lava monster emerges",func():return s.monsters.any(func(k):return k.den==Vector2i(6,8) and k.state!="warning"),10.)
	print("M17_DUAL_SEAMS_FIRST_ACTUAL_THRESHOLD_OK last carried crystal receipt tick ",threshold_tick," bank10 not victory; first monster emerged")
	# Buy life support using actual stock only, after the threshold test.
	# This sustains the full optional gameplay route, not a timer adjustment.
	var power:=visible_site("power_station");assert(power!=Vector2i(-1,-1))
	await use_mode(power,KEY_3);assert(s.structures.get(power,{}).get("powered",false))
	var air:=visible_site("support_station");assert(air!=Vector2i(-1,-1))
	await use_mode(air,KEY_5);assert(s.structures.get(air,{}).get("powered",false) and s.oxygen_rate()>=0.)
	await enable_auto();await use_mode(GATE,KEY_1)
	clock_until("actual eastern mining passage opens",func():return s.cells[GATE] in ["floor","rubble"],55.)
	var near_end:=false
	for wave in 140:
		if s.finished or s.failed:break
		var choices:Array=[]
		for p:Vector2i in s.revealed:
			if s.cells[p]=="crystal" and not s.queued.has(p) and s._route(s.base,p,true)!=null:choices.append(p)
		choices.sort_custom(func(x,y):return x.distance_squared_to(s.base)<y.distance_squared_to(s.base))
		for p:Vector2i in choices.slice(0,maxi(0,10-s.queued.size())):
			if aim(p).is_finite():await click_map(p)
		for j in 110:
			if s.finished or s.failed:break
			g._process(1./30.);frame+=1
			if not near_end and s.crystals==29:
				assert(not s.finished and not g.hud._victory.visible);near_end=true
	assert(s.finished and not s.failed and s.crystals==30 and s.stock_lava_ambushes[1].triggered and s.cells[GATE] in ["floor","rubble"] and near_end)
	print("M17_DUAL_SEAMS_REAL_CAMPAIGN_WIN_OK actual bank threshold10/20, east opened, real powered support, 29→30 victory; air=",s.oxygen_remaining);quit()
