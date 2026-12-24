extends "res://tests/support/screen_player.gd"
const PLANT:=Vector2i(3,7)
const SUPPORT:=Vector2i(2,8)
const WORKSHOP:=Vector2i(2,7)
const Save=preload("res://game/mission_save.gd")
func check(ok:bool,why:String)->bool:
	if not ok:
		push_error("M24_REPAIR_COURSE_FAILED "+why);quit(1)
	return ok
func act(mode:String,c:Vector2i):
	g.hud.select_mode(mode)
	# Known layout; coordinate input goes through main's validated building placement.
	g.world.tile_pressed.emit(c)
func repair_button():
	# Same action a player performs: select the damaged plant, then click the repair button.
	g.world.focus_cell(PLANT,7.0,-.7);g.world.render(g.sim,0.)
	cell(PLANT,KEY_1);await process_frame
	g._process(0.);await process_frame
	if not check(g.hud._repair.visible and not g.hud._repair.disabled,"repair button not available"):return
	input_click(g.hud._repair.get_global_rect().get_center());await process_frame
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	if "fetch" in OS.get_cmdline_user_args():
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var candidate:int=g.sim.workers.find_custom(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="spanner")
		if not check(candidate>=0 and PLANT in g.sim.pending_repairs() and not g.sim.workers[candidate].get("tools",[]).has("spanner"),"lost/counterfeit tool on cold resume"):return
		var reached:=false
		var actual_pickup_mesh:=false
		for i in 2000:
			var w:Dictionary=g.sim.workers[candidate]
			if w.state=="fetching_tool" and w.cell==g.sim.base and w.path.is_empty():
				reached=true
				if float(w.progress)>=.42:
					var held:Node3D=g.world.miners[candidate].get_node_or_null("Suit/ArmRight/GripRight/RepairTool")
					actual_pickup_mesh=actual_pickup_mesh or (held!=null and held.visible)
			if w.get("tools",[]).has("spanner") and not reached: 
				check(false,"spanner appeared before physical store");return
			if g.sim.workers.any(func(k):return k.state=="repairing" and k.target==PLANT and not k.get("tools",[]).has("spanner")):
				check(false,"repair started without tool");return
			g._process(1./30.)
			if g.sim.structures[PLANT].get("integrity",100)==100:break
		if not check(reached and actual_pickup_mesh and g.sim.workers[candidate].get("tools",[]).count("spanner")==1 and g.sim.structures[PLANT].powered and g.sim.structures[PLANT].get("integrity",100)==100,"tool chain did not complete"):return
		print("M24_SPANNER_COLD_OK engineer walked to actual depot, obtained unique spanner, then repaired")
	elif "read" in OS.get_cmdline_user_args():
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		if not check(g.current_id=="m24" and PLANT in g.sim.pending_repairs(),"lost queued repair on cold start"):return
		if not check(not g.sim.structures[WORKSHOP].powered and not g.sim.workers.any(func(w):return w.state=="training_engineer"),"must not train on dark workshop"):return
		# Earn the missing crystal from a real accessible seam and reconnect the
		# training workshop through a redundant generator; no stock injection.
		g.world.focus_cell(Vector2i(2,2),8.0,-.7);g.world.render(g.sim,0.)
		cell(Vector2i(2,2),KEY_1)
		clock_until("freshly mined crystal delivered",func():return g.sim.crystals>=1,75.)
		act("road",Vector2i(1,6))
		act("power_station",Vector2i(2,6))
		if not check(g.sim.structures.get(Vector2i(2,6),{}).get("powered",false) and g.sim.structures[WORKSHOP].powered,"backup generator not connected "+str(g.sim.message)):return
		var candidate:=-1
		for i in 2000:
			g._process(1./30.)
			candidate=g.sim.workers.find_custom(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="spanner")
			if candidate>=0:break
		if not check(candidate>=0 and g.sim.workers[candidate].get("engineer",false) and not g.sim.workers[candidate].get("tools",[]).has("spanner") and PLANT in g.sim.pending_repairs(),"engineer did not start physical tool retrieval"):return
		key(KEY_F5)
		var data:Dictionary=Save.read_slot()
		if not check(data.state.workers[candidate].get("tool_pending")=="spanner","fetch save not persisted"):return
		print("M24_SPANNER_TRANSIT_SAVED from=",g.sim.workers[candidate].cell," to=",g.sim.base)

	else:
		await launch_row(23);g.set_process(false)
		act("power_station",PLANT);act("support_station",SUPPORT);act("upgrade",SUPPORT)
		for tile in [Vector2i(1,8),Vector2i(1,7)]:act("road",tile)
		g.hud.select_mode("upgrade_station")
		while g._dock_facing!=Vector2i.LEFT:g.hud.dock_orientation_requested.emit()
		act("upgrade_station",WORKSHOP)
		if not check(g.sim.structures.get(WORKSHOP,{}).get("powered",false),"workshop is not powered"):return
		for i in 720:
			g.sim.advance(.05);g._update_fog()
		g._process(0.0)
		if not check(g.sim.structures[PLANT].get("integrity",100)==30 and not g.sim.workers.any(func(w):return w.get("engineer",false)),"natural damage must reach 30 without engineer"):return
		print("M24 damaged plant=",g.sim.structures[PLANT]," workshop=",g.sim.structures[WORKSHOP]," stock=",g.sim.ore,"/",g.sim.crystals)
		await repair_button()
		if not check(PLANT in g.sim.pending_repairs(),"repair did not wait"):return
		if not check(g.hud._repair.text.contains("очереди"),"pending repair not visible"):return
		# The waiting button remains clickable even though active repair is locked.
		input_click(g.hud._repair.get_global_rect().get_center());await process_frame
		if not check(g.sim.pending_repairs().is_empty() and not g.hud._repair.text.contains("очереди") and not g.sim.workers.any(func(w):return w.state=="training_engineer"),"cancel dark repair"):return
		input_click(g.hud._repair.get_global_rect().get_center());await process_frame
		if not check(PLANT in g.sim.pending_repairs(),"requeue after cancellation"):return
		print("M24 pending job training count=",g.sim.workers.filter(func(w):return w.state=="training_engineer").size())
		key(KEY_F5)
		var data:Dictionary=Save.read_slot()
		if not check(data.get("state",{}).get("resource_priority",{}).get("pending_repairs",[])==[PLANT],"save failed"):return
		var corrupt:=data.duplicate(true);corrupt.state.resource_priority.pending_repairs=[PLANT,PLANT]
		if not check(Save._prepare(corrupt).is_empty(),"malformed repeated repair accepted"):return
		print("M24_AUTOMATIC_REPAIR_SAVED")
	g.queue_free();await process_frame;await process_frame;quit()
