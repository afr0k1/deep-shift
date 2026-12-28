extends "res://tests/m13_recruit_air_frontend_test.gd"
# Real earned menu, no synthetic nutrition, ordinary selection and physical food.
func mouse_btn(p:Vector2,down:bool):
	var e:=InputEventMouseButton.new();e.position=p;e.global_position=p;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;root.push_input(e,true)
func empty_corner(p:Vector2)->bool:
	if g.world._is_crew_pointer_blocked(p):return false
	var c:Vector2i=g.world._pick(p)
	return g.world._pick_miner(p,g.world._pick_distance_sq)<0 and g.world._pick_vehicle(p,g.world._pick_distance_sq,c)<0 and (not g.world.kinds.has(c) or not g.sim.revealed.has(c) or (g.sim.cells.get(c)=="floor" and not g.sim.structures.has(c) and not g.sim.roads.has(c) and not g.sim.construction_sites.has(c)))
func drag_group(want:Array,excluded:int=4)->Array:
	key(KEY_1)
	g.world.focus_cell(Vector2i(3,8),8.,-.7);g.world.render(g.sim,0.)
	for angle in 12:
		var b:=Rect2(g.world.cam.unproject_position(g.world.miners[want[0]].global_position+Vector3.UP*.42),Vector2.ZERO)
		for i:int in want:b=b.expand(g.world.cam.unproject_position(g.world.miners[i].global_position+Vector3.UP*.42))
		for margin in [Vector2(12,12),Vector2(22,18),Vector2(32,26),Vector2(45,34),Vector2(60,40)]:
			var start:Vector2=b.position-margin;var end:Vector2=b.end+margin
			if not Rect2(260,100,740,440).has_point(start) or not Rect2(260,100,740,440).has_point(end):continue
			if not empty_corner(start) or g.world._is_crew_pointer_blocked(end):continue
			mouse_btn(start,true)
			if not g.world._crew_box_pending:continue
			var motion:=InputEventMouseMotion.new();motion.position=end;motion.relative=end-start;motion.button_mask=MOUSE_BUTTON_MASK_LEFT;root.push_input(motion,true)
			mouse_btn(end,false)
			var selected:Array=g.world.crew_box_indices.duplicate()
			print("actual group gesture ",angle," box=",start," ",end," -> ",selected)
			if want.all(func(i):return selected.has(i)) and not selected.has(excluded):return selected
		key(KEY_Q);g.world.render(g.sim,0.)
	assert(false,"native box did not select specified visible team");return []
func choose_food(i:int):
	g.world.focus_cell(g.sim.workers[i].cell,8.,-.7);g.world.render(g.sim,0.)
	assert(select_worker(i) and g._selected_miner==i)
func start_move(i:int,c:Vector2i):
	choose_food(i);g.world.focus_cell(c,8.,-.7);g.world.render(g.sim,0.);var pt:=screen_cell(c)
	for look in 12:
		if pt.is_finite() and not g.world._is_crew_pointer_blocked(pt):break
		key(KEY_Q);g.world.render(g.sim,0.);pt=screen_cell(c)
	assert(pt.is_finite() and not g.world._is_crew_pointer_blocked(pt))
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_RIGHT;e.position=pt;e.pressed=pressed;root.push_input(e,true)
	assert(g.sim.workers[i].state=="direct_move" and g.sim.workers[i].target==c)
func real_move(i:int,c:Vector2i):
	await start_move(i,c)
	clock_until("worker "+str(i)+" actual relocation "+str(c),func():return g.sim.workers[i].cell==c and g.sim.workers[i].state=="idle",20.)
func no_auto():
	if not g.hud._auto_button.is_visible_in_tree():
		input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
	assert(g.hud._auto_button.is_visible_in_tree() and g.sim.auto_collect)
	input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(not g.sim.auto_collect)
func go():
	await setup();var a:=OS.get_cmdline_user_args()
	if "fresh" in a:
		await launch_row(12,true);g.set_process(false);g._process(0.)
		var s=g.sim
		assert(g.current_id=="m13" and s.food_enabled and s.workers.size()==5)
		await no_auto()
		cell(PLANT,KEY_3);cell(AIR,KEY_5);assert(s.structures[AIR].powered)
		# Preserve a real non-selected hungry worker away from the others.
		await real_move(4,Vector2i(8,9))
		for f in 300:g._process(1./30.)
		assert(s.workers[4].nutrition<.96)
		var btn:Button=g.hud._main_recruit_button;assert(btn.is_visible_in_tree() and not btn.disabled)
		input_click(btn.get_global_rect().get_center());await process_frame
		clock_until("sixth real worker teleports only now",func():return s.workers.size()==6,5.)
		assert(s.workers[5].nutrition>.995 and s.workers.slice(0,5).all(func(w):return w.nutrition<.98))
		# The body positions are moved by real previous orders, not selection state.
		var group:=drag_group([1,3,5])
		assert(group.has(1) and group.has(3) and group.has(5) and not group.has(4) and g._selected_miner<0)
		var snapshots:Array=s.workers.duplicate(true);var stock:Array=[s.ore,s.crystals,s.delivered_crystals];var tick:int=s.elapsed_ticks
		assert(s.workers==snapshots and s.elapsed_ticks==tick and [s.ore,s.crystals,s.delivered_crystals]==stock)
		if "old" in a:
			assert(not g.hud._food_action.is_visible_in_tree(),"historical group has no food action")
			# Historical F5 remains a normal food-enabled slot.
			key(KEY_F5);var slot:=Save.read_slot()
			assert(slot.mission_id=="m13" and slot.state.workers==s.workers)
			choose_food(0);assert(g.hud._food_action.is_visible_in_tree() and not g.hud._food_action.disabled)
			input_click(g.hud._food_action.get_global_rect().get_center());await process_frame;g._process(0.)
			assert(s.workers[0].state=="feeding" and s.workers[1].state!="feeding")
			clock_until("old single miner physically arrives and eats",func():return s.workers[0].state=="idle" and s.workers[0].nutrition>.995,25.)
			assert(s.workers[1].nutrition<.98 and s.workers[4].nutrition<.98 and [s.ore,s.crystals,s.delivered_crystals]==stock and not s.finished and not s.failed)
			print("M13_GROUP_MEAL_OLD_ABSENT_OK group=",group," tick=",tick," bank=",stock," single miner physically fed");quit();return
		await group_order(group);return
	var s0:=Save.read_slot()
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;assert(g.current_id=="m13" and s.food_enabled and s.structures[AIR].powered)
	if "busy" in a:
		assert(s.workers==s0.state.workers and s.elapsed_ticks==s0.state.elapsed_ticks)
		await busy_case();return
	if "historical" in a:
		assert(s.workers==s0.state.workers and s.elapsed_ticks==s0.state.elapsed_ticks)
		var historical:=drag_group([1,3,5]);await group_order(historical);return
	assert("cold" in a)
	assert(s.workers==s0.state.workers and s.elapsed_ticks==s0.state.elapsed_ticks and s.piles==s0.state.piles and g.world.crew_box_indices.is_empty())
	var diners:Array=[]
	for i in s.workers.size():
		if s.workers[i].state=="feeding":diners.append(i)
	assert(diners.has(1) and diners.has(3) and diners.size()>=2 and not diners.has(4) and not diners.has(5))
	var stock:Array=[s.ore,s.crystals,s.delivered_crystals]
	var elapsed:int=s.elapsed_ticks
	var before:Array=s.workers.map(func(w):return w.nutrition)
	key(KEY_SPACE)
	for f in 45:g._process(1./30.)
	assert(s.elapsed_ticks==elapsed and s.workers==s0.state.workers);key(KEY_SPACE)
	var ate:=[];var bite_events:=[]
	s.creature_audio_event.connect(func(c,p):if c=="miner_bite":bite_events.append(p))
	for f in 1200:
		if diners.all(func(i):return ate.has(i)):break
		g._process(1./30.);frame+=1
		for i:int in diners:
			if s.workers[i].state=="idle" and s.workers[i].nutrition>=.995 and not ate.has(i):
				assert(s.workers[i].cell.distance_squared_to(AIR)==1 and s.workers[i].nutrition>before[i])
				ate.append(i)
	assert(diners.all(func(i):return ate.has(i)) and not ate.has(4) and not ate.has(5))
	for i in s.workers.size():
		if not diners.has(i):assert(s.workers[i].state!="feeding" and s.workers[i].nutrition<before[i])
	assert([s.ore,s.crystals,s.delivered_crystals]==stock and is_equal_approx(s.oxygen_rate(),0. if s.oxygen_remaining>=s.oxygen_capacity else .8) and not s.finished and not s.failed)
	key(KEY_F5);var done:=Save.read_slot();assert(done.state.workers==s.workers)
	print("M13_GROUP_MEAL_COLD_OK real served ",ate," unaffected full arrival/outside, stock ",stock," air=",s.oxygen_remaining," bite=",bite_events," ticks ",elapsed,"→",s.elapsed_ticks)
	if "win" in a:await finish_m13()
	quit()
func group_order(group:Array):
	var s=g.sim;var eligible:Array=group.filter(func(i):return s.workers[i].state=="idle" and s.workers[i].nutrition<.98 and s.can_feed_worker(i))
	assert(eligible.has(1) and eligible.has(3) and not eligible.has(4) and not eligible.has(5))
	var stock:Array=[s.ore,s.crystals,s.delivered_crystals]
	var button:Button=g.hud._food_action
	# Ordinary power controls and real group drag must display zero eligible.
	cell(AIR,KEY_1);await process_frame
	input_click(g.hud._power_action.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(not s.structures[AIR].powered)
	group=drag_group([1,3,5]);g._process(0.)
	assert(button.is_visible_in_tree() and button.disabled)
	var frozen:Array=s.workers.duplicate(true)
	input_click(button.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(s.workers==frozen)
	cell(AIR,KEY_1);await process_frame
	input_click(g.hud._power_action.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(s.structures[AIR].powered)
	group=drag_group([1,3,5]);g._process(0.)
	assert(button.is_visible_in_tree() and not button.disabled)
	eligible=group.filter(func(i):return s.workers[i].state=="idle" and s.workers[i].nutrition<.98 and s.can_feed_worker(i))
	assert(eligible.has(1) and eligible.has(3) and not eligible.has(4) and not eligible.has(5))
	var before:Array=s.workers.duplicate(true)
	var label:String=button.text;assert(label=="Покормить %d/%d"%[eligible.size(),group.size()])
	input_click(button.get_global_rect().get_center());await process_frame;g._process(0.)
	for i in s.workers.size():
		if eligible.has(i):
			assert(s.workers[i].state=="feeding" and s.workers[i].target==AIR and s.workers[i].nutrition==before[i].nutrition)
		else:assert(s.workers[i]==before[i])
	assert([s.ore,s.crystals,s.delivered_crystals]==stock and not s.finished and not s.failed and is_equal_approx(s.oxygen_rate(),0. if s.oxygen_remaining>=s.oxygen_capacity else .8))
	var tick:int=s.elapsed_ticks
	# Keep a true mid-courier stage, before either meal award.
	clock_until("both selected actual dinners travelling",func():return s.elapsed_ticks>=tick+4,3.)
	assert(eligible.all(func(i):return s.workers[i].state=="feeding" and s.workers[i].nutrition<.98))
	assert(eligible.any(func(i):return s.workers[i].pos!=before[i].pos or s.workers[i].progress>0.))
	key(KEY_F5);var slot:=Save.read_slot()
	assert(slot.mission_id=="m13" and slot.state.workers==s.workers and slot.state.elapsed_ticks==s.elapsed_ticks)
	print("M13_GROUP_MEAL_PHYSICAL_F5_OK eligible=",eligible," selected=",group," label=",label," stock=",stock," tick=",s.elapsed_ticks," positions=",eligible.map(func(i):return s.workers[i].pos));quit()


# Actual queued work and actual picked-up cargo cannot be taken by the
# group. Use the same authentic historical idle checkpoint; no seeded jobs.
func busy_case():
	var s=g.sim
	var ore:=Vector2i(5,10)
	assert(s.cells[ore]=="ore" and s.revealed.has(ore) and not s.auto_collect)
	g.world.focus_cell(ore,8.,-.7);g.world.render(s,0.)
	cell(ore,KEY_1)
	clock_until("actual miner 3 works on adjacent ore seam",func():return s.workers[3].state=="digging" and s.workers[3].target==ore and s.workers[3].progress>.02,8.)
	var group:=drag_group([1,3,5]);g._process(0.)
	assert(group.has(1) and group.has(3) and group.has(5))
	var button:Button=g.hud._food_action
	var ready:Array=group.filter(func(i):return s.group_food_state(i)=="ready" and s.can_feed_worker(i))
	assert(ready.has(1) and not ready.has(3) and s.group_food_state(3)=="busy")
	assert(button.is_visible_in_tree() and not button.disabled and button.text=="Покормить %d/%d"%[ready.size(),group.size()])
	var before:Dictionary=s.workers[3].duplicate(true)
	input_click(button.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(s.workers[3]==before and s.queued.has(ore) and s.workers[1].state=="feeding")
	clock_until("same working miner 3 releases genuine ore",func():return s.cells[ore] in ["floor","rubble"] and s.piles.get(ore,{}).get("ore",0)>0 and s.workers[3].state=="idle",25.)
	assert(s.workers[3].vehicle=="" and s.piles[ore].ore>0)
	# Let the genuine late arrival acquire enough appetite before the next pickup.
	clock_until("sixth real worker naturally becomes hungry",func():return s.workers[5].nutrition<.975 and s.workers[5].state=="idle",15.)
	# Selected pickup via actual Shift+RMB, then box-scan while carrying.
	choose_food(3)
	g.world.focus_cell(ore,8.,-.7);g.world.render(s,0.)
	var at:=screen_cell(ore)
	for k in 12:
		if at.is_finite() and not g.world._is_crew_pointer_blocked(at):break
		key(KEY_Q);g.world.render(s,0.);at=screen_cell(ore)
	assert(at.is_finite() and not g.world._is_crew_pointer_blocked(at))
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=at;e.global_position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.shift_pressed=true;e.pressed=down;root.push_input(e,true)
	assert(s.workers[3].state=="collecting" and s.workers[3].pile_cell==ore and s.workers[3].pile_kind=="ore")
	clock_until("same real ore carrier in transit with one ore",func():return s.workers[3].state=="hauling" and s.workers[3].cargo=="ore",12.)
	# Another real idle hungry miner (5) now eligible if long enough;
	# otherwise use worker 2, whose appetite predates the new recruit.
	var other:int=5
	assert(s.group_food_state(other)=="ready" and s.can_feed_worker(other))
	var hauling_group:=drag_group([3,other]);g._process(0.)
	assert(hauling_group.has(3) and hauling_group.has(other) and s.group_food_state(3)=="busy")
	var available:Array=hauling_group.filter(func(i):return s.group_food_state(i)=="ready" and s.can_feed_worker(i))
	assert(available.has(other) and not available.has(3) and button.is_visible_in_tree() and not button.disabled)
	before=s.workers[3].duplicate(true)
	var bank:int=s.ore
	input_click(button.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(s.workers[3]==before and s.ore==bank and s.workers[other].state=="feeding")
	clock_until("original ore carrier actually deposits only after travel",func():return s.workers[3].cargo.is_empty() and s.ore==bank+1,20.)
	assert(s.ore==bank+1 and not s.finished and not s.failed)
	print("M13_GROUP_MEAL_BUSY_CARGO_SAFE_OK real ore cut stays with3, same carrier retained and one actual ore received, group ",hauling_group," eligible ",available);quit()

# Completes the same real post-meal expedition through ordinary camera
# orders and physical bank receipts, no extra resources or reset.
func finish_point(c:Vector2i,k:=KEY_1):
	key(k)
	for i in 95:
		var p:Vector2=g.world.cam.unproject_position(Vector3(c.x,.5,c.y))
		if Rect2(330,120,570,360).has_point(p):break
		if p.x<330:key(KEY_LEFT)
		elif p.x>900:key(KEY_RIGHT)
		elif p.y<120:key(KEY_UP)
		else:key(KEY_DOWN)
		g.world.render(g.sim,0.)
	for rotation in 12:
		if screen_cell(c).is_finite():break
		key(KEY_Q);g.world.render(g.sim,0.)
	if screen_cell(c).is_finite():cell(c,k)
	else:print("OCCLUDED this pass ",c)

func finish_m13():
	var s=g.sim
	assert(s.crystals==0 and s.active_worker_count()==6 and s.structures[AIR].powered)
	if not g.hud._auto_button.is_visible_in_tree():
		input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
	assert(g.hud._auto_button.is_visible_in_tree() and not s.auto_collect)
	input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(s.auto_collect)
	finish_point(Vector2i(10,7))
	clock_until("natural middle gate opened after meals",func():return s.cells[Vector2i(10,7)] in ["floor","rubble"],45.)
	finish_point(Vector2i(19,5),KEY_9)
	clock_until("natural eastern gate opened",func():return s.cells[Vector2i(19,5)] in ["floor","rubble"],60.)
	var before_last:=false
	var receipt_count:=[0]
	s.depot_crystal_delivered.connect(func(_p):receipt_count[0]+=1)
	for wave in 160:
		if s.finished or s.failed:break
		var choices:Array=[]
		for c in s.revealed:
			if s.cells[c]=="crystal" and c not in s.queued and s._route(s.base,c,true)!=null:choices.append(c)
		choices.sort_custom(func(a,b):return a.distance_squared_to(s.base)<b.distance_squared_to(s.base))
		for c in choices.slice(0,maxi(0,8-s.queued.size())):finish_point(c)
		for step in 90:
			if s.finished or s.failed:break
			g._process(1./30.);frame+=1
			if not before_last and s.crystals==19:
				assert(not s.finished and not g.hud._victory.visible and s.oxygen_remaining>0.)
				before_last=true;key(KEY_F5);var slot:=Save.read_slot()
				assert(slot.state.crystals==19 and slot.state.oxygen_remaining==s.oxygen_remaining)
	assert(before_last and s.finished and not s.failed and s.crystals==20 and s.oxygen_remaining>0. and s.active_worker_count()==6 and s.structures[AIR].powered)
	print("M13_GROUP_MEAL_REAL_WIN_OK 19→20 physically deposited, receipts=",receipt_count[0]," mined=",s.delivered_crystals," air=",s.oxygen_remaining," support powered tick=",s.elapsed_ticks)
