extends "res://tests/m24_empty_digger.gd"
# Real paid independent Small Digger, actual driver and native controls.
# Uses only prior-earned campaign.cfg to unlock the original mission row.
const PLANT:=Vector2i(3,7)
const NORTH_GATE:=Vector2i(13,5)
const EAST_GATE:=Vector2i(22,5)
const SEAM:=Vector2i(24,15)
const FACE:=Vector2i(24,16)
const POCKET:=Vector2i(24,14)
const SOURCE_LAVA:=Vector2i(24,13)
const SAFE:=Vector2i(25,16)
const FOOT_SAFE:=Vector2i(25,17)
const Sim=preload("res://game/mine_sim.gd")
func tile(c:Vector2i,code:Key):
	key(KEY_F1);g.world.focus_cell(c,8.,-.7);g.world.render(g.sim,0.);cell(c,code)
func pick_actor(i:int):
	key(KEY_F1);key(KEY_1)
	g.world.focus_cell(g.sim.workers[i].cell,8.,-.7);g.world.render(g.sim,0.)
	if g.sim.workers[i].vehicle=="":
		assert(click_worker_pixel(i) and g._selected_miner==i);return
	assert(select_digger(i) and g._selected_vehicle==i)
func direct(i:int,c:Vector2i,allowed:=true):
	pick_actor(i)
	var pt:=screen_cell(c)
	for look in 94:
		if pt.is_finite() and not g.world._is_crew_pointer_blocked(pt):break
		var proj:Vector2=g.world.cam.unproject_position(Vector3(c.x,.05,c.y))-Vector2(root.size)*.5
		if absf(proj.x)>225:key(KEY_RIGHT if proj.x>0 else KEY_LEFT)
		elif absf(proj.y)>125:key(KEY_DOWN if proj.y>0 else KEY_UP)
		else:key(KEY_Q)
		g.world.render(g.sim,0.);pt=screen_cell(c)
	assert(pt.is_finite() and not g.world._is_crew_pointer_blocked(pt))
	var before:Dictionary=g.sim.workers[i].duplicate(true)
	right_click(pt)
	if not allowed:assert(g.sim.workers[i]==before);return
	assert(g.sim.workers[i].state=="direct_move" and g.sim.workers[i].target==c,str([g.sim.workers[i],g.sim.message,c]))
	clock_until("worker "+str(i)+" actual route to "+str(c),func():return g.sim.workers[i].state=="idle" and g.sim.workers[i].cell==c,40.)
func face_north(i:int):
	pick_actor(i);key(KEY_F3);assert(g.world.view_mode=="eye" and g.world.camera_worker==i)
	for k in 4:
		if g.world.follow_cursor_direction(i)==Vector2i.UP:break
		key(KEY_LEFT)
	assert(g.world.follow_cursor_direction(i)==Vector2i.UP)
func paid_setup()->int:
	var s=g.sim
	assert(s.ore==31 and s.crystals==5 and s.workers.size()==9)
	if s.auto_collect:
		if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
		input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame
	assert(not s.auto_collect)
	tile(Vector2i(5,7),KEY_H)
	tile(PLANT,KEY_3);tile(SUPPORT,KEY_5);tile(PAD,KEY_4)
	assert(s.structures[PLANT].powered and s.structures[SUPPORT].powered and s.structures[PAD].powered)
	var cost:Array=[s.ore,s.crystals]
	key(KEY_1);input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
	var b:Button=g.hud._tools["vehicle_empty_digger"][0];assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
	assert(g.mode=="vehicle_empty_digger")
	g.world.focus_cell(PAD,8.,-.7);g.world.render(s,0.)
	cell(PAD,KEY_NONE);g._process(0.);await process_frame
	assert(s.parked_vehicles.size()==1 and [s.ore,s.crystals]==[cost[0],cost[1]-1])
	var bay:Vector2i=s.parked_vehicles.keys()[0]
	assert(s.parked_vehicles[bay].get("kind")=="small_digger" and s.parked_vehicles[bay].get("vehicle_paid_crystals")==1 and s.parked_vehicles[bay].get("independent_driver",false))
	clock_until("empty paid hull materializes on real bay",func():return not g.world._empty_vehicle_arrivals.has(bay),5.)
	key(KEY_1);g.world.focus_cell(bay,8.,-.7);g.world.render(s,0.)
	var selected:=false
	for a in 12:
		if select_empty(bay):selected=true;break
		key(KEY_Q);g.world.render(s,0.)
	assert(selected,str([bay,g._selected_parked,g.world.parked.has(bay)]));var driver:Button=g.hud._parking_action;assert(driver.text=="Водитель" and not driver.disabled)
	input_click(driver.get_global_rect().get_center());await process_frame
	assert(s.parked_vehicles[bay].get("driver_requested",false))
	clock_until("actual course and trained driver boarding paid digger",func():return s.workers.any(func(w):return w.vehicle=="small_digger"),30.)
	var actor:int=s.workers.find_custom(func(w):return w.vehicle=="small_digger")
	assert(actor>=0 and s.workers[actor].get("driver",false) and s.workers[actor].get("vehicle_paid_crystals")==1 and s.workers[actor].get("independent_driver",false) and s.parked_vehicles.is_empty())
	print("M24_66_PAID_DRIVER_OK actor=",actor," bay=",bay," paid stock=",cost,"→",[s.ore,s.crystals])
	return actor
func route(actor:int)->int:
	var s=g.sim
	for p in [NORTH_GATE,EAST_GATE]:
		assert(s.revealed.has(p) and s.cells[p]=="wall",str(p))
		tile(p,KEY_1)
		clock_until("actual dry gate "+str(p),func():return s.cells[p] in ["floor","rubble"],40.)
		assert(s.cells[p] in ["floor","rubble"])
	# Both real western galleries and eastern pocket remain linked via the
	# authored northern route. Digger moves to the seam's *external* face.
	assert(s.revealed.has(FACE) and s.cells[FACE]=="floor")
	if s.workers[actor].state!="idle":
		clock_until("paid rig available",func():return s.workers[actor].state=="idle",15.)
	direct(actor,FACE)
	var foot:int=s.workers.find_custom(func(w):return w.vehicle=="" and w.state=="idle" and w.cargo=="")
	assert(foot>=0)
	direct(foot,FOOT_SAFE)
	assert(s.workers[actor].cell==FACE and s.workers[actor].vehicle=="small_digger" and s.workers[foot].cell==FOOT_SAFE and s.revealed.has(SEAM))
	print("M24_66_DRY_ROUTE_OK paid rig=",actor," outside=",FACE," foot=",foot," safe=",FOOT_SAFE," timer=",s.elapsed_ticks," air=",s.oxygen_remaining)
	return foot
func advance_exact(n:int):
	var start:int=g.sim.elapsed_ticks
	clock_until("hold "+str(n)+" simulation ticks",func():return g.sim.elapsed_ticks-start>=n,30.)
	assert(g.sim.elapsed_ticks-start==n)
func leftovers()->int:return int(g.sim.piles.get(FACE,{}).get("crystal",0))
func actual_actor()->int:
	var i:int=g.sim.workers.find_custom(func(w):return w.vehicle=="small_digger" and w.get("driver",false) and w.get("vehicle_paid_crystals")==1 and w.get("independent_driver",false))
	assert(i>=0);return i
func parked_denial(i:int):
	var s=g.sim
	pick_actor(i);g._process(0.)
	var b:Button=g.hud._parking_action;assert(b.is_visible_in_tree() and b.text=="Выйти")
	var w:Dictionary=s.workers[i].duplicate(true);var park:Dictionary=s.parked_vehicles.duplicate(true)
	if not b.disabled:input_click(b.get_global_rect().get_center());await process_frame
	else:s.request_dismount(i)
	assert(s.workers[i]==w and s.parked_vehicles==park and s.workers[i].vehicle=="small_digger")
	print("M24_66_DRY_LANE_PARK_DENIED actual paid rig and driver retained")
func begin(i:int):
	var s=g.sim;var w:Dictionary=s.workers[i]
	assert(w.state=="idle" and w.cell==FACE and w.pos==Vector2(FACE) and s.resource_priority.get("lava_pocket_seam")==SEAM)
	face_north(i);key(KEY_UP)
	assert(w.state=="moving" and w.target==SEAM and w.path.is_empty() and s.queued.count(SEAM)==1 and s.workers.filter(func(q):return q.target==SEAM).size()==1)
	assert(is_equal_approx(s._dig_duration(w)/Sim.PcTempo.CLOCK_RATE,Sim.PcTempo.DIGGER_SEAM_BATCH_SECONDS))
func pre_breach(s):
	assert(s.cells[SEAM]=="crystal" and s.cells[POCKET]=="floor" and s.cells[SOURCE_LAVA]=="lava")
	assert(not s.revealed.has(POCKET) and not s._erosion_cells.has(POCKET) and not s._erosion_cells.has(SEAM) and s._erosion_cells.has(FACE))
	for c in [POCKET,SEAM,FACE]:assert(not s._erosion_age.has(c) and not s.erosion_cracks.has(c))
func partial(i:int):
	var s=g.sim
	assert(s.staged_seam_remaining(SEAM)==4 and leftovers()==0 and not s.auto_collect)
	pre_breach(s);await parked_denial(i)
	var start:int=s.elapsed_ticks;var hits:Array=[];var delivered:int=s.delivered_crystals;var stock:int=s.crystals
	var on_yield:=func(c,at,left):if c==SEAM:hits.append([s.elapsed_ticks,at,left])
	s.staged_seam_yielded.connect(on_yield)
	begin(i)
	clock_until("three actual crystal chips, cap still solid",func():return s.staged_seam_remaining(SEAM)==1,36.)
	assert(hits.map(func(h):return h[2])==[3,2,1] and hits.all(func(h):return h[1]==FACE) and leftovers()==3)
	var gaps:Array=[hits[0][0]-start,hits[1][0]-hits[0][0],hits[2][0]-hits[1][0]]
	for gap in gaps:assert(absf(gap-Sim.PcTempo.DIGGER_SEAM_BATCH_SECONDS*Sim.PcTempo.CLOCK_RATE/Sim.STEP)<=1.)
	pre_breach(s);assert(s.message.contains("жар"))
	tile(SEAM,KEY_1);assert(not s.queued.has(SEAM) and s.workers[i].state=="idle")
	advance_exact(240)
	pre_breach(s);assert(leftovers()==3 and s.staged_seam_remaining(SEAM)==1 and hits.size()==3 and s.delivered_crystals==delivered and s.crystals<=stock)
	s.staged_seam_yielded.disconnect(on_yield)
	key(KEY_F5);var slot:=Save.read_slot()
	assert(slot.mission_id=="m24" and slot.state.staged_seams[SEAM]==1 and slot.state.piles[FACE].crystal==3 and slot.state.workers[i]==s.workers[i])
	print("M24_66_STOP_SAFE_F5_OK three genuine ",gaps," no exposure after 240 ticks with cap stopped")
func breach(i:int):
	var s=g.sim;var w:Dictionary=s.workers[i]
	assert(s.staged_seam_remaining(SEAM)==1 and leftovers()==3 and w.state=="idle" and not s.auto_collect)
	pre_breach(s)
	var start:int=s.elapsed_ticks;var hit:Array=[];var delivered:int=s.delivered_crystals
	var on_yield:=func(c,at,left):if c==SEAM:hit.append([s.elapsed_ticks,at,left])
	s.staged_seam_yielded.connect(on_yield)
	begin(i)
	clock_until("deliberate fourth crystal breaks cap",func():return s.staged_seam_remaining(SEAM)==0,16.)
	assert(hit.size()==1 and hit[0][1]==FACE and hit[0][2]==0 and leftovers()==4 and s.delivered_crystals==delivered)
	assert(absf(hit[0][0]-start-Sim.PcTempo.DIGGER_SEAM_BATCH_SECONDS*Sim.PcTempo.CLOCK_RATE/Sim.STEP)<=1.)
	g._process(0.)
	assert(s.cells[SEAM]=="rubble" and s.revealed.has(POCKET) and s.revealed.has(SOURCE_LAVA) and s.cells[POCKET]=="floor")
	assert([POCKET,SEAM,FACE].all(func(c):return s._erosion_cells.has(c)))
	s.staged_seam_yielded.disconnect(on_yield)
	direct(i,SAFE)
	clock_until("first genuinely exposed pocket reaches .8 age",func():return float(s._erosion_age.get(POCKET,0.))>=.8,8.)
	assert(s.cells[POCKET]=="floor" and s.cells[SEAM]=="rubble" and s.cells[FACE]=="floor" and s._erosion_age.get(POCKET)<5. and not s._erosion_age.has(SEAM) and not s._erosion_age.has(FACE) and leftovers()==4)
	key(KEY_F5);var slot:=Save.read_slot()
	assert(slot.mission_id=="m24" and slot.state.staged_seams[SEAM]==0 and slot.state._erosion_age[POCKET]==s._erosion_age[POCKET] and slot.state.piles[FACE].crystal==4 and slot.state.workers[i].cell==SAFE)
	print("M24_66_SPILL_F5_OK fourth cut tick=",hit[0][0]," exact pocket age=",s._erosion_age[POCKET]," first pocket only, four external loose, rig safely dry")
func spill(i:int):
	var s=g.sim;var slot:=Save.read_slot()
	assert(s.staged_seam_remaining(SEAM)==0 and leftovers()==4 and s._erosion_age==slot.state._erosion_age and s.workers[i]==slot.state.workers[i] and s.workers[i].cell==SAFE)
	var delivered:int=s.delivered_crystals;var bank:int=s.crystals;var ages:float=s._erosion_age[POCKET];var start:int=s.elapsed_ticks
	var fronts:Array=[]
	var on_front:=func(cells):
		for c in cells:
			if c in [POCKET,SEAM,FACE]:fronts.append([s.elapsed_ticks,c])
	s.erosion_front_breached.connect(on_front)
	var eaten:Array=[]
	var on_food:=func(cue,where):
		if cue=="pickup_crystal" and where==FACE and s.monsters.any(func(m):return m.kind=="lava" and m.cell==FACE and m.has("lava_meal_remaining")):eaten.append([s.elapsed_ticks,where])
	s.resource_handled.connect(on_food)
	clock_until("actual first pocket floods",func():return s.cells[POCKET]=="lava",12.)
	assert(s.cells[SEAM]=="rubble" and s.cells[FACE]=="floor" and leftovers()==4-eaten.size() and fronts.size()==1 and fronts[0][1]==POCKET,str([s.cells[POCKET],s.cells[SEAM],s.cells[FACE],leftovers(),eaten,fronts,s._erosion_age]))
	assert(absf(fronts[0][0]-start-(5.-ages)/Sim.STEP)<=1.)
	clock_until("next connected cap floods",func():return s.cells[SEAM]=="lava",12.)
	assert(s.cells[FACE]=="floor" and leftovers()==4-eaten.size() and fronts.size()==2 and fronts[1][1]==SEAM)
	clock_until("last external working lane floods",func():return s.cells[FACE]=="lava",12.)
	assert(fronts.size()==3 and fronts[2][1]==FACE and fronts[1][0]-fronts[0][0]==150 and fronts[2][0]-fronts[1][0]==150)
	s.erosion_front_breached.disconnect(on_front);s.resource_handled.disconnect(on_food)
	assert(not s.piles.has(FACE) and s.delivered_crystals==delivered and s.crystals<=bank and s.workers[i].cell==SAFE and s.workers[i].vehicle=="small_digger" and s.workers[i].get("vehicle_paid_crystals")==1 and not s.failed)
	var foot:int=s.workers.find_custom(func(w):return w.vehicle=="" and w.cell==FOOT_SAFE and w.state=="idle")
	assert(foot>=0 and s.active_worker_count()==s.workers.size())
	assert(s._route(SAFE,FACE,false,false,false,true)==null and s._route(FOOT_SAFE,FACE,false,false,false,true)==null)
	direct(i,FACE,false);direct(foot,FACE,false)
	key(KEY_F5);slot=Save.read_slot();assert(slot.state.cells[FACE]=="lava" and not slot.state.piles.has(FACE) and slot.state.workers[i].vehicle=="small_digger")
	print("M24_66_COLD_SPILL_OK ticks/cells=",fronts," tracked monster meals=",eaten," remaining loose erased only on last burn; actual foot and rig refusals, both safe")
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "route" in a or "fresh" in a:
		assert(Campaign.entry("m24",g.completed).unlocked);await launch_row(23,true);g.set_process(false);g._process(0.)
		assert(g.current_id=="m24")
		var sim=g.sim;var old_fronts:Dictionary={}
		var on_old_front:=func(cells):
			for c in cells:
				if c.x<13:old_fronts[c]=sim.elapsed_ticks
		sim.erosion_front_breached.connect(on_old_front)
		var actor:int=await paid_setup();await route(actor)
		sim.erosion_front_breached.disconnect(on_old_front)
		assert(old_fronts.size()==7)
		for p in [Vector2i(7,14),Vector2i(8,13),Vector2i(8,15),Vector2i(9,15),Vector2i(10,15)]:assert(old_fronts.get(p)==150)
		for p in [Vector2i(7,13),Vector2i(11,15)]:assert(old_fronts.get(p)==300)
		print("M24_66_OLD_FRONT_UNCHANGED_OK existing authored old cells ticks=",old_fronts)
		if "route" in a:
			key(KEY_F5);assert(Save.read_slot().state.workers[actor].vehicle=="small_digger");print("M24_66_ROUTE_F5_OK");quit();return
		await partial(actor);quit();return
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	assert(g.current_id=="m24");var i:=actual_actor()
	if "old" in a:
		var s=g.sim
		assert(not s.resource_priority.has("lava_pocket_seam") and not s.staged_seams.has(SEAM) and s.cells[SEAM]=="crystal" and not s._erosion_cells.has(FACE))
		face_north(i);key(KEY_UP)
		assert(s.workers[i].target==SEAM and s.workers[i].state=="moving")
		clock_until("historical singleton wall ordinary drill",func():return s.cells[SEAM] in ["floor","rubble"],8.)
		assert(s.piles.get(SEAM,{}).get("crystal",0)==1 and leftovers()==0 and not s._erosion_cells.has(SEAM))
		advance_exact(240)
		assert(s.cells[SEAM]!="lava" and s.cells[FACE]=="floor" and not s.resource_priority.has("lava_pocket_seam"))
		key(KEY_F5);assert(not Save.read_slot().state.resource_priority.has("lava_pocket_seam"))
		print("M24_66_HISTORIC_SINGLETON_OK real prior Digger: one ordinary EC, no scripted lava");quit();return
	if "break" in a:await breach(i);quit();return
	assert("spill" in a);spill(i);quit()
