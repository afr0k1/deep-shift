extends "res://tests/m13_recruit_air_frontend_test.gd"
const North:=Vector2i(7,4)
const South:=Vector2i(7,12)
const Last:=Vector2i(15,13)

func brief(offered:bool):
	var t:int=g.sim.elapsed_ticks;key(KEY_F4)
	assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("вызвать подкрепление")==offered)
	key(KEY_F4);assert(g.sim.elapsed_ticks==t)

func click_order():
	var b:Button=g.hud._main_recruit_button
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
	assert(not g.sim.pending_reinforcement.is_empty() and g.sim.pending_reinforcement.cell==g.sim.base)

func go():
	await setup();var args:=OS.get_cmdline_user_args()
	if "before" in args or "start" in args:
		assert(Campaign.entry("m08",g.completed).unlocked);await launch_row(7,true);g.set_process(false);g._process(0.)
		assert(g.sim.active_worker_count()==3 and g.sim.rescued==0 and g.sim.stranded.size()==3)
		if "before" in args:
			assert(not g.sim.reinforcements_enabled and not g.hud._main_recruit_button.is_visible_in_tree());brief(false);key(KEY_F5)
			assert(Save.read_slot().state.rescued==0);print("M08_OLD_PORT_MISSING_OK");quit();return
		brief(true);await click_order();g.hud._main_recruit_button.pressed.emit()
		for i in 12:g._process(1./30.)
		assert(g.sim.active_worker_count()==3 and g.sim.rescued==0 and is_equal_approx(g.sim.oxygen_rate(),-1.))
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.state.pending_reinforcement.cell==g.sim.base and slot.state.resource_priority.rescue_port_crew.is_empty())
		print("M08_PORT_PENDING_OK remaining=",slot.state.pending_reinforcement.remaining," stock=",[g.sim.ore,g.sim.crystals]);quit();return
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	if "old" in args:
		brief(false);assert(not g.hud._main_recruit_button.is_visible_in_tree() and not g.sim.reinforcements_enabled)
		print("M08_OLD_PORT_COLD_OK");quit();return
	brief(true)
	if "late" in args:
		assert(g.sim.active_worker_count()==5 and g.sim.rescued==2 and g._unread_found==0 and g.sim.resource_priority.rescue_port_crew==[])
		await click_order();clock_until("specialist arrives after two local people",func():return g.sim.active_worker_count()==6,5.)
		assert(g.sim.rescued==2 and g._unread_found==0 and g.sim.resource_priority.rescue_port_crew==[5] and is_equal_approx(g.sim.oxygen_rate(),-2.))
		key(KEY_F5);var saved:=Save.read_slot()
		assert(saved.state.workers[5].get("explosives_expert",false) and saved.state.workers[5].get("driver",false) and not saved.state.workers[3].get("explosives_expert",false))
		var wrong:=saved.duplicate(true);wrong.state.resource_priority.rescue_port_crew=[3]
		assert(Save._prepare(wrong).is_empty())
		var wrong_binding:=saved.duplicate(true);var id:String=wrong_binding.service.assigned[5]
		wrong_binding.service.assigned.erase(5);wrong_binding.service.assigned[3]=id
		assert(Save._prepare(wrong_binding).is_empty())
		print("M08_LATE_RETURNED_SPECIALIST_OK actual port index 5 after locals 3/4; no duplicate discovery");quit();return
	if "late-end" in args:
		assert(g.sim.active_worker_count()==6 and g.sim.rescued==2 and g._unread_found==0 and g.sim.resource_priority.rescue_port_crew==[5])
		point(Last);clock_until("third found after a late ship arrival",func():return g.sim.finished,70.)
		assert(g.sim.workers.size()==7 and g.sim.rescued==3 and g._unread_found==1 and g.hud._result.text=="Найдено шахтёров: 3 из 3.")
		print("M08_MIXED_RESCUE_WIN_OK order=starters/2 found/port/last found tick=",g.sim.elapsed_ticks," air=",g.sim.oxygen_remaining);quit();return
	if "arrive" in args:
		var air:float=g.sim.oxygen_remaining
		clock_until("first port arrival after cold continue",func():return g.sim.active_worker_count()==4,5.)
		assert(g.sim.resource_priority.rescue_port_crew==[3] and g.sim.rescued==0 and g._unread_found==0 and g.sim.stranded.size()==3 and is_equal_approx(g.sim.oxygen_rate(),-4./3.))
		var t:int=g.sim.elapsed_ticks;assert(air>g.sim.oxygen_remaining)
		await step_aside(3,Vector2i(5,6));await click_order()
		clock_until("second port arrival",func():return g.sim.active_worker_count()==5,5.)
		assert(g.sim.resource_priority.rescue_port_crew==[3,4] and g.sim.rescued==0 and is_equal_approx(g.sim.oxygen_rate(),-5./3.))
		await step_aside(4,Vector2i(5,10));await click_order()
		clock_until("third port arrival",func():return g.sim.active_worker_count()==6,5.)
		assert(g.sim.resource_priority.rescue_port_crew==[3,4,5] and g.sim.rescued==0 and g._unread_found==0 and is_equal_approx(g.sim.oxygen_rate(),-2.))
		assert(g.sim.ore==5 and g.sim.crystals==2 and g.sim.stranded.size()==3);key(KEY_F5);var real:=Save.read_slot()
		assert(real.state.resource_priority.rescue_port_crew==[3,4,5])
		for invalid in [[3,3,5],[2,4,5],[3,4,7],[4,3,5],[3,4],true]:
			var bad:=real.duplicate(true);bad.state.resource_priority.rescue_port_crew=invalid;assert(Save._prepare(bad).is_empty())
		print("M08_THREE_PORT_CREW_OK first_tick=",t," now=",g.sim.elapsed_ticks," rate=",g.sim.oxygen_rate()," air=",g.sim.oxygen_remaining," zero discoveries");quit();return
	if "dig" in args:
		assert(g.sim.resource_priority.rescue_port_crew==[3,4,5] and g.sim.rescued==0 and g.sim.active_worker_count()==6)
		assert(g.sim.workers[3].get("driver",false) and g.sim.workers[3].get("explosives_expert",false) and g.sim.workers[4].get("sailor",false))
		cell(North,KEY_1);cell(South,KEY_1)
		clock_until("two discoveries beyond three arrivals",func():return g.sim.rescued==2 and g.sim.revealed.has(Last),65.)
		assert(not g.sim.finished and g.sim.workers.size()==8 and g._unread_found==2 and is_equal_approx(g.sim.oxygen_rate(),-8./3.));key(KEY_F5)
		assert(Save.read_slot().state.rescued==2);print("M08_PORT_PLUS_TWO_OK air=",g.sim.oxygen_remaining," tick=",g.sim.elapsed_ticks);quit();return
	assert(g.sim.rescued==2 and g.sim.workers.size()==8 and g._unread_found==0 and g.sim.resource_priority.rescue_port_crew==[3,4,5])
	point(Last)
	clock_until("third proper discovery",func():return g.sim.finished,70.)
	assert(g.sim.workers.size()==9 and g.sim.rescued==3 and g._unread_found==1 and g.hud._result.text=="Найдено шахтёров: 3 из 3.")
	print("M08_PORT_RESCUE_WIN_OK three arrivals + three real finds; crew=",g.sim.workers.size()," air=",g.sim.oxygen_remaining," tick=",g.sim.elapsed_ticks);quit()

func point(c:Vector2i):
	for i in 95:
		var p=screen_cell(c)
		if not p.is_finite():key(KEY_Q);g.world.render(g.sim,0.);continue
		if Rect2(340,140,540,240).has_point(p):break
		if p.x<340:key(KEY_LEFT)
		elif p.x>880:key(KEY_RIGHT)
		elif p.y<140:key(KEY_UP)
		else:key(KEY_DOWN)
		g.world.render(g.sim,0.)
	cell(c,KEY_1)
