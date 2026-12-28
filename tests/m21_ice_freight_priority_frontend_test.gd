extends "res://tests/m18_light_freight_frontend_test.gd"
const NETWORK:=Vector2i(2,8)
const CLINIC21:=Vector2i(1,8)
const PAD21:=Vector2i(1,9)
const SERVICE:=Vector2i(2,7)
func ship21():
	key(KEY_1);input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
	var b:Button=g.hud._tools.vehicle_empty_truck[0];assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;await point_preserving_mode(PAD21)
func person(i:int,p:Vector2i):
	key(KEY_F1);key(KEY_1);var chosen:=false
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8]:
		g.world.focus_cell(g.sim.workers[i].cell,8.,yaw);g.world.render(g.sim,0.)
		if click_worker_pixel(i):chosen=true;break
	assert(chosen and g._selected_miner==i)
	g.world.focus_cell(p,8.,-.7);g.world.render(g.sim,0.);var at:=screen_cell(p);assert(at.is_finite());right_click(at);await process_frame
	var w:Dictionary=g.sim.workers[i];assert(w.state=="direct_move");clock_until("worker arrives "+str(p),func():return w.cell==p and w.state=="idle",45.)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(20,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m21" and s.resource_priority.has("ice_pickup_watch"))
	if "fresh" in a:
		await auto(false);await point_lake(NETWORK,KEY_1)
		clock_until("real shovel and two rubble layers",func():return s.cells[NETWORK]=="floor",30.)
		var blocked:int=s.workers.find_custom(func(w):return w.cell==NETWORK)
		if blocked>=0:await person(blocked,Vector2i(1,10))
		await point_lake(NETWORK,KEY_2);assert(s.roads[NETWORK] and s.structures[CLINIC21].powered and s.structures[PAD21].powered)
		await ship21();assert(hull("small_truck")!=s.NONE and s.crystals==4)
		await crew("small_truck");clock_until("driver trained at real school and boards the paid truck",func():return ix("small_truck")>=0,65.)
		var driver:=ix("small_truck");assert(s.workers[driver].driver and s.workers[driver].get("independent_driver",false))
		await point_lake(SERVICE,KEY_5);assert(s.structures.get(SERVICE,{}).get("powered",false) and s.building_return_value(SERVICE)==Vector2i(2,1),s.message)
		await drive(driver,SERVICE)
		key(KEY_F5);assert(Save.read_slot().state.workers==s.workers);print("M21_PAID_ICE_TRUCK_STAGED t=",s.elapsed_ticks," mon=",s.monsters[0]," stock=",s.crystals," crew=",s.workers.map(func(w):return [w.cell,w.state]));quit();return
	var driver:=ix("small_truck")
	assert(driver>=0 and s.active_worker_count()==7 and s.delivered_crystals==0 and s.crystals==(4 if "win" in a else 3))
	if "expose" in a or "early" in a:
		await drive(driver,NETWORK)
		await point_lake(SERVICE,KEY_1);assert(g._selected_structure==SERVICE)
		var b:Button=g.hud._return_action;assert(b.is_visible_in_tree() and not b.disabled,s.building_return_error(SERVICE))
		input_click(b.get_global_rect().get_center());await process_frame
		var dialog:Window=g._evacuation_dialog;assert(dialog.visible)
		var yes:Button=dialog.get_ok_button();input_click(Vector2(dialog.position)+yes.get_global_transform_with_canvas()*(yes.size/2.));await process_frame;await process_frame;g._process(0.)
		assert(not s.structures.has(SERVICE) and s.piles[SERVICE]=={"ore":2,"crystal":1,"return_crystal":1} and s.structures[CLINIC21].powered)
		await drive(driver,Vector2i(5,9) if "early" in a else SERVICE)
		key(KEY_1)
		if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
		var ore:Button=g.hud._resource_priority_buttons.toggle_ore;assert(ore.is_visible_in_tree() and not ore.disabled)
		input_click(ore.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(not s.auto_collect and not s.resource_priority.ore_enabled)
		if "early" in a:
			clock_until("ice in prior tile before nearest foot claim",func():return s.monsters[0].cell==Vector2i(2,5) and s.monsters[0].next==Vector2i(2,6),55.)
			assert(not s.ice_watches_crystal(SERVICE))
			await auto(true)
			clock_until("initially safe foot claim is partway along a physical edge",func():return s.workers.any(func(w):return w.vehicle=="" and w.state=="collecting" and w.pile_cell==SERVICE and w.pos!=Vector2(w.cell)),4.)
			var walker:int=s.workers.find_custom(func(w):return w.vehicle=="" and w.state=="collecting" and w.pile_cell==SERVICE)
			key(KEY_F5);assert(walker>=0 and Save.read_slot().state.workers[walker]==s.workers[walker]);print("M21_BEFORE_EXPOSURE_WALKING t=",s.elapsed_ticks," walker=",walker," pos=",s.workers[walker].pos," truck=",s.workers[driver].cell);quit();return
		assert(s.workers[driver].cell==SERVICE)
		clock_until("ice actually enters salvage pile's edge",func():return s.monsters[0].state=="roaming" and s.monsters[0].next==SERVICE,55.)
		assert(s.ice_watches_crystal(SERVICE) and s.monsters[0].cell==Vector2i(2,6) and s.workers[driver].cargo_units.is_empty() and not s.finished)
		key(KEY_F5);assert(Save.read_slot().state.monsters==s.monsters);print("M21_ICE_TRUCK_COLD_RACE t=",s.elapsed_ticks," edge=",s.monsters[0].pos," bank=",s.crystals);quit();return
	if "win" in a:
		assert(s.auto_collect and not s.resource_priority.ore_enabled and s.structures[CLINIC21].powered and s.piles[SERVICE].ore==2)
		for p in [Vector2i(10,6),Vector2i(21,3)]:
			await point_lake(p,KEY_1)
			clock_until("natural gallery opening "+str(p),func():return s.cells[p] in ["floor","rubble"],90.)
		for wave in 160:
			if s.finished or s.failed:break
			var options:Array=[]
			for p:Vector2i in s.revealed:
				if s.cells[p]=="crystal" and not s.queued.has(p) and s._route(s.base,p,true)!=null:options.append(p)
			options.sort_custom(func(x,y):return x.distance_squared_to(s.base)<y.distance_squared_to(s.base))
			for p:Vector2i in options.slice(0,maxi(0,10-s.queued.size())):await point_lake(p,KEY_1)
			for j in 160:g._process(1./30.);frame+=1
		assert(s.finished and not s.failed and s.crystals>=40 and s.active_worker_count()==7 and s.workers[driver].vehicle=="small_truck" and s.piles[SERVICE].ore==2)
		print("M21_ICE_FREIGHT_WHOLE_WIN bank=",s.crystals," mined=",s.delivered_crystals," air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit();return
	if "receipt" in a:
		assert(s.workers[driver].cargo_units==["crystal"] and s.workers[driver].get("refund_crystals",0)==1 and s.piles[SERVICE].ore==2)
		var receipts:Array=[];s.truck_unloaded.connect(func(n,units,_when):receipts.append([n,units.duplicate()]))
		clock_until("real paid truck delivers recovered crystal",func():return receipts.size()==1,22.)
		assert(receipts==[[driver,["crystal"]]] and s.crystals==4 and s.delivered_crystals==0 and s.active_worker_count()==7 and s.piles[SERVICE]=={"ore":2,"crystal":0} and not s.finished)
		key(KEY_F5);assert(Save.read_slot().state.crystals==4)
		print("M21_ICE_TRUCK_REAL_REFUND_RECEIPT t=",s.elapsed_ticks," bank=",s.crystals," mined=",s.delivered_crystals);quit();return
	if "disengage" in a:
		var widx:int=s.workers.find_custom(func(w):return w.vehicle=="" and w.state=="collecting" and w.pile_cell==SERVICE)
		assert(widx>=0 and s.auto_collect and not s.ice_watches_crystal(SERVICE))
		var snap:=false;var witness:=[]
		for n in 90:
			var w:Dictionary=s.workers[widx];var before:Vector2=w.pos;var origin:Vector2i=w.cell;var prior:String=w.state;var leg:Vector2i=w.path.front() if not w.path.is_empty() else origin
			g._process(1./30.);frame+=1
			assert(w.pos.distance_to(before)<.12,"no teleport while reassigning")
			if prior=="collecting" and w.state=="direct_move" and s.ice_watches_crystal(SERVICE):
				snap=true;witness=[s.elapsed_ticks,before,w.pos,origin,leg];assert(w.pile_cell==s.NONE and w.path==[leg] and w.target==leg and s.workers[driver].state=="collecting" and s.workers[driver].pile_cell==SERVICE);break
		assert(snap,str([s.workers[widx],s.monsters[0],s.workers[driver],s.piles]));print("M21_WATCH_REASSIGNED_WITHOUT_SNAP ",witness);quit();return
	assert(s.ice_watches_crystal(SERVICE) and s.piles[SERVICE].crystal==1 and not s.auto_collect)
	if "off" in a:
		clock_until("unclaimed ground crystal physically taken",func():return s.piles[SERVICE].crystal==0,7.)
		assert(s.piles[SERVICE]=={"ore":2,"crystal":0} and s.delivered_crystals==0 and s.crystals==3 and s.workers[driver].cargo_units.is_empty() and not s.monsters[0].repelled and not s.finished)
		print("M21_ICE_BEATS_IDLE_TRUCK_REAL_LOSS t=",s.elapsed_ticks);quit();return
	await auto(true)
	clock_until("actual truck secures the contested mineral",func():return s.workers[driver].cargo_units==["crystal"],4.)
	assert(s.workers[driver].get("refund_crystals",0)==1 and s.piles[SERVICE]=={"ore":2,"crystal":0} and s.crystals==3 and s.delivered_crystals==0 and not s.monsters[0].repelled)
	key(KEY_F5);assert(Save.read_slot().state.workers[driver]==s.workers[driver])
	print("M21_TRUCK_COLLECTS_AHEAD_OF_ICE t=",s.elapsed_ticks," truck=",s.workers[driver].cell," ice=",s.monsters[0].pos);quit()
