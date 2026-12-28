extends "res://tests/m17_m19_standard_camera_routes.gd"
# Actual M17 native construction, personal course, paid normal combined
# Small Digger, ordinary path and shoulder-camera forward key. No state seeds.
const PLANT:=Vector2i(3,7)
const PAD:=Vector2i(2,8)
const SCHOOL:=Vector2i(4,8)
const HOST:=Vector2i(7,4)
const FACE:=Vector2i(7,5)
const ORE:=Vector2i(7,6)
const Sim=preload("res://game/mine_sim.gd")
func pick_actor(i:int):
	key(KEY_F1);key(KEY_1)
	g.world.focus_cell(g.sim.workers[i].cell,8.,-.7);g.world.render(g.sim,0.)
	if g.sim.workers[i].vehicle=="":
		assert(click_worker_pixel(i) and g._selected_miner==i);return
	var rig:Node3D=g.world.fleets[i];var box:AABB=rig.get_meta("pick_bounds")
	for angle in 12:
		var pixel:Vector2=g.world.cam.unproject_position(rig.to_global(box.get_center()))
		for y in range(-20,21,4):
			for x in range(-20,21,4):
				var at:=pixel+Vector2(x,y)
				var tile:Vector2i=g.world._pick(at)
				if g.world._pick_vehicle(at,g.world._pick_distance_sq,tile)!=i or g.world._is_crew_pointer_blocked(at):continue
				input_click(at)
				if g._selected_vehicle==i:return
		key(KEY_Q);g.world.render(g.sim,0.)
	assert(false,"native pick of paid vehicle failed")
func direct(i:int,c:Vector2i):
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
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_RIGHT;e.position=pt;e.pressed=pressed;root.push_input(e,true)
	assert(g.sim.workers[i].state=="direct_move" and g.sim.workers[i].target==c)
	clock_until("worker "+str(i)+" actual route to "+str(c),func():return g.sim.workers[i].state=="idle" and g.sim.workers[i].cell==c,35.)
func face_north(i:int):
	pick_actor(i);key(KEY_F3);assert(g.world.view_mode=="eye" and g.world.camera_worker==i)
	for k in 4:
		if g.world.follow_cursor_direction(i)==Vector2i.UP:break
		key(KEY_LEFT)
	assert(g.world.follow_cursor_direction(i)==Vector2i.UP)
func old_refusal(i:int):
	var s=g.sim;var w:Dictionary=s.workers[i]
	assert(w.vehicle=="small_digger" and w.get("driver",false) and w.get("vehicle_paid_crystals")==1 and w.state=="idle" and w.cell==FACE and s.staged_seam_remaining(HOST)==4 and s.revealed.has(HOST))
	face_north(i)
	var before:Array=[s.workers.duplicate(true),s.queued.duplicate(),s.staged_seams.duplicate(),s.crystals,s.ore,s.elapsed_ticks]
	key(KEY_UP)
	assert(before==[s.workers,s.queued,s.staged_seams,s.crystals,s.ore,s.elapsed_ticks] and not s.queued.has(HOST),"historical staged seam cannot be driven/drilled")
	print("M17_DIGGER62_REFUSED_OK actor=",i," face=",FACE," paid=",w.vehicle_paid_crystals," tick=",s.elapsed_ticks," all unchanged")
func begin_contact(i:int):
	var s=g.sim;var w:Dictionary=s.workers[i];assert(s.resource_priority.get("staged_digger",false))
	assert(w.state=="idle" and w.cell==FACE and w.pos==Vector2(FACE) and w.vehicle=="small_digger" and w.get("driver",false) and w.get("vehicle_paid_crystals")==1 and w.cargo=="")
	face_north(i)
	key(KEY_UP)
	assert(w.state=="moving" and w.target==HOST and w.path.is_empty() and s.queued.count(HOST)==1 and s.workers.filter(func(q):return q.target==HOST).size()==1)
	assert(is_equal_approx(s._dig_duration(w)/Sim.PcTempo.CLOCK_RATE,Sim.PcTempo.DIGGER_SEAM_BATCH_SECONDS))
func landed()->int:
	return int(g.sim.piles.get(FACE,{}).get("crystal",0))
func step_until_ticks(count:int):
	var target:int=g.sim.elapsed_ticks+count
	clock_until("hold "+str(count)+" simulation ticks",func():return g.sim.elapsed_ticks>=target,30.)
func positive_fresh(i:int):
	var s=g.sim;var w:Dictionary=s.workers[i]
	assert(s.resource_priority.get("staged_digger",false) and s.staged_seam_remaining(HOST)==4 and landed()==0)
	if s.auto_collect:
		var b:Button=g.hud._auto_button;assert(b.visible and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame
	assert(not s.auto_collect)
	var clock:int=s.elapsed_ticks;var bank:int=s.crystals;var delivered:int=s.delivered_crystals;var ore:int=s.ore
	var times:Array=[]
	var on_yield:=func(c,at,left):if c==HOST:times.append([s.elapsed_ticks,at,left])
	s.staged_seam_yielded.connect(on_yield)
	begin_contact(i)
	clock_until("one actual paid-digger crystal batch",func():return s.staged_seam_remaining(HOST)==3,16.)
	assert(times.size()==1 and times[0][1]==FACE and times[0][2]==3 and landed()==1 and s.crystals==bank and s.ore==ore and s.delivered_crystals==delivered and s.cells[HOST]=="crystal")
	var batch:int=times[0][0]-clock
	assert(absf(batch-Sim.PcTempo.DIGGER_SEAM_BATCH_SECONDS*Sim.PcTempo.CLOCK_RATE/Sim.STEP)<=1.)
	clock_until("next physical contact before cold save",func():return w.state=="digging" and w.progress>.30,8.)
	assert(s.staged_seam_remaining(HOST)==3 and landed()==1 and w.target==HOST and w.path.is_empty())
	key(KEY_F5);var slot:=Save.read_slot()
	assert(slot.mission_id=="m17" and slot.state.workers[i]==w and slot.state.staged_seams[HOST]==3 and slot.state.piles[FACE].crystal==1 and slot.state.crystals==bank)
	s.staged_seam_yielded.disconnect(on_yield)
	print("M17_DIGGER63_FIRST_F5_OK first batch fixed ticks=",batch," save tick=",s.elapsed_ticks," next progress=",w.progress," bank=",bank)
func positive_cold(i:int):
	var s=g.sim;var w:Dictionary=s.workers[i];var slot:=Save.read_slot()
	assert(s.resource_priority.get("staged_digger",false) and w==slot.state.workers[i] and w.state=="digging" and w.target==HOST and w.path.is_empty() and s.staged_seam_remaining(HOST)==3 and landed()==1 and not s.auto_collect)
	var bank:int=s.crystals;var delivered:int=s.delivered_crystals;var ore:int=s.ore
	var progress:float=w.progress;step_until_ticks(3)
	assert(w.state=="digging" and w.progress>progress and is_equal_approx(w.progress-progress,3.*Sim.STEP/s._dig_duration(w)) and landed()==1)
	# Cancellation through ordinary top-view wall click, no refund or phantom
	# mineral. Unlike a selected wall hold, a cancelled batch resets progress.
	key(KEY_F1);point(HOST,KEY_1)
	assert(not s.queued.has(HOST) and w.state=="idle" and w.progress==0. and s.staged_seam_remaining(HOST)==3 and landed()==1)
	step_until_ticks(200)
	assert(not s.queued.has(HOST) and landed()==1 and s.staged_seam_remaining(HOST)==3 and w.state=="idle")
	var clock:int=s.elapsed_ticks;var times:Array=[]
	var on_yield:=func(c,at,left):if c==HOST:times.append([s.elapsed_ticks,at,left])
	s.staged_seam_yielded.connect(on_yield)
	begin_contact(i)
	clock_until("three remaining actual paid-digger batches",func():return s.staged_seam_remaining(HOST)==0,34.)
	assert(times.map(func(q):return q[2])==[2,1,0] and times.all(func(q):return q[1]==FACE))
	var gaps:Array=[times[0][0]-clock,times[1][0]-times[0][0],times[2][0]-times[1][0]]
	for gap in gaps:assert(absf(gap-Sim.PcTempo.DIGGER_SEAM_BATCH_SECONDS*Sim.PcTempo.CLOCK_RATE/Sim.STEP)<=1.)
	assert(s.cells[HOST]=="rubble" and landed()==4 and s.crystals==bank and s.ore==ore and s.delivered_crystals==delivered and w.state=="idle" and w.vehicle=="small_digger" and w.get("vehicle_paid_crystals")==1 and w.get("driver",false) and s.staged_seam_remaining(Vector2i(7,12))==4)
	step_until_ticks(200);assert(landed()==4 and s.staged_seams[HOST]==0 and not s.queued.has(HOST) and s.crystals==bank)
	key(KEY_F5);slot=Save.read_slot();assert(slot.state.staged_seams[HOST]==0 and slot.state.piles[FACE].crystal==4 and slot.state.crystals==bank and slot.state.workers[i].vehicle_paid_crystals==1)
	s.staged_seam_yielded.disconnect(on_yield)
	print("M17_DIGGER63_COLD_FOUR_OK restart gaps=",gaps," exact four loose, no balance/credit, unchanged opposite seam, valid F5")
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:
		assert(Campaign.entry("m17",g.completed).unlocked,"requires genuine earned campaign.cfg");await launch_row(16,true);g.set_process(false);g._process(0.);var s=g.sim
		assert(g.current_id=="m17" and s.ore==7 and s.crystals==2 and s.staged_seams=={HOST:4,Vector2i(7,12):4})
		point(PLANT,KEY_3);assert(s.structures.get(PLANT,{}).get("powered",false))
		point(ORE,KEY_1)
		clock_until("earn 1 ore and both initial material types physically",func():return s.ore>=6 and s.crystals>=3 and s.workers.all(func(w):return w.state=="idle"),50.)
		assert(s.ore==6 and s.crystals>=3)
		point(PAD,KEY_4);assert(s.structures.get(PAD,{}).get("powered",false) and s.structures[PAD].kind=="teleport_pad")
		point(SCHOOL,KEY_5);assert(s.structures.get(SCHOOL,{}).get("powered",false) and s.structures[SCHOOL].kind=="support_station")
		var chosen:=-1
		for i in s.workers.size():
			if s.personal_course_options(i,true).get("driver",{}).get("status","")!="ready":continue
			g.world.focus_cell(s.workers[i].cell,8.,-.7);g.world.render(s,0.)
			if click_worker_pixel(i):chosen=i;break
		assert(chosen>=0 and g._selected_miner==chosen)
		var w:Dictionary=s.workers[chosen]
		input_click(g.hud._course_action.get_global_rect().get_center());await process_frame;g._process(0.)
		var button:Button=g.hud._course_keys.driver;assert(button.is_visible_in_tree() and not button.disabled)
		input_click(button.get_global_rect().get_center());await process_frame
		assert(w.state=="training_driver" and w.target==SCHOOL and not w.get("driver",false))
		clock_until("same selected student reaches physical support and graduates",func():return w.get("driver",false) and w.state=="idle",20.)
		assert(s.workers.filter(func(q):return q.get("driver",false)).size()==1)
		print("M17_PAID_DIGGER_DRIVER_OK worker=",chosen," school=",SCHOOL," stock=",s.ore,",",s.crystals)
		# Put only the trained actor at the real pad; then use ordinary
		# paid combined purchase, which picks the closest idle miner.
		for i in s.workers.size():
			if i!=chosen and s.workers[i].cell==PAD:direct(i,Vector2i(1,8))
		direct(chosen,PAD)
		var cost:Array=[s.ore,s.crystals]
		# Actual pad can be clicked from clear side if the student stands
		# on it; if no pixel is selectable choose adjacent staging instead.
		point(PAD,KEY_6)
		assert(w.state=="boarding" and w.boarding_vehicle=="small_digger" and w.boarding_cost==Vector2i(2,1) and [s.ore,s.crystals]==[cost[0]-2,cost[1]-1])
		clock_until("same trained worker mounts paid digger from pad",func():return w.vehicle=="small_digger" and w.state=="idle",8.)
		assert(w.get("driver",false) and w.get("vehicle_paid_crystals")==1 and w.cell==PAD)
		direct(chosen,FACE);await positive_fresh(chosen)
		quit();return
	assert("cold" in a or "old" in a)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var s=g.sim;assert(g.current_id=="m17")
	var i:int=s.workers.find_custom(func(w):return w.vehicle=="small_digger" and w.get("driver",false) and w.get("vehicle_paid_crystals")==1)
	assert(i>=0)
	if "old" in a:
		assert(not s.resource_priority.has("staged_digger"));old_refusal(i)
		key(KEY_F5);assert(not Save.read_slot().state.resource_priority.has("staged_digger"))
		print("M17_DIGGER62_COLD_OK historical genuine save");quit();return
	positive_cold(i);quit()
