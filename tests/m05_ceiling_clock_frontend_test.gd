extends "res://tests/m24_empty_large_cutter.gd"

const CELL:=Vector2i(6,7)
func snapshot(node:Node3D)->Array:
	var result:Array=[]
	for child in node.get_children():
		if child is MeshInstance3D and child.visible:
			var row:Array=[child.get_index(),child.transform]
			if child.material_override is ShaderMaterial:
				row.append(child.material_override.get_shader_parameter("motion_time"))
				row.append(child.material_override.get_shader_parameter("density"))
			result.append(row)
		elif child is OmniLight3D:result.append([child.get_index(),child.light_energy])
	return result
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	var baseline:bool="baseline" in args
	if "read-warning" in args:
		assert(g.menu._continue_button.visible)
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		assert(g.current_id=="m05" and g.sim.ceiling_hazards[CELL].warning)
		var proof:=FileAccess.open("user://ceiling_warning_proof",FileAccess.READ)
		assert(proof!=null)
		var data:Array=proof.get_var()
		assert(g.sim.elapsed_active_seconds()==data[0] and snapshot(g.world._ceiling_warnings[CELL])==data[1])
		print("M05_CEILING_COLD_PROCESS_WARNING_OK pose exactly restored")
		var faster:Button=g.hud._flight_buttons.back()
		for k in 3:input_click(faster.get_global_rect().get_center());await process_frame
		assert(g.speed==2.0)
		while not g.sim.ceiling_hazards[CELL].done:g._process(.05)
		assert(g.world._ceiling_bursts.has(CELL))
		var start:float=g.world._ceiling_bursts[CELL].start
		var last:float=start
		while g.world._ceiling_bursts.has(CELL):
			last=g.sim.elapsed_active_seconds()
			g._process(.05)
		var end:float=g.sim.elapsed_active_seconds()
		assert(last-start<1.95 and end-start>=1.95 and end-start<2.10)
		assert(g.sim.rubble_depth[CELL]==2)
		print("M05_CEILING_2X_BURST_LIFETIME_OK elapsed=",end-start," previous=",last-start)
		quit();return
	g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame
	await launch_row(4);g.set_process(false);g._process(0.)
	assert(g.current_id=="m05" and g.sim.revealed.has(CELL))
	while not g.sim.ceiling_hazards[CELL].warning:
		g._process(.05)
	assert(g.world._ceiling_warnings.has(CELL))
	g._process(.45)
	var elapsed:float=g.sim.elapsed_active_seconds()
	var warning:Node3D=g.world._ceiling_warnings[CELL]
	var w0:=snapshot(warning)
	assert(not w0.is_empty())
	key(KEY_ESCAPE);await process_frame
	assert(g.pause_menu.visible)
	await create_timer(.32).timeout
	g.world.render(g.sim,.20)
	var w1:=snapshot(warning)
	assert(g.sim.elapsed_active_seconds()==elapsed)
	print("M05_CEILING_WARNING paused time=",elapsed," pose_equal=",w0==w1," visible=",w1.size())
	if baseline:assert(w0!=w1)
	else:assert(w0==w1)
	input_click(g.pause_menu._save.get_global_rect().get_center());await process_frame
	if "write-warning" in args:
		var proof:=FileAccess.open("user://ceiling_warning_proof",FileAccess.WRITE)
		assert(proof!=null)
		proof.store_var([elapsed,w0]);proof.close()
		print("M05_CEILING_WARNING_SAVED",elapsed)
		quit();return
	for b in g.pause_menu._buttons:
		if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
	await process_frame
	assert(g.menu.visible)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
	assert(g.current_id=="m05" and g.sim.elapsed_active_seconds()==elapsed and g.sim.ceiling_hazards[CELL].warning)
	if not baseline:assert(snapshot(g.world._ceiling_warnings[CELL])==w0)
	print("M05_CEILING_MENU_CONTINUE_WARNING pose=",snapshot(g.world._ceiling_warnings[CELL])==w0)
	while not g.sim.ceiling_hazards[CELL].done:g._process(.05)
	assert(g.sim.rubble_depth[CELL]==2 and g.world._ceiling_bursts.has(CELL))
	for k in 16:g._process(.05)
	if baseline:
		for wait in 10:
			if not g.world._ceiling_bursts.has(CELL):break
			if snapshot(g.world._ceiling_bursts[CELL].node).any(func(row):return row.size()==4):break
			await create_timer(.12).timeout
			g.world.render(g.sim,0.)
	var node:Node3D=g.world._ceiling_bursts[CELL].node
	var b0:=snapshot(node)
	var dust_count:=0;var dust_clock:float=-1.
	for row in b0:
		if row.size()==4:dust_count+=1;dust_clock=float(row[2]) if row[2]!=null else -1.0
	print("M05_CEILING_BURST dust_count=",dust_count," clock=",dust_clock)
	assert(dust_count>0)
	if not baseline:assert(dust_clock>=.50 and dust_clock<=.75)
	key(KEY_ESCAPE);await process_frame
	var t:float=g.sim.elapsed_active_seconds()
	await create_timer(.35 if baseline else 2.1).timeout
	g.world.render(g.sim,.20)
	var b1:=snapshot(node)
	print("M05_CEILING_BURST paused pose_equal=",b0==b1," time=",t)
	assert(g.sim.elapsed_active_seconds()==t)
	if baseline:assert(b0!=b1)
	else:assert(b0==b1)
	# A fresh Continue keeps the applied impact, not a second debris event.
	input_click(g.pause_menu._save.get_global_rect().get_center());await process_frame
	for b in g.pause_menu._buttons:
		if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
	await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
	assert(g.sim.ceiling_hazards[CELL].done and g.sim.rubble_depth[CELL]==2 and g.world._ceiling_bursts.is_empty())
	print("M05_CEILING_APPLIED_SAVE_OK exactly two rubble layers, no replay")
	quit()
