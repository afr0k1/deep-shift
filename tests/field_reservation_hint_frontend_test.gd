extends "res://tests/field_site_competition_frontend_test.gd"
func hover(cell_:Vector2i):
	key(KEY_1)
	var at:=Vector2.INF
	for yaw in [.7,1.6,2.4,3.,-2.2,-1.5,0.,-.7]:
		g.world.focus_cell(cell_,8.,yaw);g.world.render(g.sim,0.);at=screen_cell(cell_)
		if at.is_finite():break
	assert(at.is_finite())
	var ev:=InputEventMouseMotion.new();ev.position=at;ev.global_position=at;root.push_input(ev,true)
	await create_timer(.125).timeout
	g.world._sync_field_tip(cell_)
	return g.world._field_tip.text if g.world._field_tip.visible else ""
func go():
	await setup();input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(s.construction_sites.has(A) and s.construction_sites.has(B))
	var layouts:=0
	for dims in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1080),Vector2i(3840,2160)]:
		root.size=dims;await process_frame;await process_frame
		for density in ["compact","auto","large"]:
			g.graphics.set_preferences({"hud_scale":density});g._apply_hud_scale();g.hud.render(s)
			var sample:String=await hover(ROCKS);assert(sample.contains("На стройку: руда 4"),str([dims,density,sample]))
			assert(root.get_visible_rect().grow(.25).encloses(g.world._field_tip.get_global_rect()))
			layouts+=1
	assert(layouts==18)
	root.size=Vector2i(1280,720);await process_frame;await process_frame;g.graphics.set_preferences({"hud_scale":"auto"});g._apply_hud_scale()
	var before:=[s.elapsed_ticks,s.revealed.duplicate(true),s.piles.duplicate(true),s.workers.duplicate(true)]
	var note:String=await hover(ROCKS)
	assert(note.contains("На стройку: руда 4 · ЭК 0"),note)
	assert(before==[s.elapsed_ticks,s.revealed,s.piles,s.workers] and not s.all_loose_held_for_build(ROCKS))
	var i:int=s.workers.find_custom(func(w):return s.can_order_pickup(w));assert(i>=0)
	g.world.focus_cell(s.workers[i].cell,8.,.7);g.world.render(s,0.);assert(click_worker_pixel(i))
	g.world.pile_command.emit(GEMS)
	assert(s.message.contains("зарезервирован для стройки") and s.all_loose_held_for_build(GEMS) and before[3]==s.workers,s.message)
	await inspect(B);input_click(g.hud._site_cancel.get_global_rect().get_center());await process_frame
	note=await hover(ROCKS);assert(note.contains("На стройку: руда 2 · ЭК 0") and not s.all_loose_held_for_build(GEMS),note)
	await inspect(A);input_click(g.hud._site_cancel.get_global_rect().get_center());await process_frame
	note=await hover(ROCKS);assert(not note.contains("На стройку") and s.field_site_hold(ROCKS)==Vector2i.ZERO)
	print("FIELD_SUPPLY_HOVER_OK 18 visible layouts, actual held ore 4 -> 2 -> 0, personal crystal refusal explains why, released pile free; no time/fog/stock mutations by hover");quit()
