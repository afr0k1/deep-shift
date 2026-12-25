extends "res://tests/m24_empty_large_cutter.gd"
const SNAP:="user://m22_liquid_clock_fixture.bin"
func phase()->float:
	return float(g.world._liquid_clock)
func check_materials()->bool:
	var count:=0
	for c in g.world._liquid_flow:
		if g.world.kinds[c]!="lava":continue
		var m:ShaderMaterial=g.world.terrain[c].get_surface_override_material(0)
		if not check(m!=null and is_equal_approx(float(m.get_shader_parameter("sim_time")),phase()),"actual lava material clock at "+str(c)):return false
		if not check(g.sim.revealed.has(c),"no hidden lava in visible flow"):return false
		count+=1
	return check(count>0 and is_equal_approx(float(g.world.cavern_art._materials[2].get_shader_parameter("sim_time")),phase()),"visible molten surfaces and base material clock")
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "write" in args:
		assert(Campaign.entry("m22",g.completed).unlocked)
		await launch_row(21);g.set_process(false)
		if not check(g.current_id=="m22" and check_materials() and g.speed==1.0,"actual M22 lava visible and normal speed"):return
		var flow:Dictionary=g.world._liquid_flow.duplicate(true)
		var mat:ShaderMaterial=g.world._lava_materials.values()[0]
		var geometry:Vector2=mat.get_shader_parameter("flow_direction")
		var shore:Vector4=mat.get_shader_parameter("shore")
		var t:=phase();var changed:=0;var prior:=t
		for i in 120:
			g._process(1./120.)
			var now:=phase()
			if now>prior:changed+=1
			prior=now
		var first:=phase()-t
		if not check(changed>=115 and absf(first-.8)<.03,"fractional saved clock advances at render sample rate "+str(changed)+" time="+str(first)):return
		var faster:Button=g.hud._flight_buttons.back()
		for i in 3:input_click(faster.get_global_rect().get_center());await process_frame
		if not check(g.speed==2.0,"actual speed control activates 2x"):return
		t=phase()
		for i in 120:g._process(1./120.)
		var second:=phase()-t
		if not check(absf(second-2.0*first)<.03 and check_materials(),"shader phase follows actual speed "+str(first)+"/"+str(second)):return
		var slower:Button=g.hud._flight_buttons[g.hud._flight_buttons.size()-2]
		for i in 3:input_click(slower.get_global_rect().get_center());await process_frame
		if not check(g.speed==1.0,"restore normal gameplay speed"):return
		g._process(.011)
		var paused_clock:=phase()
		var remainder:float=g.sim._clock
		key(KEY_ESCAPE);await process_frame
		if not check(g.pause_menu.visible and g.world.animation_paused,"actual Pause visible"):return
		await create_timer(.30).timeout
		for i in 10:g._process(1./30.);await process_frame
		if not check(is_equal_approx(phase(),paused_clock) and check_materials() and g.world._liquid_flow==flow and mat.get_shader_parameter("flow_direction")==geometry and mat.get_shader_parameter("shore")==shore,"paused lava phase/flow geometry unchanged"):return
		input_click(g.pause_menu._save.get_global_rect().get_center());await process_frame
		var out:=FileAccess.open(SNAP,FileAccess.WRITE);out.store_var([paused_clock,remainder,flow]);out.close()
		print("M22_LAVA_CLOCK_COLD_READY subframe samples=",changed," phases 1x=",first," 2x=",second," saved=",paused_clock," remainder=",remainder," liquids=",flow.size())
	elif "finish" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var file:=FileAccess.open(SNAP,FileAccess.READ);var saved:Array=file.get_var();file.close()
		if not check(g.current_id=="m22" and is_equal_approx(phase(),saved[0]) and is_equal_approx(float(g.sim._clock),saved[1]) and g.world._liquid_flow==saved[2] and check_materials(),"cold actual lava phase and saved partial tick"):return
		var before:=phase()
		for i in 12:g._process(1./30.)
		if not check(phase()>before and check_materials(),"actual cold lava flow resumes"):return
		# Newly revealed geometry must acquire the current active clock,
		# without exposing hidden topology through direct test mutation.
		var target:=Vector2i(-1,-1)
		for c in g.sim.revealed:
			if not g.sim.cells[c] in ["wall","dirt","crystal","ore"] or g.sim._route(g.sim.base,c,true)==null:continue
			if [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT].any(func(v):return g.sim.cells.get(c+v)=="lava" and not g.sim.revealed.has(c+v)):
				target=c;break
		if target.x>=0:
			var old:int=g.world._liquid_flow.size()
			act("dig",target)
			clock_until("ordinary breach reveals new molten bank",func():return g.world._liquid_flow.size()>old,35.)
			if not check(g.world._liquid_flow.size()>old and check_materials(),"newly discovered lava inherits active phase"):return
			print("M22_LAVA_REAL_BREACH ",target," ",old,"->",g.world._liquid_flow.size())
		print("M22_LAVA_CLOCK_REAL_OK current residual + flow preserved through paused and cold Continue")
		g.hud.restart_requested.emit();await process_frame;g.set_process(false);g._process(0.)
		if not check(g.current_id=="m22" and phase()<.03 and check_materials(),"actual mission restart resets liquid clock rather than leaking previous saved phase"):return
		print("M22_LAVA_RESTART_CLOCK_OK fresh material phase=",phase())
	quit()
