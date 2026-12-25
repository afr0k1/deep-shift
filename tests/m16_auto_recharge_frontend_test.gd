extends "res://tests/m16_laser_recharge_frontend_test.gd"
func press(b:Button):
	assert(b.visible and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;g.set_process(false)
func open_services():
	if not g.hud._jobs_open:await press(g.hud._job_disclosure)
	if not g.sim.service_jobs_enabled():await press(g.hud._service_jobs_button)
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if not check(g.current_id=="m16" and g.sim.battery_mode and g.sim.cells[SECOND]=="floor","authored real M16 slot"):return
	if "old" in args:
		# Executed separately using the previous immutable version to write a
		# real seven-row legacy-service slot, not a fabricated old envelope.
		await open_services()
		if not check(not g.sim.job_order.has("recharge") and g.sim.job_order.size()==7,"older version real service desk"):return
		key(KEY_F5);print("OLD_RECHARGE_SERVICE_SLOT_READY");quit();return
	if "migrate" in args:
		if not check(g.sim.service_jobs_enabled() and g.sim.job_order.has("recharge") and not g.sim.job_enabled("recharge") and g.sim.discharged_crystals==1,"old service slot gains paused row, old energy untouched"):return
		if not check(g.sim.job_order.filter(func(k):return k!="recharge")==["repair","brace","driver","dig","clear","build","haul"],"old relative ranks retained"):return
		key(KEY_F5);print("OLD_RECHARGE_SERVICE_MIGRATION_OK paused new row, unchanged old ranks and reserve");quit();return
	if "queue" in args:
		if not check(g.sim.discharged_crystals==1 and g.sim.crystals==1,"real depleted crystal from paid laser"):return
		await open_services()
		await press(g.hud._split_jobs_button)
		if not check(g.sim.job_order.size()==9 and g.sim.job_order.has("recharge") and not g.sim.job_enabled("recharge"),"nine rows, auto recharge initially paused"):return
		for i in 12:g._process(1./30.)
		if not check(g.sim.discharged_crystals==1 and not g.sim.workers.any(func(w):return w.state in ["battery_pickup","recharge_deliver","recharging"]),"no automatic reservation while paused"):return
		# All 9 ranks visible and click-able, even with actual energy seam
		# inspector. Check scaled global geometry instead of a mock image.
		await select_structure(SEAM)
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080)]:
			root.size=size;await process_frame;await process_frame
			for density in ["compact","auto","large"]:
				g.hud.set_ui_scale(density);g._process(0.);await process_frame
				var h=g.hud
				var box:Rect2=h._priority.get_global_rect()
				if not check(Rect2(Vector2.ZERO,Vector2(root.size)).encloses(box) and not box.intersects(h._head.get_global_rect()) and not box.intersects(h._steering.get_global_rect()) and not box.intersects(h._rail.get_global_rect()) and not box.intersects(h._inspection.get_global_rect()),"nine-row desk geometry "+str(size)+density+" "+str(box)):return
				if not check(h._energy_action.visible and not h._energy_action.disabled and not box.intersects(h._energy_action.get_global_rect()),"actual manual seam button accessible"):return
				await press(h._job_rows.recharge[3])
				if not check(g.sim.job_order.front()=="recharge","actual highest rank clicked"):return
				print("RECHARGE_9ROW_LAYOUT ",size," ",density)
		root.size=Vector2i(1280,720);g.hud.set_ui_scale("auto");await process_frame
		# Keep 2 accessible workers physically busy, with a third available
		# for a competing marked west wall. No hidden target is manufactured.
		var left:Array=[]
		for i in g.sim.workers.size():
			if g.sim.workers[i].state=="idle" and g.sim._route(g.sim.workers[i].cell,g.sim.base,false)!=null:left.append(i)
		if not check(left.size()==3,"three physical connected crew "+str(left)):return
		for i in left.slice(0,2):
			var w:Dictionary=g.sim.workers[i];var best:=Vector2i(-1,-1);var distance:=0
			for c in g.sim.revealed:
				if c.x>12 or g.sim.cells.get(c,"")!="floor" or g.sim.structures.has(c) or c==SEAM:continue
				var route=g.sim._route(w.cell,c,false)
				if route!=null and route.size()>distance:best=c;distance=route.size()
			if not check(distance>=5,"actual long worker route"):return
			key(KEY_1);g.world.miner_pressed.emit(i);g.world.ground_command.emit(best)
		var target:=Vector2i(-1,-1)
		for c in g.sim.revealed:
			if c.x<12 and g.sim.cells.get(c,"") in ["wall","crystal","ore"] and g.sim._route(g.sim.workers[left[2]].cell,c,true)!=null:
				target=c;break
		if not check(target.x>=0,"actual west target"):return
		act("dig",target)
		await open_services()
		if not check(g.sim.job_order.front()=="recharge" and g.sim.queued.has(target) and g.sim.workers[left[2]].state=="idle","recharge and ordinary dig compete pending"):return
		await press(g.hud._job_rows.recharge[0])
		# UI press does not advance simulation; one dispatcher invocation
		# must choose the sole free physically connected worker for recharge.
		for tick in 5:
			g._process(1./30.)
			if g.sim.workers[left[2]].state!="idle":break
		print("AUTO_DISPATCH_DIAG left=",left," stock=",g.sim.crystals," spent=",g.sim.discharged_crystals," enabled=",g.sim.job_enabled("recharge")," queue=",g.sim.queued," ranks=",g.sim.job_order," worker states=",g.sim.workers.map(func(w):return [w.cell,w.state,w.target,w.cargo])," dirty=",g.sim._dirty," msg=",g.sim.message)
		if not check(g.sim.workers[left[2]].state in ["battery_pickup","recharge_deliver","recharging"] and g.sim.workers[left[2]].target==SEAM and g.sim.crystals==1 and g.sim.discharged_crystals==0 and not g.sim.workers.any(func(w):return w.state=="digging" and w.target==target),"ranked automatic recharge precedes competing drill"):return
		await press(g.hud._job_rows.recharge[0])
		if not check(not g.sim.job_enabled("recharge") and g.sim.workers[left[2]].state in ["battery_pickup","recharge_deliver","recharging"],"pause preserves physical commitment"):return
		key(KEY_F5);print("M16_AUTO_RECHARGE_COLD_READY worker=",left[2]," other=",target," charged=",g.sim.crystals)
	elif "finish" in args:
		var worker:int=g.sim.workers.find_custom(func(w):return w.target==SEAM and w.state in ["battery_pickup","recharge_deliver","recharging"])
		if not check(worker>=0 and not g.sim.job_enabled("recharge") and g.sim.job_order.front()=="recharge" and g.sim.crystals==1 and g.sim.discharged_crystals==0,"cold rank, paused, physical reservation"):return
		clock_until("automatic reserved crystal reaches real seam",func():return g.sim.workers[worker].state=="recharging" and g.sim.workers[worker].cargo=="discharged",20.)
		clock_until("real charged delivery despite subsequent pause",func():return g.sim.crystals==2 and g.sim.workers[worker].cargo.is_empty(),20.)
		if not check(g.sim.crystals==2 and g.sim.discharged_crystals==0 and not g.sim.job_enabled("recharge"),"exact committed return without duplicate"):return
		await open_services();await press(g.hud._service_jobs_button)
		if not check(not g.sim.job_order.has("recharge") and g.sim.job_order.size()==5 and not g.sim.service_jobs_enabled(),"merge removes automatic recharge not manual seam"):return
		await select_structure(SEAM)
		if not check(g.hud._energy_action.visible and g.hud._energy_action.disabled,"manual seam remains, zero depleted available"):return
		print("M16_AUTO_RECHARGE_REAL_OK exact 1->2, paused commitment and ordinary ranks after merge")
	g.queue_free();await process_frame;await process_frame;quit()
