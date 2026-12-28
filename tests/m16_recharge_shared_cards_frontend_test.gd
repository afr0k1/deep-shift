extends "res://tests/m16_laser_recharge_frontend_test.gd"

func motion(p:Vector2):
	var e:=InputEventMouseMotion.new();e.position=p;root.push_input(e,true);g._process(0.)
func unit_point(i:int)->Vector2:
	for rotation in 12:
		g.world.render(g.sim,0.)
		var m:Node3D=g.world.miners[i]
		for lift in [.4,.25,.5,.6]:
			var center:Vector2=g.world.cam.unproject_position(m.global_position+Vector3.UP*lift)
			for y in range(-16,17,2):
				for x in range(-16,17,2):
					var at:=center+Vector2(x,y)
					if not Rect2(Vector2(10,12),Vector2(root.size)-Vector2(20,24)).has_point(at) or g.hud.blocks_crew_pointer(at):continue
					g.world._pick(at)
					if g.world._pick_vehicle(at,g.world._pick_distance_sq,g.world._pick(at))<0 and g.world._pick_miner(at,g.world._pick_distance_sq)==i:return at
		key(KEY_Q)
	return Vector2.INF

func require(ok:bool,detail:String)->bool:
	if ok:return true
	push_error(detail);quit(1);return false

func assert_shared(i:int,expected:String)->bool:
	var s=g.sim;var w:Dictionary=s.workers[i]
	var snapshot:=[s.elapsed_ticks,s.crystals,s.discharged_crystals,s.workers.duplicate(true),s.revealed.duplicate()]
	key(KEY_1);g.world.focus_cell(w.cell,7.,-.7);g.world.render(s,0.)
	var px:=unit_point(i)
	if not require(px.is_finite(),"native selected worker unpickable "+str([w.state,w.pos])):return false
	input_click(px);g._process(0.)
	if not require(g._selected_miner==i,"native selected miner mismatch"):return false
	if not require(g.hud._miner_task==expected and g.hud._miner_label.tooltip_text.contains("Сейчас: "+expected),str([w.state,w.cell,w.target,w.path,g.hud._miner_task,g.hud._miner_label.tooltip_text])):return false
	if w.state!="idle" and not require(not g.hud._miner_label.tooltip_text.contains("ПКМ"),g.hud._miner_label.tooltip_text):return false
	motion(g.hud._menu.get_global_rect().get_center())
	if not require(not g.world._field_tip.visible,"field tooltip not reset"):return false
	px=unit_point(i)
	if not require(px.is_finite(),"hover worker unpickable"):return false
	motion(px)
	if not require(g.world._field_tip.visible,"initial hover tooltip missing"):return false
	OS.delay_msec(420);g.world._process(0.);g._process(0.)
	if not require(g.world._field_tip.visible and g.world._tip_unit_index==i and g.world._field_tip.text.contains("Сейчас: "+expected),str([w.state,g.world._field_tip.text,expected])):return false
	if not require(snapshot==[s.elapsed_ticks,s.crystals,s.discharged_crystals,s.workers,s.revealed] and not g.world.crew_vitals_enabled and g.world._crew_vitals.is_empty(),"cards changed actual expedition or default overlay"):return false
	print("M16_SHARED_DESCRIPTOR ",w.state," cell=",w.cell," path=",w.path.size()," cargo=",w.cargo," selected=",g.hud._miner_task," hover=",g.world._field_tip.text.replace("\n"," | "))
	motion(g.hud._menu.get_global_rect().get_center())
	return true

func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var s=g.sim;var a:=OS.get_cmdline_user_args()
	assert(g.current_id=="m16" and s.battery_mode and s.cells[SECOND]=="floor" and not g.world.crew_vitals_enabled and g.world._crew_vitals.is_empty())
	if "order" in a:
		assert(s.crystals==1 and s.discharged_crystals==1 and not s.auto_collect)
		await select_structure(SEAM);assert(g.hud._energy_action.visible and not g.hud._energy_action.disabled)
		input_click(g.hud._energy_action.get_global_rect().get_center());await process_frame
		var i:int=s.workers.find_custom(func(w):return w.state=="battery_pickup" and w.target==SEAM)
		assert(i>=0 and s.crystals==1 and s.discharged_crystals==0)
		if not assert_shared(i,"Получает кристалл" if s.workers[i].cell==s.base and s.workers[i].path.is_empty() else "Идёт за кристаллом"):return
		clock_until("real discharged crystal collected at actual depot and carried",func():return s.workers[i].state=="recharge_deliver",20.)
		assert(s.workers[i].cargo=="discharged" and s.crystals==1)
		clock_until("carrying worker actually emerges from obstructed Tool Store",func():return s.workers[i].state=="recharge_deliver" and s.workers[i].pos.distance_to(Vector2(s.base))>.45,4.)
		if not assert_shared(i,"Подносит к жиле" if s.workers[i].path.is_empty() and s._is_refinery_work_tile(s.workers[i].cell,SEAM) else "Несёт на зарядку"):return
		clock_until("physical working position and actual recharge starts",func():return s.workers[i].state=="recharging",20.)
		assert(s._is_refinery_work_tile(s.workers[i].cell,SEAM) and s.workers[i].path.is_empty())
		if not assert_shared(i,"Заряжает кристалл"):return
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers[i].state=="recharging" and slot.state.workers[i].cargo=="discharged")
		print("M16_SHARED_RECHARGING_COLD_READY t=",s.elapsed_ticks," worker=",i);quit();return
	assert("cold" in a)
	var i:int=s.workers.find_custom(func(w):return w.state=="recharging" and w.target==SEAM and w.cargo=="discharged")
	assert(i>=0 and s._is_refinery_work_tile(s.workers[i].cell,SEAM) and s.crystals==1 and s.discharged_crystals==0)
	if not assert_shared(i,"Заряжает кристалл"):return
	clock_until("actually charged crystal starts real return",func():return s.workers[i].state=="recharge_return" and s.workers[i].cargo=="crystal",20.)
	assert(s.crystals==1)
	if not assert_shared(i,"Несёт заряженный ЭК"):return
	clock_until("actual return to depot gives one real recharged crystal",func():return s.crystals==2 and s.workers[i].state=="idle",30.)
	assert(s.workers[i].cell==s.base and s.workers[i].cargo=="" and s.discharged_crystals==0)
	assert(g._selected_miner==i and g.hud._miner_task=="Свободен")
	# The Tool Store itself can hide a newly idle miner. Keep its legitimate
	# selection and click a real adjoining dry square before testing hover.
	var dest:=Vector2i(4,7)
	g.world.focus_cell(dest,7.,-.7);g.world.render(s,0.);var pt:=screen_cell(dest)
	for j in 12:
		if pt.is_finite():break
		key(KEY_Q);g.world.render(s,0.);pt=screen_cell(dest)
	if not require(pt.is_finite(),"actual idle worker destination not visible"):return
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=pt;e.global_position=pt;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
	clock_until("same worker physically exits depot and stands idle",func():return s.workers[i].cell==dest and s.workers[i].state=="idle",15.)
	if not assert_shared(i,"Свободен"):return
	key(KEY_U);g._process(0.);assert(g.world.crew_vitals_enabled and not g.world._crew_vitals.is_empty())
	key(KEY_U);g._process(0.);assert(not g.world.crew_vitals_enabled and g.world._crew_vitals.is_empty())
	print("M16_SHARED_RECHARGE_REAL_OK physical pickup, move, charge, cold charging, return, stock 1->2, idle, native selected/hover exact shared descriptor, U default OFF");quit()
