extends "res://tests/m17_m19_standard_camera_routes.gd"
# Actual M17 native construction, personal course, paid normal combined
# Small Digger, ordinary path and shoulder-camera forward key. No state seeds.
const PLANT:=Vector2i(3,7)
const PAD:=Vector2i(2,8)
const SCHOOL:=Vector2i(4,8)
const HOST:=Vector2i(7,12)
const NORTH:=Vector2i(7,4)
const FACE:=Vector2i(7,11)
const ORE:=Vector2i(7,6)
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
var events:Array=[]
var notices:Array=[]
var generic:Array=[]
func listen():
	g.sim.staged_seam_yielded.connect(func(p,f,r):if p in [NORTH,HOST]:events.append([g.sim.elapsed_ticks,p,f,r]))
	g.sim.crystal_excavated.connect(func(p):if p.distance_squared_to(NORTH)==1 or p.distance_squared_to(HOST)==1:notices.append([g.sim.elapsed_ticks,p]))
	g.sim.excavation_sound.connect(func(c,p):if p in [NORTH,HOST]:generic.append([c,p]))
func loose(p:Vector2i)->int:
	var n:=0
	for d:Vector2i in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:n+=int(g.sim.piles.get(p+d,{}).get("crystal",0))
	return n
func aim_dir(i:int,d:Vector2i):
	for k in 4:
		if g.world.follow_cursor_direction(i)==d:break
		key(KEY_LEFT)
	assert(g.world.follow_cursor_direction(i)==d)
func guard(stock:Array):
	var s=g.sim
	assert([s.ore,s.crystals,s.delivered_crystals]==stock and not s.stock_lava_ambushes[0].triggered and not s.finished and not s.failed and s.cells[Vector2i(13,10)]=="wall" and not s.auto_collect)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false);g._show_menu();await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:
		await launch_row(16,true);g.set_process(false);g._process(0.);var s=g.sim
		assert(g.current_id=="m17" and s.ore==7 and s.crystals==2 and s.staged_seams=={NORTH:4,HOST:4} and s.resource_priority.get("staged_digger",false))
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
		clock_until("same named student reaches physical support and graduates",func():return w.get("driver",false) and w.state=="idle",20.)
		assert(s.workers.filter(func(q):return q.get("driver",false)).size()==1)
		print("M17_DIGGER62_DRIVER_OK worker=",chosen," school=",SCHOOL," stock=",s.ore,",",s.crystals)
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
		direct(chosen,FACE)
		if not g.hud._auto_button.is_visible_in_tree():
			input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
		assert(g.hud._auto_button.is_visible_in_tree() and s.auto_collect)
		input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(not s.auto_collect)
		for i in s.workers.size():
			if i!=chosen and s.workers[i].cell.distance_squared_to(HOST)==1:direct(i,Vector2i(6,10))
		var stock:Array=[s.ore,s.crystals,s.delivered_crystals];listen()
		# Ordinary top-down LMB orders, no personal or direct-machine command.
		point(NORTH);point(HOST)
		clock_until("ordinary queue picks paid Small Digger at south face and pedestrian at north",func():return w.state=="digging" and w.target==HOST and s.workers.any(func(k):return k.state=="digging" and k.target==NORTH and k.vehicle==""),20.)
		assert(w.cell==FACE and w.get("driver",false) and w.get("vehicle_paid_crystals")==1 and w.path.is_empty())
		var n:int=s.workers.find_custom(func(k):return k.state=="digging" and k.target==NORTH)
		assert(n>=0 and n!=chosen and s.workers[n].vehicle=="")
		# Select the working machine via real visible rig pixel, then enter eye.
		pick_actor(chosen);key(KEY_F3);assert(g.world.view_mode=="eye" and g.world.camera_worker==chosen)
		g._process(0.);g._sync_active_work_foley(0.)
		assert(g._drill_contacts.has(chosen) and g._drill_contacts[chosen].target==HOST and g._drill_contacts[chosen].cue=="drill_heavy_loop" and g._drill_contacts[chosen].audible)
		assert(g._drill_contacts.has(n) and g._drill_contacts[n].target==NORTH)
		var prev:float=w.progress;var t:int=s.elapsed_ticks
		key(KEY_DOWN);assert(w.state=="digging" and w.target==HOST and w.progress==prev and s.elapsed_ticks==t)
		key(KEY_F2);assert(g.world.view_mode=="shoulder" and g.world.camera_worker==chosen)
		clock_until("physical machine first material and walking miner north still cutting",func():return s.staged_seam_remaining(HOST)==3,30.)
		assert(loose(HOST)==1 and events.size()>=1 and events.filter(func(e):return e[1]==HOST).size()==1)
		key(KEY_F1);var north_before:float=s.workers[n].progress
		clock_until("working rig continues after leaving camera",func():return w.progress>.2 and s.staged_seam_remaining(NORTH)==3,30.)
		assert(s.workers[n].state=="digging" and s.workers[n].target==NORTH and loose(NORTH)==1)
		guard(stock);assert(generic.is_empty() and notices==events.map(func(e):return [e[0],e[2]]))
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id=="m17" and slot.state.workers[chosen]==w and slot.state.workers[n]==s.workers[n] and slot.state.staged_seams==s.staged_seams and slot.state.crystals==stock[1])
		print("M17_PAID_SOUTH_PARALLEL_F5_OK driver=",chosen," pedestrian=",n," bank=",stock," tick=",s.elapsed_ticks," events=",events," progress=",w.progress,"/",s.workers[n].progress," north-before=",north_before);quit();return
	assert("cold" in a)
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;var slot:=Save.read_slot();var i:int=s.workers.find_custom(func(w):return w.vehicle=="small_digger" and w.get("driver",false) and w.get("vehicle_paid_crystals")==1)
	assert(g.current_id=="m17" and s.resource_priority.get("staged_digger",false) and i>=0)
	var w:Dictionary=s.workers[i];var n:int=s.workers.find_custom(func(k):return k.target==NORTH and k.state=="digging")
	assert(n>=0 and n!=i and w.target==HOST and w.state=="digging" and w==slot.state.workers[i] and s.workers[n]==slot.state.workers[n] and s.elapsed_ticks==slot.state.elapsed_ticks and s.piles==slot.state.piles and s.staged_seams==slot.state.staged_seams)
	assert(s.staged_seam_remaining(HOST)==3 and s.staged_seam_remaining(NORTH)==3 and loose(HOST)==1 and loose(NORTH)==1)
	var stock:Array=[s.ore,s.crystals,s.delivered_crystals];listen()
	# Cancel precisely the current south order by ordinary LMB while cutting.
	point(HOST);assert(not s.queued.has(HOST) and w.state=="idle" and s.staged_seam_remaining(HOST)==3 and loose(HOST)==1 and s.workers[n].target==NORTH)
	pick_actor(i);key(KEY_F3);aim_dir(i,Vector2i.DOWN)
	assert(g.world.camera_worker==i and g.world.view_mode=="eye")
	key(KEY_DOWN)
	var retreat:=FACE+Vector2i.UP
	assert(w.state=="direct_move" and w.target==retreat)
	clock_until("same paid machine backs away one physical dry edge",func():return w.state=="idle" and w.cell==retreat,10.)
	assert(loose(HOST)==1 and s.staged_seam_remaining(HOST)==3)
	key(KEY_UP);assert(w.state=="direct_move" and w.target==FACE)
	clock_until("same paid machine drives to original face",func():return w.state=="idle" and w.cell==FACE,10.)
	key(KEY_UP);assert(w.target==HOST and s.queued.has(HOST))
	clock_until("machine and pedestrian finish the six remaining physical yields",func():return s.staged_seam_remaining(HOST)==0 and s.staged_seam_remaining(NORTH)==0,70.)
	assert(loose(HOST)==4 and loose(NORTH)==4 and s.cells[HOST]=="rubble" and s.cells[NORTH]=="rubble" and w.vehicle=="small_digger")
	assert(events.filter(func(e):return e[1]==HOST).map(func(e):return e[3])==[2,1,0] and events.filter(func(e):return e[1]==NORTH).map(func(e):return e[3])==[2,1,0] and generic.is_empty() and notices==events.map(func(e):return [e[0],e[2]]))
	guard(stock)
	key(KEY_F1);key(KEY_F5);var end:=Save.read_slot();assert(end.state.staged_seams[HOST]==0 and end.state.staged_seams[NORTH]==0 and end.state.crystals==stock[1])
	print("M17_PAID_SOUTH_EIGHT_LOOSE_OK exact 4+4 bank unchanged ",stock," actual cancel/retreat/reapproach/direct drill, remaining yields=",events," tick=",s.elapsed_ticks);quit()
