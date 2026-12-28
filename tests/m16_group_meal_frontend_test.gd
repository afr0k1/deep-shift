extends "res://tests/m17_m19_standard_camera_routes.gd"
# Authentic M16 entry from previously earned campaign.cfg. All physical
# preparation, including food, cargo and movement, uses native commands.
const PLANT:=Vector2i(2,8)
const SCHOOL:=Vector2i(2,7)
const PASS:=Vector2i(13,8)
const WEST:=Vector2i(12,8)
const EAST:=Vector2i(14,8)
const CARGO_HOST:=Vector2i(11,6)
const CARGO_FACE:=Vector2i(12,6)
func choose(i:int):
	key(KEY_F1);key(KEY_1)
	g.world.focus_cell(g.sim.workers[i].cell,8.,-.7);g.world.render(g.sim,0.)
	assert(click_worker_pixel(i) and g._selected_miner==i)
func direct(i:int,c:Vector2i):
	choose(i)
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
func tile(c:Vector2i,code:Key):
	g.world.focus_cell(c,8.,-.7);g.world.render(g.sim,0.);cell(c,code)
func charge():
	tile(PLANT,KEY_1);await process_frame
	var b:Button=g.hud._energy_action
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
	clock_until("real stored crystal carried into plant",func():return g.sim.structures[PLANT].powered,15.)
func drag(a:Vector2,b:Vector2):
	for mode in ["down","move","up"]:
		if mode=="move":
			var e:=InputEventMouseMotion.new();e.position=b;e.relative=b-a;e.button_mask=MOUSE_BUTTON_MASK_LEFT;root.push_input(e,true)
		else:
			var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=a if mode=="down" else b;e.pressed=(mode=="down");root.push_input(e,true)
func visible_body(i:int)->Vector2:
	for h in [.42,.6,.23]:
		var p:Vector2=g.world.cam.unproject_position(g.world.miners[i].global_position+Vector3.UP*h)
		if g.world._is_crew_pointer_blocked(p):continue
		g.world._pick(p)
		if g.world._pick_miner(p,g.world._pick_distance_sq,i)==i:return p
	return Vector2.INF
func group(ids:Array,focus:Vector2i)->bool:
	key(KEY_F1);key(KEY_1)
	ids.sort()
	for angle in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(focus,8.,angle);g.world.render(g.sim,0.)
		var points:Array=ids.map(func(i):return visible_body(i))
		if points.any(func(p):return not p.is_finite()):continue
		var box:=Rect2(points[0],Vector2.ZERO)
		for p in points:box=box.expand(p)
		for margin in [18,24,32,40,52,64]:
			var r:=box.grow(margin)
			if not root.get_visible_rect().grow(-5.).encloses(r):continue
			# Start from an actual empty floor, not another miner/structure
			# nor an ore/wall click that could generate unintended work.
			var a:Vector2=r.position;var b:Vector2=r.end
			if g.world._is_crew_pointer_blocked(a) or g.world._is_crew_pointer_blocked(b):continue
			var at:Vector2i=g.world._pick(a)
			if g.sim.cells.get(at)!="floor" or g.sim.structures.has(at) or g.sim.construction_sites.has(at) or g.sim.piles.has(at) or g.sim.roads.has(at) or not g.sim.revealed.has(at) or g.world._pick_miner(a,g.world._pick_distance_sq)>=0:continue
			drag(a,b)
			var actual:Array=g.world.crew_box_indices.duplicate();actual.sort()
			if actual==ids:return true
	return false
func food_button(expected:String,reasons:Array)->Button:
	g._process(0.)
	var button:Button=g.hud._food_action
	assert(button.is_visible_in_tree() and button.text==expected,str([button.text,button.tooltip_text,g.world.crew_box_indices]))
	for reason in reasons:assert(button.tooltip_text.contains(reason),button.tooltip_text)
	assert(button.disabled==expected.begins_with("Покормить 0/"))
	return button
func renew_power():
	var s=g.sim
	if s.structures[PLANT].powered:
		clock_until("natural charge exhaustion",func():return not s.structures[PLANT].powered,28.)
	clock_until("spent courier reaches depot",func():return not s.spent_at_station.has(PLANT) and not s.workers.any(func(w):return w.state in ["spent_pickup","spent_return"]),20.)
	await charge()
func cold_route():
	var saved:=Save.read_slot()
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	var s=g.sim
	assert(g.current_id=="m16" and g.world.crew_box_indices.is_empty())
	var local:int=s.workers.find_custom(func(w):return w.state=="feeding" and w.target==SCHOOL)
	assert(local==0 and s.workers[local]==saved.state.workers[local] and s.workers[local].progress>.2)
	var remote:=1;var carrier:=2;var other:=4
	assert(s.workers[remote].cell==EAST and not s.can_feed_worker(remote) and s.cells[PASS]=="wall")
	# Group of two visible hungry eastern workers still has no surveyed
	# connection. A disabled action cannot touch either of them.
	assert(group([remote,3],Vector2i(15,8)))
	var b:=food_button("Покормить 0/2",["Нет пути: 2"])
	var before:Array=[s.workers.duplicate(true),s.revealed.duplicate(true),s.elapsed_ticks,s.crystals]
	input_click(b.get_global_rect().get_center());await process_frame
	assert(before==[s.workers,s.revealed,s.elapsed_ticks,s.crystals])
	# Get the ready western colleague beside the returning diner without
	# setting anyone's hunger. Catch the actual bite finishing, so the first
	# person is full while the second remains hungry.
	assert(s.workers[other].state=="idle")
	direct(other,Vector2i(4,7))
	clock_until("cold actual first diner finishes",func():return s.workers[local].state=="idle" and s.workers[local].nutrition>=.98,5.)
	assert(s.group_food_state(local)=="full" and s.group_food_state(other)=="ready")
	assert(group([local,other],Vector2i(3,7)),str(s.workers.map(func(w):return [w.cell,w.state,w.nutrition])))
	b=food_button("Покормить 1/2",["Сыты: 1"])
	var full:Dictionary=s.workers[local].duplicate(true)
	input_click(b.get_global_rect().get_center());await process_frame
	assert(s.workers[local]==full and s.workers[other].state=="feeding")
	clock_until("only hungry second westerner eats",func():return s.workers[other].state=="idle" and s.workers[other].nutrition>=.995,9.)
	print("M16_MEAL64_FULL_SKIP_OK first diner full and unchanged; second physically fed")
	# The remote worker cannot be fed by force. Open the genuine divider,
	# refresh a real battery, then prove two workers can be grouped while
	# the committed driller keeps precisely its current work.
	tile(PASS,KEY_1)
	clock_until("actual central divider opens",func():return s.cells[PASS] in ["floor","rubble"],18.)
	assert(s._route(s.workers[remote].cell,s.base,false)!=null)
	await renew_power()
	var busy:=3
	assert(s.workers[busy].state=="idle" and s.workers[remote].state=="idle")
	direct(busy,Vector2i(14,7))
	tile(Vector2i(14,6),KEY_1)
	clock_until("actual east worker drilling adjacent crystal",func():return s.workers[busy].state=="digging" and s.workers[busy].progress>.12,8.)
	assert(s.can_feed_worker(remote) and s.group_food_state(busy)=="busy")
	assert(group([remote,busy],Vector2i(14,8)),str(s.workers.map(func(w):return [w.cell,w.state])))
	b=food_button("Покормить 1/2",["Заняты: 1"])
	var job:Dictionary=s.workers[busy].duplicate(true);var stock:int=s.crystals
	var fog:Dictionary=s.revealed.duplicate(true)
	input_click(b.get_global_rect().get_center());await process_frame
	assert(s.workers[busy]==job and s.workers[remote].state=="feeding" and s.workers[remote].target==SCHOOL and s.crystals==stock and s.revealed==fog)
	clock_until("originally isolated east miner physically eats",func():return s.workers[remote].state=="feeding" and s.workers[remote].progress>.15,15.)
	assert((s.workers[remote].cell-SCHOOL).length_squared()==1 and s.workers[remote].nutrition<.98 and s.cells[Vector2i(14,6)] in ["floor","rubble"])
	clock_until("originally isolated east miner finishes meal",func():return s.workers[remote].state=="idle" and s.workers[remote].nutrition>=.995,5.)
	key(KEY_F5);assert(Save.read_slot().state.workers[remote].nutrition>=.995)
	print("M16_MEAL64_OPEN_GATE_OK same previously isolated worker ate; busy driller retained job, no synthetic food or stock")
	# Group semantics also have the positive multi-recipient case: two
	# independently hungry walkers with actual routes, not merely one
	# eligible person in a larger frame.
	assert(s.workers[2].state=="idle" and s.workers[5].state=="idle")
	direct(2,Vector2i(5,6));direct(5,Vector2i(6,6))
	if float(s.station_charge.get(PLANT,0.))<4.:await renew_power()
	if s.workers[2].cell!=Vector2i(5,6):direct(2,Vector2i(5,6))
	if s.workers[5].cell!=Vector2i(6,6):direct(5,Vector2i(6,6))
	assert(s.group_food_state(2)=="ready" and s.group_food_state(5)=="ready" and s.can_feed_worker(2) and s.can_feed_worker(5))
	assert(group([2,5],Vector2i(5,6)),str(s.workers.map(func(w):return [w.cell,w.state])))
	b=food_button("Покормить 2/2",[])
	var start_nutrition:Array=[s.workers[2].nutrition,s.workers[5].nutrition]
	input_click(b.get_global_rect().get_center());await process_frame
	assert(s.workers[2].state=="feeding" and s.workers[5].state=="feeding" and s.workers[2].nutrition==start_nutrition[0] and s.workers[5].nutrition==start_nutrition[1])
	clock_until("two grouped people finish physical meals",func():return [2,5].all(func(i):return s.workers[i].state=="idle" and s.workers[i].nutrition>=.98),8.)
	assert([2,5].all(func(i):return s.workers[i].nutrition>=.98))
	print("M16_MEAL64_TWO_READY_OK one native click dispatches two distinct physical meals")
	quit()
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "cold" in a:await cold_route();return
	assert(Campaign.entry("m16",g.completed).unlocked and ("prepare" in a or "fresh" in a))
	await launch_row(15,true);g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m16" and s.food_enabled and s.workers.size()==6)
	if s.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
	tile(PLANT,KEY_3);assert(s.structures.has(PLANT))
	await charge()
	tile(SCHOOL,KEY_5);assert(s.structures.get(SCHOOL,{}).get("powered",false))
	# Scan actual start identities instead of fabricating worker positions.
	var west:Array=[];var east:Array=[]
	for i in s.workers.size():
		if s._route(s.workers[i].cell,s.base,false)==null:east.append(i)
		else:west.append(i)
	assert(west.size()==3 and east.size()==3)
	var local:int=west[0];var carrier:int=west[1];var remote:int=east[0]
	direct(local,WEST);direct(remote,EAST);direct(carrier,CARGO_FACE)
	tile(CARGO_HOST,KEY_1)
	clock_until("real crystal from west wall",func():return s.piles.get(CARGO_HOST,{}).get("crystal",0)==1,12.)
	assert(s.cells[PASS]=="wall" and s._route(s.workers[remote].cell,s.base,false)==null)
	if not s.structures[PLANT].powered:
		clock_until("spent battery courier finished",func():return s.discharged_crystals>=1 and s.workers[west[2]].state=="idle",15.)
		await charge()
	else:
		# Let a previously fueled battery run down naturally, then renew it.
		clock_until("real initial battery expires",func():return not s.structures[PLANT].powered,30.)
		clock_until("spent battery courier finished",func():return s.discharged_crystals>=1 and s.workers[west[2]].state=="idle",15.)
		await charge()
	tile(CARGO_HOST,KEY_G)
	clock_until("real crystal carrier at isolated group edge",func():return s.workers[carrier].state=="hauling" and s.workers[carrier].cargo=="crystal",12.)
	assert(s.workers[local].state=="idle" and s.workers[remote].state=="idle" and s.structures[SCHOOL].powered)
	assert(s.workers[local].nutrition<.98 and s.workers[remote].nutrition<.98 and s.can_feed_worker(local) and not s.can_feed_worker(remote) and not s.can_feed_worker(carrier))
	assert(group([local,remote,carrier],Vector2i(13,7)),str(s.workers.map(func(w):return [w.cell,w.state])))
	print("M16_MEAL64_PREPARED actual group=",g.world.crew_box_indices," coords=",g.world.crew_box_indices.map(func(i):return s.workers[i].cell)," nutrition=",g.world.crew_box_indices.map(func(i):return s.workers[i].nutrition)," statuses=",g.world.crew_box_indices.map(func(i):return [s.food_service_state(i),s.can_feed_worker(i)])," charge=",s.station_charge[PLANT])
	if "prepare" in a:
		key(KEY_F5);assert(Save.read_slot().state.workers[carrier].cargo=="crystal")
		print("M16_MEAL64_PREP_F5_OK");quit();return
	var b:=food_button("Покормить 1/3",["Нет пути: 1","Заняты: 1"])
	var snapshots:Array=s.workers.duplicate(true);var bank:int=s.crystals;var fog:Dictionary=s.revealed.duplicate(true);var ticks:int=s.elapsed_ticks
	input_click(b.get_global_rect().get_center());await process_frame
	assert(s.workers[local].state=="feeding" and s.workers[local].target==SCHOOL and not s.workers[local].path.is_empty() and s.workers[local].nutrition==snapshots[local].nutrition)
	for i in s.workers.size():
		if i!=local:assert(s.workers[i]==snapshots[i])
	assert(s.crystals==bank and s.revealed==fog and s.elapsed_ticks==ticks and s.cells[PASS]=="wall")
	clock_until("selected west worker physically eating",func():return s.workers[local].state=="feeding" and s.workers[local].progress>.22,15.)
	assert((s.workers[local].cell-SCHOOL).length_squared()==1 and s.workers[remote].state=="idle" and s.workers[remote].cell==EAST and s.workers[remote].nutrition<.98)
	key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="m16" and slot.state.workers[local]==s.workers[local] and slot.state.workers[remote]==s.workers[remote])
	print("M16_MEAL64_MIXED_F5_OK selected1/3, real active diner, isolated and physical cargo job unmodified")
	quit()
