extends "res://tests/m11_standard_camera_playthrough.gd"
const Save=preload("res://game/mission_save.gd")
const SNAP:="user://m11_liquid_clock_fixture.bin"
func phase()->float:return float(g.world._liquid_clock)
func material_clock_ok()->bool:
	var count:=0
	for c in g.world._liquid_flow:
		if g.world.kinds[c]!="water":continue
		var m:ShaderMaterial=g.world.terrain[c].get_surface_override_material(0)
		if not is_equal_approx(float(m.get_shader_parameter("sim_time")),phase()) or not g.sim.revealed.has(c):return false
		count+=1
	return count>0 and is_equal_approx(float(g.world.cavern_art._materials[3].get_shader_parameter("sim_time")),phase())
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "write" in args:
		assert(Campaign.entry("m11",g.completed).unlocked)
		await launch_row(10);g.set_process(false);g._process(0.)
		assert(g.current_id=="m11" and not g.sim.revealed.has(Campaign.WATER_LOT_FAR_DOCK))
		var stock=[Vector2i(2,6), Vector2i(4,6), Vector2i(6,6), Vector2i(5,7), Vector2i(6,8), Vector2i(5,9)]
		for c in stock:cell(c,KEY_1)
		clock_until("six near crystals",func():return g.sim.crystals==6,80.)
		for c in [Vector2i(10,3),Vector2i(11,3)]:
			cell(c,KEY_1);clock_until("Breach",func():return g.sim.cells[c]=="floor",25.)
		for c in [Vector2i(4,8),Vector2i(6,8),Vector2i(10,3),Vector2i(11,3)]:road(c)
		cell(Vector2i(12,4),KEY_1);clock_until("shore rock",func():return g.sim.cells[Vector2i(12,4)]=="floor",25.)
		if g.sim.piles.has(Vector2i(12,4)):cell(Vector2i(12,4),KEY_G)
		clock_until("pickup before road",func():return not g.sim.piles.has(Vector2i(12,4)),25.)
		road(Vector2i(12,4))
		var dock=Campaign.WATER_LOT_FAR_DOCK
		assert(g.sim.structures[dock].powered)
		cell(dock,KEY_1);g._process(0.);await process_frame
		assert(g.hud._transport_action.visible and not g.hud._transport_action.disabled)
		input_click(g.hud._transport_action.get_global_rect().get_center())
		clock_until("sailor trained",func():return g.sim.workers.any(func(w):return w.get("sailor",false)),40.)
		cell(dock,KEY_V)
		clock_until("real moving Rapid Rider wake",func():return g.world._wake_strength>.30 and g.sim.workers.any(func(w):return w.vehicle=="rapid_rider" and not w.path.is_empty()),40.)
		assert(material_clock_ok() and g.sim.water_rescued==0)
		var i:int=g.sim.workers.find_custom(func(w):return w.vehicle=="rapid_rider")
		var clock:float=phase();var pos:Vector2=g.sim.workers[i].pos
		var wash:float=g.world._wake_strength;var ship:Vector4=g.world._wake_ship
		key(KEY_ESCAPE);await process_frame
		assert(g.pause_menu.visible and g.world.animation_paused)
		await create_timer(.30).timeout
		for n in 10:g._process(1./30.);await process_frame
		assert(is_equal_approx(clock,phase()) and material_clock_ok() and pos==g.sim.workers[i].pos and is_equal_approx(g.world._wake_strength,wash) and g.world._wake_ship==ship)
		input_click(g.pause_menu._save.get_global_rect().get_center());await process_frame
		var file:=FileAccess.open(SNAP,FileAccess.WRITE);file.store_var([clock,pos,g.world._liquid_flow.duplicate(true)]);file.close()
		print("M11_WATER_CLOCK_COLD_READY actual rider, clock=",clock," wash=",wash," pos=",pos," liquids=",g.world._liquid_flow.size())
	elif "legacy" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var data:=Save.read_slot()
		assert(g.current_id=="m11" and not data.has("liquid_flow") and material_clock_ok())
		var visible:Dictionary={}
		for c in g.sim.cells:
			if g.sim.cells[c] in ["water","lava"] and g.sim.revealed.has(c):visible[c]=g.sim.cells[c]
		assert(g.world._liquid_flow==preload("res://game/visual/liquid_currents.gd").solve(visible))
		key(KEY_F5)
		assert(Save.read_slot().liquid_flow==g.world._liquid_flow)
		print("LIQUID_HISTORY_LEGACY_REAL_OK old actual slot fallback then saves coherent visible history")
	elif "finish" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var file:=FileAccess.open(SNAP,FileAccess.READ);var saved:Array=file.get_var();file.close()
		var i:int=g.sim.workers.find_custom(func(w):return w.vehicle=="rapid_rider")
		print("WATER_COLD_DIAG id=",g.current_id," rider=",i," pos=",g.sim.workers[i].pos if i>=0 else Vector2.INF," expected=",saved[1]," phase=",phase()," expected=",saved[0]," material=",material_clock_ok()," flow match=",g.world._liquid_flow==saved[2]," new headings=",g.world._liquid_flow.values().map(func(v):return v.heading)," old headings=",saved[2].values().map(func(v):return v.heading))
		assert(g.current_id=="m11" and i>=0 and g.sim.workers[i].pos==saved[1] and is_equal_approx(phase(),saved[0]) and material_clock_ok() and g.world._liquid_flow==saved[2])
		var slot:=Save.read_slot()
		assert(slot.liquid_flow==saved[2])
		var stable:Vector2i=Vector2i(-1,-1)
		for c in slot.liquid_flow:
			if slot.liquid_flow[c].stable:stable=c;break
		assert(stable.x>=0)
		var bad:=slot.duplicate(true);bad.liquid_flow[stable].heading=16
		assert(not Save.restore(g.sim,bad))
		bad=slot.duplicate(true);bad.liquid_flow[stable].kind="lava"
		assert(not Save.restore(g.sim,bad))
		bad=slot.duplicate(true);bad.liquid_flow.erase(stable)
		assert(not Save.restore(g.sim,bad))
		bad=slot.duplicate(true);bad.liquid_flow[stable].heading=posmod(int(bad.liquid_flow[stable].heading)+1,16)
		assert(not Save.restore(g.sim,bad))
		bad=slot.duplicate(true);bad.liquid_flow[stable].stable=false
		assert(not Save.restore(g.sim,bad))
		bad=slot.duplicate(true);bad.liquid_flow[stable]["extra"]=1
		assert(not Save.restore(g.sim,bad))
		bad=slot.duplicate(true);bad.liquid_flow[g.sim.base]={"kind":"water","heading":0,"stable":false}
		assert(not Save.restore(g.sim,bad))
		assert(g.sim.workers[i].pos==saved[1] and g.world._liquid_flow==saved[2])
		var hidden:Vector2i=Vector2i(-1,-1)
		for c in slot.state.cells:
			if slot.state.cells[c] in ["water","lava"] and not slot.state.revealed.has(c):hidden=c;break
		if hidden.x>=0:
			bad=slot.duplicate(true);var record:Dictionary=bad.liquid_flow[stable];bad.liquid_flow.erase(stable);bad.liquid_flow[hidden]=record
			assert(not Save.restore(g.sim,bad))
			print("LIQUID_HISTORY_MALFORMED_8_REJECTED real M11 saved slot incl hidden cell")
		else:print("LIQUID_HISTORY_MALFORMED_7_REJECTED real M11 full visible lake")

		clock_until("boat resumes actual wake",func():return phase()>saved[0] and g.world._wake_strength>.25,20.)
		assert(material_clock_ok())
		clock_until("boat real rescue after cold continue",func():return g.sim.water_rescued==1,70.)
		assert(g.sim.water_rescued==1 and material_clock_ok())
		print("M11_WATER_CLOCK_REAL_OK physical movement, pause wake unchanged, cold exact phase, resumed rescue")
	quit()
