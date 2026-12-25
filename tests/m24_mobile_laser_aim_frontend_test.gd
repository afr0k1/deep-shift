extends "res://tests/m24_empty_large_cutter.gd"

func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
	var index:int=g.sim.workers.find_custom(func(w):return w.vehicle=="large_laser_cutter")
	if not check(g.current_id=="m24" and index>=0,"cold actual M24 cutter"):return
	if "again" in args:
		if not check(g.sim.workers[index].crusher_pulses==3 and g.sim.workers[index].cell==Vector2i(9,5) and g.sim.cells[Vector2i(10,6)]=="floor","cold saved angular charge and mined target"):return
		print("ANGULAR_M24_COLD_OK 3 remaining charged pulses, wall gone")
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080)]:
			root.size=size;await process_frame;await process_frame
			for density in ["compact","auto","large"]:
				g.hud.set_ui_scale(density);await process_frame
				if not check(pick_rig(g.world.fleets[index],index),"actual cutter selection for adaptive icon "+str(size)+density):return
				var button:Button=g.hud._tools["crusher_beam"][0]
				var box:=button.get_global_rect()
				if not check(button.is_visible_in_tree() and not button.disabled and box.size.x>20 and box.size.y>20 and Rect2(Vector2.ZERO,Vector2(root.size)).encloses(box),"usable laser button "+str(size)+density+str(box)):return
				for id in g.hud._tools:
					var other:Button=g.hud._tools[id][0]
					if other!=button and other.is_visible_in_tree() and not check(not other.get_global_rect().intersects(box),"button overlap "+id+str(size)+density):return
				input_click(box.get_center());await process_frame
				if not check(g.mode=="crusher_beam" and g.world.mobile_mining_index==index,"actual laser button routes "+str(size)+density):return
				key(KEY_1)
				if not check(g.world.mobile_mining_index==-1,"exit laser mode") :return
				print("ANGULAR_M24_RAIL_LAYOUT_OK ",size," ",density," ",box)
		g.queue_free();await process_frame;quit();return
	var from:Vector2i=g.sim.workers[index].cell
	var options:Array=[]
	for target in g.sim.cells:
		if g.sim.cells[target] not in ["wall","dirt","hard_rock"] or not g.sim.revealed.has(target) or g.sim.queued.has(target) or g.sim.workers.any(func(w):return w.target==target or w.cell==target):continue
		for y in range(-2,3):
			for x in range(-2,3):
				if x==0 or y==0:continue
				var post:Vector2i=target+Vector2i(x,y)
				if not g.sim.revealed.has(post) or g.sim.cells.get(post,"") not in ["floor","rubble"] or g.sim.structures.has(post) or g.sim.construction_sites.has(post) or not g.sim.mobile_mining_line_clear(post,target):continue
				var route=g.sim._route(from,post,false)
				if route!=null:options.append({"post":post,"target":target,"score":route.size()})
	options.sort_custom(func(a,b):return a.score<b.score)
	if not check(not options.is_empty(),"no real available angular wall in M24"):return
	var post:Vector2i=options[0].post;var target:Vector2i=options[0].target
	print("ANGULAR_M24_CHOSEN ",post," -> ",target)
	if post!=from:
		if not check(pick_rig(g.world.fleets[index],index),"real cutter select"):return
		# Same physical movement entry point the ground pointer emits. The shot
		# itself below must still go through genuine hover and viewport click.
		g.world.ground_command.emit(post)
		clock_until("actual drive to angular firing point",func():return g.sim.workers[index].cell==post and g.sim.workers[index].state=="idle",45.)
		if not check(g.sim.workers[index].cell==post and g.sim.workers[index].state=="idle","vehicle did not drive to angular line"):return
	if not check(pick_rig(g.world.fleets[index],index),"real vehicle selection prior to mine"):return
	var action:Button=g.hud._tools["crusher_beam"][0]
	if not check(action.is_visible_in_tree() and not action.disabled,"select mining mode from real HUD"):return
	input_click(action.get_global_rect().get_center());await process_frame
	if not check(g.mode=="crusher_beam" and g.world.mobile_mining_index==index,"actual mode active mode="+str(g.mode)+" aim="+str(g.world.mobile_mining_index)+" selection="+str(g._selected_vehicle)+" target="+str(index)+" button="+str(action.get_global_rect())+" hovered="+str(root.gui_get_hovered_control())):return
	focus(target)
	var at:=screen_cell(target)
	for i in 12:
		if at.is_finite() and not g.world._is_crew_pointer_blocked(at):break
		key(KEY_Q);g.world.render(g.sim,0.);at=screen_cell(target)
	if not check(at.is_finite() and not g.world._is_crew_pointer_blocked(at),"actual target under pointer clear of HUD"):return
	var chassis:Node3D=g.world.miners[index]
	var rig:Node3D=g.world.fleets[index]
	var emitter:Node3D=rig.find_child("BeamEmitter",true,false)
	var yaw:float=chassis.rotation.y
	var stock:int=g.sim.crystals
	var motion:=InputEventMouseMotion.new();motion.position=at;root.push_input(motion,true);await process_frame
	var vec:Vector3=g.world.to_global(Vector3(target.x,.53,target.y))-emitter.global_position
	var axis:=Vector2(emitter.global_basis.z.x,emitter.global_basis.z.z).normalized()
	if not check(axis.dot(Vector2(vec.x,vec.z).normalized())>.995 and absf(angle_difference(chassis.rotation.y,yaw))<.001 and g.sim.crystals==stock and g.sim.cells[target] in ["wall","dirt","hard_rock"],"hover aims emitter without rotation, mining, or charge"):return
	input_click(at);g._process(0.);await process_frame
	if not check(g.sim.cells[target]=="floor" and g.sim.crystals==stock-1 and g.sim.workers[index].crusher_pulses==3 and absf(angle_difference(chassis.rotation.y,yaw))<.001 and g.world.has_node("CrusherMiningPulse"),"diagonal input, charge, opened wall, no chassis spin"):return
	key(KEY_F5)
	var data:=Save.read_slot()
	if not check(data.state.cells[target]=="floor" and data.state.workers[index].crusher_pulses==3,"angular shot saves physical wall and charge"):return
	print("ANGULAR_M24_REAL_OK ",post," -> ",target," stock ",stock,"->",g.sim.crystals," emitter yaw ",emitter.rotation.y," stationary chassis ",yaw)
	g.queue_free();await process_frame;await process_frame;quit()
