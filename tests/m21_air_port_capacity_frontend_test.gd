extends "res://tests/m17_m19_standard_camera_routes.gd"
# Real earned M21 plus the normal button, panel, depot-shovel and paid road.
const GAP:=Vector2i(2,8)
const AIR:=Vector2i(1,8)
const PORT:=Vector2i(1,9)
var arrivals:Array=[]
func inspect_brief(connected:bool):
	var t:int=g.sim.elapsed_ticks;key(KEY_F4)
	assert(g.pause_menu.reading_brief and g.paused and g.pause_menu._brief_text.text.contains("обеспечивает десять человек")==connected)
	key(KEY_F4);assert(g.sim.elapsed_ticks==t and not g.paused)
func recruit():
	var b:Button=g.hud._main_recruit_button
	assert(b.is_visible_in_tree() and not b.disabled,str([b.visible,b.disabled,b.tooltip_text,g._known_reinforcement_ports()]))
	input_click(b.get_global_rect().get_center());g._process(0.)
	assert(not g.sim.pending_reinforcement.is_empty())
func clear_exit():
	var s=g.sim;var ports:Array=g._known_reinforcement_ports()
	for i in s.workers.size():
		var w:Dictionary=s.workers[i]
		if w.state!="idle" or w.vehicle!="" or not ports.any(func(p):return p.distance_squared_to(w.cell)==1):continue
		g.world.focus_cell(w.cell,8.,-.7);g.world.render(s,0.)
		if not click_worker_pixel(i):continue
		for dest in [Vector2i(5,9),Vector2i(6,7),Vector2i(4,5),Vector2i(5,5)]:
			if s.cells.get(dest)!="floor" or s.workers.any(func(k):return k.cell==dest) or s._route(w.cell,dest,false,false,false,true)==null:continue
			g.world.focus_cell(dest,8.,-.7);g.world.render(s,0.);var at:=screen_cell(dest)
			if not at.is_finite() or g.world._is_crew_pointer_blocked(at):continue
			for down in [true,false]:
				var e:=InputEventMouseButton.new();e.position=at;e.global_position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
			if w.state!="direct_move":continue
			clock_until("worker physically clears the entrance",func():return w.state=="idle" and w.cell==dest,15.)
			return
	assert(false,"occupied doors could not be freed by an actual map command")
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:assert(Campaign.entry("m21",g.completed).unlocked);await launch_row(20,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	s.reinforcement_arrived.connect(func(p,c,i):arrivals.append([g.sim.elapsed_ticks,p,c,i]))
	assert(g.current_id=="m21" and s.oxygen_economy and s.stored_crystal_goal and s.goal==40)
	inspect_brief(s.resource_priority.get("air_raiders_port",false))
	if "old" in a:
		assert(not s.reinforcements_enabled and not g.hud._main_recruit_button.is_visible_in_tree());s.request_reinforcement(s.base)
		assert(s.pending_reinforcement.is_empty());print("M21_PORT_OLD_NO_RECRUITS_OK no retroactive mode or brief");quit();return
	assert(s.reinforcements_enabled and s.voluntary_evacuation_enabled())
	if "fresh" in a:
		assert(s.active_worker_count()==7 and s.reinforcement_capacity()==9 and not s.structures[AIR].powered and s.oxygen_rate()==-1.)
		print("M21_PORT65_START 7 workers unlinked air ",s.oxygen_remaining," current ports ",g._known_reinforcement_ports()," ready ",not g.hud._main_recruit_button.disabled)
		point(GAP,KEY_1)
		clock_until("real depot shovel assigned",func():return s.workers.any(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="shovel"),15.)
		clock_until("cleared two actual rubble layers",func():return s.cells[GAP]=="floor",24.)
		var ore:int=s.ore;var air:float=s.oxygen_remaining
		point(GAP,KEY_2);assert(s.roads.has(GAP) and s.ore==ore-1 and s.structures[AIR].powered and s.structures[PORT].powered and air<80. and is_equal_approx(s.oxygen_rate(),3./7.) and s.reinforcement_capacity()==10)
		key(KEY_1);g._process(0.);if g.hud._main_recruit_button.disabled:clear_exit()
		var t:int=s.elapsed_ticks;var bank:=[s.ore,s.crystals]
		recruit();var order:Dictionary=s.pending_reinforcement.duplicate(true);var actual:Vector2i=order.cell
		assert(order.remaining==1.2 and actual in [s.base,PORT] and s.active_worker_count()==7 and s.elapsed_ticks==t)
		input_click(g.hud._main_recruit_button.get_global_rect().get_center());g.hud.main_reinforcement_requested.emit()
		assert(s.pending_reinforcement==order and s.active_worker_count()==7 and s.oxygen_remaining==air and bank==[s.ore,s.crystals])
		clock_until("one paid-road port order still preparing",func():return s.pending_reinforcement.remaining<=.7,2.)
		assert(s.active_worker_count()==7 and arrivals.is_empty() and is_equal_approx(s.oxygen_rate(),3./7.))
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.state.pending_reinforcement==s.pending_reinforcement and slot.state.workers.size()==7)
		print("M21_PORT65_PENDING_F5_OK finite start then actual shovel/road; port=",actual," due=",s.pending_reinforcement.remaining," stock=",bank," air=",s.oxygen_remaining," tick=",s.elapsed_ticks);quit();return
	var slot:=Save.read_slot()
	assert(slot.state.pending_reinforcement==s.pending_reinforcement and s.active_worker_count()==7 and s.structures[AIR].powered and s.oxygen_remaining==slot.state.oxygen_remaining)
	var bank:=[s.crystals,s.ore,s.delivered_crystals];var first:int=s.elapsed_ticks
	for target in [8,9,10]:
		if target!=8:
			if g.hud._main_recruit_button.disabled:clear_exit()
			recruit()
		var port:Vector2i=s.pending_reinforcement.cell;var old:int=s.active_worker_count();var t:int=s.elapsed_ticks
		assert(old==target-1 and s.reinforcement_capacity()==10)
		clock_until("genuine arrival to crew of "+str(target),func():return s.active_worker_count()==target,7.)
		assert(arrivals.size()==target-7 and arrivals.back()[1]==port and arrivals.back()[3]==target-1 and s.workers[target-1].cell==arrivals.back()[2] and s.workers[target-1].cell.distance_squared_to(port)==1)
		assert(s.pending_reinforcement.is_empty() and s.elapsed_ticks>t and bank==[s.crystals,s.ore,s.delivered_crystals])
		assert(is_equal_approx(s.oxygen_rate(),float(10-target)/7.) or (s.oxygen_remaining==80. and s.oxygen_rate()==0.))
	var b:Button=g.hud._main_recruit_button
	assert(b.disabled and b.tooltip_text.contains("предел") and s.oxygen_rate()==0.)
	input_click(b.get_global_rect().get_center());g.hud.main_reinforcement_requested.emit()
	assert(s.active_worker_count()==10 and s.pending_reinforcement.is_empty())
	var level:float=s.oxygen_remaining
	for f in 60:g._process(1./30.)
	assert(is_equal_approx(s.oxygen_remaining,level) and s.active_worker_count()==10)
	key(KEY_F5);assert(Save.read_slot().state.workers.size()==10)
	print("M21_PORT65_TEN_CREW_OK restored pending at ",first," separate actual arrivals ",arrivals," unchanged bank ",bank," air ",level," stays flat with one station and ten");quit()
