extends "res://tests/campaign_field_belt_frontend_test.gd"
const WALL:=Vector2i(4,4)
const FAR:=Vector2i(15,2)
const DENSITIES:=["auto","compact","large"]
const SIZES:=[Vector2i(800,480),Vector2i(960,600),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1440),Vector2i(3440,1440)]

func rail_rect()->Rect2:
	return g.hud._rail.get_global_rect()

func layout_probe(b:Button):
	assert(b.is_visible_in_tree() and g.hud._rail.get_global_rect().encloses(b.get_global_rect()))
	assert(b.get_global_rect().size.y>=20.)
	for entry in g.hud._tools.values():
		if entry[0].visible:assert(not b.get_global_rect().intersects(entry[0].get_global_rect()))
	for nav in g.hud._page_buttons.values():
		if nav.visible:assert(not b.get_global_rect().intersects(nav.get_global_rect()))
	assert(not g.hud._rail.get_global_rect().intersects(g.hud._steering.get_global_rect()))

func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	var b:Button=g.hud._main_recruit_button
	if "power" in args:
		assert(g.completed.has("m03"))
		await launch_row(3);g.set_process(false);g._process(0.)
		assert(g.current_id=="m04" and b.visible and not b.disabled)
		var primary:=Vector2i(1,3)
		var pad:=Vector2i(1,4)
		# Actual navigation keeps recruitment on the main work page only.
		input_click(g.hud._page_buttons["build"].get_global_rect().get_center());await process_frame
		assert(not b.visible)
		input_click(g.hud._page_buttons["mine"].get_global_rect().get_center());await process_frame
		assert(b.visible)
		cell(primary,KEY_3)
		clock_until("actual generator",func():return g.sim.structures.get(primary,{}).get("powered",false),40.)
		cell(pad,KEY_4)
		clock_until("actual second powered port",func():return g.sim.structures.get(pad,{}).get("powered",false),40.)
		cell(pad,KEY_1);await process_frame
		assert(pad in g._known_reinforcement_ports() and b.visible and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame
		assert(g.sim.pending_reinforcement.cell==g.sim.base)
		clock_until("actual primary port arrival",func():return g.sim.workers.size()==3,5.)
		clock_until("idle crew after physical build",func():return g.sim.workers.all(func(w):return w.state=="idle"),20.)
		var bays:Array[Vector2i]=[]
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var p:Vector2i=g.sim.base+d
			if g.sim.cells.get(p) in ["floor","rubble"] and not g.sim.structures.has(p):bays.append(p)
		assert(bays.size()==3,str(bays))
		for i in bays.size():
			g.world.miner_pressed.emit(i);g.world.ground_command.emit(bays[i])
			assert(g.sim.workers[i].state=="direct_move")
		clock_until("primary exits occupied, alternate free",func():return g.sim._reinforcement_bay(g.sim.base)==g.Simulation.NONE and g.sim._reinforcement_bay(pad)!=g.Simulation.NONE,20.)
		assert(b.visible and not b.disabled)
		cell(pad,KEY_1);await process_frame
		var power:Button=g.hud._power_action
		assert(power.visible and not power.disabled)
		input_click(power.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(not g.sim.structures[pad].powered and not pad in g._known_reinforcement_ports() and b.visible and b.disabled)
		g.hud.main_reinforcement_requested.emit();assert(g.sim.pending_reinforcement.is_empty())
		input_click(power.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(g.sim.structures[pad].powered and pad in g._known_reinforcement_ports() and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame
		assert(g.sim.pending_reinforcement.cell==pad)
		clock_until("actual fallback port arrival",func():return g.sim.workers.size()==4,5.)
		assert(g.sim.workers[3].cell.distance_to(pad)==1. and g.sim.pending_reinforcement.is_empty())
		print("MAIN_RECRUIT_POWER_FALLBACK_OK physical generator/pad, main-only icon, occupied base, dark pad excluded, repower and actual second port arrival")
		quit();return
	if "locked" in args:
		assert(g.completed.has("m03"))
		await launch_row(4);g.set_process(false);g._process(0.)
		assert(g.current_id=="m05" and not g.sim.reinforcements_enabled and not b.visible)
		g.hud.main_reinforcement_requested.emit()
		assert(g.sim.pending_reinforcement.is_empty())
		print("MAIN_RECRUIT_LOCKED_MISSION_OK M05 not enabled")
		quit();return
	if "write" in args:
		await launch_row(0);g.set_process(false);g._process(0.)
		assert(g.current_id=="m01" and not g.sim.revealed.has(g.sim.base) and not b.visible)
		g.hud.main_reinforcement_requested.emit();assert(g.sim.pending_reinforcement.is_empty())
		var before:Dictionary={}
		for size in SIZES:
			root.size=size;await process_frame
			for density in DENSITIES:
				g.hud.set_ui_scale(density);g._process(0.);before[[size,density]]=rail_rect()
		root.size=Vector2i(1280,720);await process_frame;g.hud.set_ui_scale("auto");g._process(0.)
		cell(WALL,KEY_1);clock_until("actual store discovery",func():return g.sim.revealed.has(g.sim.base),30.)
		assert(b.visible and not b.disabled and not g.sim.revealed.has(FAR))
		for size in SIZES:
			root.size=size;await process_frame
			for density in DENSITIES:
				g.hud.set_ui_scale(density);g._process(0.);layout_probe(b)
				assert(rail_rect().is_equal_approx(before[[size,density]]),str([size,density,rail_rect(),before[[size,density]]]))
		root.size=Vector2i(1280,720);await process_frame;g.hud.set_ui_scale("auto");g._process(0.)
		key(KEY_SPACE);g._process(0.);assert(g.paused and b.disabled)
		input_click(b.get_global_rect().get_center());g.hud.main_reinforcement_requested.emit()
		assert(g.sim.pending_reinforcement.is_empty() and g.sim.workers.size()==3)
		key(KEY_SPACE);g._process(0.);assert(not g.paused and not b.disabled)
		var mode_before:String=g.mode
		var stock:=[g.sim.ore,g.sim.crystals]
		input_click(b.get_global_rect().get_center());input_click(b.get_global_rect().get_center());await process_frame
		assert(b.disabled and g.mode==mode_before and g.sim.pending_reinforcement.cell==g.sim.base and [g.sim.ore,g.sim.crystals]==stock)
		# The Store selection remains an independent, ordinary view of the same single order.
		cell(g.sim.base,KEY_1);await process_frame
		assert(g.hud._reinforcement_button.visible and g.hud._reinforcement_button.disabled)
		clock_until("actual request in flight",func():return g.sim.pending_reinforcement.remaining<.85,5.)
		key(KEY_F5);assert(Save.read_slot().state.pending_reinforcement==g.sim.pending_reinforcement)
		print("MAIN_RECRUIT_WRITE_OK hidden denial, discovered action, unchanged 18 rail rectangles, pause guard, no mode switch/double order, selected port shares pending")
		quit();return
	if "read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m01" and b.visible and b.disabled and not g.sim.pending_reinforcement.is_empty())
		clock_until("cold Continue actual single worker",func():return g.sim.workers.size()==4,5.)
		assert(g.sim.pending_reinforcement.is_empty() and not g.sim.revealed.has(FAR))
		for c in [Vector2i(4,7),Vector2i(3,2),Vector2i(8,3),Vector2i(7,2),Vector2i(7,6)]:cell(c,KEY_1)
		clock_until("three actual crystals and idle team",func():return g.sim.crystals==3 and g.sim.queued.is_empty() and g.sim.piles.is_empty() and g.sim.workers.all(func(w):return w.state=="idle"),150.)
		var bays:Array[Vector2i]=[]
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.UP]:
			var p:Vector2i=g.sim.base+d
			if g.sim.cells.get(p) in ["floor","rubble"] and g.sim.revealed.has(p) and not g.sim.structures.has(p):bays.append(p)
		assert(bays.size()==3,str(bays))
		for i in bays.size():
			# Direct ordinary selected-unit command. No unit state is injected.
			g.world.miner_pressed.emit(i);g.world.ground_command.emit(bays[i])
			assert(g.sim.workers[i].state=="direct_move" and g.sim.workers[i].target==bays[i])
		clock_until("three actual worker moves occupy all bays",func():return g.sim._reinforcement_bay(g.sim.base)==g.Simulation.NONE,30.)
		assert(b.visible and b.disabled and b.tooltip_text.contains("свободного выхода"))
		g.hud.main_reinforcement_requested.emit();assert(g.sim.pending_reinforcement.is_empty() and g.sim.workers.size()==4)
		g.world.miner_pressed.emit(0);g.world.ground_command.emit(Vector2i(2,2))
		clock_until("actual worker vacates bay",func():return g.sim._reinforcement_bay(g.sim.base)!=g.Simulation.NONE,20.)
		assert(b.visible and not b.disabled)
		input_click(b.get_global_rect().get_center());input_click(b.get_global_rect().get_center());await process_frame
		clock_until("second real arrival only once",func():return g.sim.workers.size()==5,5.)
		assert(g.sim.pending_reinforcement.is_empty() and not g.sim.revealed.has(FAR))
		cell(Vector2i(11,2),KEY_1);clock_until("actual second chamber",func():return g.sim.revealed.has(FAR),40.)
		for c in [FAR,Vector2i(18,3)]:cell(c,KEY_1)
		clock_until("actual 5/5 victory with both arrivals",func():return g.sim.finished,150.)
		assert(g.sim.workers.size()==5 and g.sim.crystals==5 and b.disabled)
		print("MAIN_RECRUIT_COLD_OCCUPANCY_VICTORY_OK real worker moves block/free exits, two total arrivals, actual victory")
		quit();return
	assert(false,"required mode")
