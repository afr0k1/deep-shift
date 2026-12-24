extends "support/screen_player.gd"
const Relay=preload("res://missions/drill_relay.gd")
const Save=preload("res://game/mission_save.gd")
var id:String
func go():
	root.size=Vector2i(800,480) if OS.get_cmdline_user_args().has("800x480") else Vector2i(1280,720)
	var args=OS.get_cmdline_user_args()
	id=args[0];captures=DisplayServer.get_name()!="headless" and args[-1].is_absolute_path()
	g=Game.instantiate();root.add_child(g);await process_frame
	var training:Button
	for b in g.menu._content.get_children():
		if b is Button and b.text=="Обучение":training=b
	assert(training!=null)
	input_click(training.get_global_rect().get_center());await process_frame
	assert(g.menu._page=="training" and g.menu._rows.size()==8)
	var i=int(id.substr(1))-1
	for n in 10:
		var j=g.menu._rows.find(root.gui_get_focus_owner())
		if j<0 or j==i:break
		key(KEY_DOWN if j<i else KEY_UP);await process_frame
	var row:Button=g.menu._rows[i]
	input_click(row.get_global_rect().get_center());await process_frame
	var start:Button=row.get_node(row.focus_neighbor_right);assert(not start.disabled)
	input_click(start.get_global_rect().get_center());await process_frame
	assert(g.current_id==id and g.world.view_mode=="top");g.set_process(false);g._process(0.)
	if id=="t06":await t06()
	elif id=="t07":await t07()
	elif id=="t08":await t08()
	else:quit(1);return
	if not g.sim.finished or g.sim.failed or not g.completed.has(id) or not g.hud._victory.visible:
		push_error("No mission victory through tutorial menu: "+id);quit(1);return
	await shot(id+"-report")
	print("WINDOW_TRAINING_OK ",id," display=",DisplayServer.get_name()," air=",g.sim.oxygen_remaining," delivered=",g.sim.delivered_crystals," repelled=",g.sim.monsters_repelled)
	quit()
func check_stock_save():
	var before=[g.sim.elapsed_ticks,g.sim.ore,g.sim.crystals,g.sim.workers.duplicate(true),g.sim.oxygen_remaining]
	key(KEY_ESCAPE);assert(g.pause_menu.visible);await process_frame;await process_frame
	input_click(g.pause_menu._save.get_global_rect().get_center())
	assert(Save.read_slot().get("mission_id")==id)
	for b in g.pause_menu._buttons:
		if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
	await process_frame
	assert(g.menu.visible);input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false)
	assert(before==[g.sim.elapsed_ticks,g.sim.ore,g.sim.crystals,g.sim.workers,g.sim.oxygen_remaining])
func t06():
	assert(g.hud._objective.text.contains("1/3"))
	cell(Vector2i(3,7),KEY_2)
	clock_until("connected road",func():return g.sim.roads.get(Vector2i(3,7),false),25.)
	cell(Vector2i(3,6),KEY_3)
	assert(not g.sim.structures.has(Vector2i(3,6)) and g.sim.construction_sites.has(Vector2i(3,6)))
	await check_stock_save()
	g._process(0.);assert(g.hud._objective.text.contains("Строится электростанция"))
	await shot("t06-physical-project")
	clock_until("workers finish power plant",func():return g.sim.structures.get(Vector2i(3,6),{}).get("powered",false),40.)
	assert(not g.sim.finished and g.hud._objective.text.contains("3/3"))
	cell(Vector2i(3,5),KEY_5)
	clock_until("connected life support",func():return g.sim.finished,45.)
	assert(g.sim.structures[Vector2i(3,5)].powered and g.sim.oxygen_remaining>0.)

func t08():
	var fence:=Vector2i(5,7)
	cell(fence,KEY_F);assert(not g.sim.structures.has(fence))
	cell(Vector2i(4,7),KEY_2);cell(Vector2i(4,6),KEY_3);cell(fence,KEY_F)
	assert(g.sim.structures[fence].powered and not g.sim.finished)
	clock_until("creature leaves its den",func():return g.sim.monsters.any(func(m):return m.state=="roaming"),40.)
	assert(not g.sim.finished and g.sim.monsters_repelled==0 and g.hud._objective.text.contains("Ограда под током"))
	await shot("t08-active-defence")
	await check_stock_save()
	clock_until("creature physically retreats",func():return g.sim.finished,100.)
	assert(g.sim.monsters_repelled==1)

func t07():
	assert(g.sim.classic_drill_relay() and g.sim.parked_vehicles.size()==3 and g.sim.workers[0].vehicle=="")
	cell(Relay.CLASSIC_HAND_FACE,KEY_1)
	clock_until("hand drill reveals first bay",func():return g.sim.cells[Relay.CLASSIC_HAND_FACE]=="floor" and g.sim.revealed.has(Relay.CLASSIC_DIGGER),35.)
	for i in 3:
		if i>0:await dismount()
		if i==0 or g._selected_miner!=0:select_unit("miner")
		select_unit("parked",[Relay.CLASSIC_DIGGER,Relay.CLASSIC_GRINDER,Relay.CLASSIC_CRUSHER][i])
		var b:Button=g.hud._parking_action
		assert(b.is_visible_in_tree() and not b.disabled and g.hud._parking_mode=="board")
		input_click(b.get_global_rect().get_center())
		clock_until("board "+Relay.VEHICLES[i],func():return g.sim.workers[0].vehicle==Relay.VEHICLES[i],45.)
		cell(Relay.CLASSIC_FACES[i],KEY_1)
		clock_until("physical contact "+Relay.VEHICLES[i],func():return g.sim.workers[0].state=="digging" and g.sim.workers[0].progress>.1,45.)
		assert(g.hud._objective.text.contains("идёт бурение"))
		if "contact-proof" in OS.get_cmdline_user_args():await contact_proof(i)
		if i==1:
			await check_stock_save()
			await shot("t07-grinder-in-contact")
			if "mask" in OS.get_cmdline_user_args():
				g.world.fleets[0].hide()
				await shot("t07-grinder-hidden-control")
				g.world.fleets[0].show()
		clock_until("passage opened "+Relay.VEHICLES[i],func():return g.sim.cells[Relay.CLASSIC_FACES[i]]=="floor",40.)
	if "contact-proof" in OS.get_cmdline_user_args():assert(g.world._rig_cuttings._active.is_empty())
	select_unit("driver")
	var point:=screen_cell(Relay.CLASSIC_EXIT)
	for turn in 36:
		if point.is_finite():break
		key(KEY_Q);g.world.render(g.sim,0.);point=screen_cell(Relay.CLASSIC_EXIT)
	assert(point.is_finite())
	for down in [true,false]:
		var btn:=InputEventMouseButton.new();btn.button_index=MOUSE_BUTTON_RIGHT;btn.position=point;btn.pressed=down;root.push_input(btn,true)
	clock_until("park Chrome Crusher",func():return g.sim.workers[0].cell==Relay.CLASSIC_EXIT and g.sim.workers[0].state=="idle",45.)
	await dismount()
	assert(g.sim.parked_vehicles.has(Relay.CLASSIC_EXIT))
	cell(Relay.CLASSIC_CRYSTAL,KEY_G)
	clock_until("return crystal to depot",func():return g.sim.finished,75.)
	assert(g.sim.delivered_crystals==1)

func dismount():
	select_unit("driver")
	var b:Button=g.hud._parking_action
	assert(g.hud._parking_mode=="exit" and b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());g._process(0.);await process_frame
	assert(g.sim.workers[0].vehicle=="")
func select_unit(kind:String,c:=Vector2i(-1,-1)):
	key(KEY_1);g.world.render(g.sim,0.)
	var obj:Node3D=g.world.miners[0] if kind=="miner" else g.world.fleets[0] if kind=="driver" else g.world.parked[c]
	for rot in 12:
		var center:Vector2=g.world.cam.unproject_position(obj.global_position+Vector3.UP*.35)
		for y in range(-24,25,2):
			for x in range(-24,25,2):
				var u:=center+Vector2(x,y)
				if not Rect2(Vector2(2,2),Vector2(root.size)-Vector2(4,4)).has_point(u) or g.hud.blocks_crew_pointer(u):continue
				var floor=g.world._pick(u)
				var driver=g.world._pick_vehicle(u,g.world._pick_distance_sq,floor)
				var parked=g.world._pick_parked_vehicle(u,g.world._pick_distance_sq,floor)
				var person=g.world._pick_miner(u,g.world._pick_distance_sq)
				if (kind=="driver" and driver==0) or (driver<0 and ((kind=="parked" and parked==c) or (kind=="miner" and not g.world.parked.has(parked) and person==0))):
					input_click(u);g._process(0.)
					print("SELECT ",kind," pixel=",u," parking mode=",g.hud._parking_mode)
					return
		key(KEY_Q);g.world.render(g.sim,0.)
	assert(false,"No visible "+kind+" at "+str(c))

func contact_proof(i:int):
	var w:Dictionary=g.sim.workers[0]
	var rig:Node3D=g.world.fleets[0]
	var bit:Node3D=rig.find_child("DrillHead" if i==2 else "Bit",true,false)
	var axis:=rig.global_basis.z.normalized()
	var start:=bit.global_position-axis*(bit.global_position-rig.global_position).dot(axis)
	var wall:MeshInstance3D=g.world.terrain[w.target]
	var distance:float=g.world._chrome_visual_contact(wall,start,axis)
	var contact:=start+axis*distance
	var bounds:AABB=g.world._local_mesh_bounds(bit,bit.global_transform)
	var near:=INF;var far:=-INF
	for n in 8:
		var depth:float=(bounds.get_endpoint(n)-start).dot(axis)
		near=minf(near,depth);far=maxf(far,depth)
	print("EXPOSURE ",w.vehicle," wall=",distance," head near/far=",near," ",far," visible length=",clampf(distance-near,0.,far-near))
	print("FACE ",w.vehicle," axis=",axis," point=",contact," screen=",g.world.cam.unproject_position(contact)," wall=",w.target," worker=",w.cell)
	for phase in ["A","B"]:
		for tick in (2 if phase=="A" else 7):
			g._process(1./30.);frame+=1
		assert(g.sim.workers[0].state=="digging")
		print("HEAD ",w.vehicle," ",phase," spin=",bit.rotation," progress=",g.sim.workers[0].progress)
		await shot(w.vehicle+"-"+phase)
	assert(g.world._rig_cuttings._active.has(0))
	if i==1:
		assert(clampf(distance-near,0.,far-near)>.38)
		key(KEY_ESCAPE);await process_frame;assert(g.pause_menu.visible and g.world._rig_cuttings._active.is_empty())
		key(KEY_ESCAPE);await process_frame;g._process(0.)
