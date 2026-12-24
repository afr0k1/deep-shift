extends "support/screen_player.gd"
const Relay=preload("res://missions/drill_relay.gd")
const Save=preload("res://game/mission_save.gd")
var id:String
var rate:=24
var out:String
func tick():
	# Only the excluded lead-in/end skip 3D rasterization; continuous exported
	# interval is entirely rendered, and no work or time is skipped.
	var n:=Engine.get_process_frames()
	root.disable_3d=n<403 or n>1000
func go():
	root.size=Vector2i(1280,720)
	var args=OS.get_cmdline_user_args()
	rate=int(args[2]);out=args[1];id=args[0];captures=DisplayServer.get_name()!="headless" and args[-1].is_absolute_path()
	g=Game.instantiate();root.add_child(g)
	root.disable_3d=true # instrumented replay only: keep actual window, inputs, camera and mixer; suppress 3D raster cost
	await process_frame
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
	assert(g.current_id=="t07" and is_equal_approx(g.speed,1.0))
	await hold(1.7)
	await t07()
	await hold(1.5)
	print("CAPTURE_END ",Engine.get_process_frames()," finished=",g.sim.finished)
	quit()
func hold(sec:float):
	for j in ceili(sec*rate):await process_frame
func watch(label:String,predicate:Callable,timeout:float):
	var remaining:=ceili(timeout*rate)
	while not predicate.call() and remaining>0:
		await process_frame
		remaining-=1
	if not predicate.call():push_error("capture timeout "+label);quit(1)
	print("CAPTURE_EVENT ",Engine.get_process_frames()," ",label," display=",g.hud._objective.text)
func t07():
	assert(g.sim.classic_drill_relay() and g.sim.parked_vehicles.size()==3 and g.sim.workers[0].vehicle=="")
	cell(Relay.CLASSIC_HAND_FACE,KEY_1)
	await watch("hand drill reveals first bay",func():return g.sim.cells[Relay.CLASSIC_HAND_FACE]=="floor" and g.sim.revealed.has(Relay.CLASSIC_DIGGER),35.)
	for i in 3:
		if i>0:await dismount()
		await hold(1.25)
		if i==0:select_unit("miner")
		await hold(.6)
		select_unit("parked",[Relay.CLASSIC_DIGGER,Relay.CLASSIC_GRINDER,Relay.CLASSIC_CRUSHER][i])
		var b:Button=g.hud._parking_action
		assert(b.is_visible_in_tree() and not b.disabled and g.hud._parking_mode=="board")
		input_click(b.get_global_rect().get_center())
		await watch("board "+Relay.VEHICLES[i],func():return g.sim.workers[0].vehicle==Relay.VEHICLES[i],45.)
		await hold(.9)
		cell(Relay.CLASSIC_FACES[i],KEY_1)
		await watch("physical contact "+Relay.VEHICLES[i],func():return g.sim.workers[0].state=="digging" and g.sim.workers[0].progress>.1,45.)
		if i==1 and not "rehearsal" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[1]+"/T07-Grinder-contact.png")
		assert(g.hud._objective.text.contains("идёт бурение"))
		if i==1:
			await hold(0.35)
			pass
		await watch("passage opened "+Relay.VEHICLES[i],func():return g.sim.cells[Relay.CLASSIC_FACES[i]]=="floor",40.)
	select_unit("driver")
	var point:=screen_cell(Relay.CLASSIC_EXIT)
	for attempt in 20:
		if point.is_finite():break
		key(KEY_Q)
		await hold(.23)
		point=screen_cell(Relay.CLASSIC_EXIT)
	assert(point.is_finite())
	for down in [true,false]:
		var btn:=InputEventMouseButton.new();btn.button_index=MOUSE_BUTTON_RIGHT;btn.position=point;btn.pressed=down;root.push_input(btn,true)
	await watch("park Chrome Crusher",func():return g.sim.workers[0].cell==Relay.CLASSIC_EXIT and g.sim.workers[0].state=="idle",45.)
	await dismount()
	assert(g.sim.parked_vehicles.has(Relay.CLASSIC_EXIT))
	cell(Relay.CLASSIC_CRYSTAL,KEY_G)
	await watch("return crystal to depot",func():return g.sim.finished,75.)
	assert(g.sim.delivered_crystals==1)

func dismount():
	select_unit("driver")
	var car=g.sim.workers[0].vehicle
	var at:Vector2i=g.sim.workers[0].cell
	var live:Node3D=g.world.fleets[0]
	var before=live.global_basis.z.normalized()
	var b:Button=g.hud._parking_action
	assert(g.hud._parking_mode=="exit" and b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
	assert(g.sim.workers[0].vehicle=="")
	await process_frame
	var after:Vector3=g.world.parked[at].global_basis.z.normalized()
	print("PARK_DIRECTION ",car," before=",before," after=",after," snap_degrees=",rad_to_deg(before.angle_to(after)))
	if car=="chrome_crusher":
		var side:=Vector2i(17,4)
		var d:=screen_cell(side)
		for attempt in 12:
			if d.is_finite() and not g.hud.blocks_crew_pointer(d):break
			key(KEY_Q);await hold(.23);d=screen_cell(side)
		assert(d.is_finite() and not g.hud.blocks_crew_pointer(d))
		# Dismount already selected this miner. Walk off to the cross aisle,
		# so the return approaches the stationary east-facing rig from the side.
		for down in [true,false]:
			var e:=InputEventMouseButton.new();e.position=d;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
		await watch("worker on side aisle",func():return g.sim.workers[0].cell==side and g.sim.workers[0].state=="idle",35.)
		select_unit("miner");select_unit("parked",at)
		var board:Button=g.hud._parking_action
		assert(g.hud._parking_mode=="board" and board.is_visible_in_tree() and not board.disabled)
		input_click(board.get_global_rect().get_center())
		await watch("remount parked from side",func():return g.sim.workers[0].vehicle=="chrome_crusher",35.)
		await hold(.55)
		var mounted:Vector3=g.world.fleets[0].global_basis.z.normalized()
		print("REBOARD_DIRECTION parked=",after," occupied=",mounted," diff=",rad_to_deg(after.angle_to(mounted)))
		key(KEY_F5);await process_frame
		key(KEY_ESCAPE);await process_frame
		var clicked=false
		for mb in g.pause_menu._buttons:
			if mb.text=="Главное меню":
				input_click(mb.get_global_rect().get_center());clicked=true;break
		assert(clicked);await process_frame;await process_frame
		assert(g.menu.visible and not g.menu._continue_button.disabled)
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;await process_frame
		assert(g.current_id=="t07" and g.sim.workers[0].vehicle=="chrome_crusher" and not g.sim.finished)
		var restored:Vector3=g.world.fleets[0].global_basis.z.normalized()
		print("REBOARD_RELOAD parked=",after," restored=",restored," diff=",rad_to_deg(after.angle_to(restored)))
		assert(after.angle_to(mounted)<.015 and after.angle_to(restored)<.015)
		var snap:=Save.read_slot()
		assert(snap.state.workers[0].mounted_yaw_deg==90)
		for bad in [-1,360,90.5,"90"]:
			var corrupt:=snap.duplicate(true);corrupt.state.workers[0].mounted_yaw_deg=bad
			assert(Save._prepare(corrupt).is_empty())
		for kind in ["rapid_rider","small_truck","hover_scout",""]:
			var corrupt:=snap.duplicate(true);corrupt.state.workers[0].vehicle=kind
			assert(Save._prepare(corrupt).is_empty())
		# Give the parked vehicle its first ordinary driving order after reload,
		# show that the retained pose is released and the rig responds to tracks.
		select_unit("driver")
		d=screen_cell(side);assert(d.is_finite())
		for down in [true,false]:
			var e:=InputEventMouseButton.new();e.position=d;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
		await watch("reboard first drive",func():return g.sim.workers[0].cell==side and g.sim.workers[0].state=="idle",35.)
		assert(not g.sim.workers[0].has("mounted_yaw_deg"))
		var driven:Vector3=g.world.fleets[0].global_basis.z.normalized()
		assert(driven.angle_to(after)>1.3)
		print("REBOARD_FIRST_MOVE_OK ",driven)
		select_unit("driver");d=screen_cell(at)
		for attempt in 24:
			if d.is_finite() and not g.hud.blocks_crew_pointer(d):break
			key(KEY_Q);await hold(.23);d=screen_cell(at)
		assert(d.is_finite() and not g.hud.blocks_crew_pointer(d))
		for down in [true,false]:
			var e:=InputEventMouseButton.new();e.position=d;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
		await watch("second parking above exit",func():return g.sim.workers[0].cell==at and g.sim.workers[0].state=="idle",35.)
		select_unit("driver");input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		assert(g.sim.workers[0].vehicle=="")
func select_unit(kind:String,c:=Vector2i(-1,-1)):
	key(KEY_1);g.world.render(g.sim,0.)
	var obj:Node3D=g.world.miners[0] if kind=="miner" else g.world.fleets[0] if kind=="driver" else g.world.parked[c]
	for rot in 12:
		var center:Vector2=g.world.cam.unproject_position(obj.global_position+Vector3.UP*.35)
		for y in range(-24,25,2):
			for x in range(-24,25,2):
				var u:=center+Vector2(x,y)
				if not Rect2(175,46,995,495).has_point(u):continue
				var floor=g.world._pick(u)
				var driver=g.world._pick_vehicle(u,g.world._pick_distance_sq,floor)
				var parked=g.world._pick_parked_vehicle(u,g.world._pick_distance_sq,floor)
				var person=g.world._pick_miner(u,g.world._pick_distance_sq)
				if (kind=="driver" and driver==0) or (driver<0 and ((kind=="parked" and parked==c) or (kind=="miner" and not g.world.parked.has(parked) and person==0))):
					input_click(u)
					print("SELECT ",kind," pixel=",u," parking mode=",g.hud._parking_mode)
					return
		key(KEY_Q);g.world.render(g.sim,0.)
	assert(false,"No visible "+kind+" at "+str(c))
