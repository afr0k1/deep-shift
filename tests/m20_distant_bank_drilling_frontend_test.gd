extends "res://tests/m22_light_freight_frontend_test.gd"

const BEACH:=Vector2i(25,14)
const SOUTH_FACE:=Vector2i(25,15)
const EAST_FACE:=Vector2i(26,15)
const NEW_HQ:=Vector2i(27,15)
func driver_face(dir:Vector2i):
	key(KEY_F1);key(KEY_1)
	var selected:=false;var ix:=0
	var tile:Vector2i=g.sim.workers[ix].cell
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(tile,8.,yaw);g.world.render(g.sim,0.)
		var rig:Node3D=g.world.fleets.get(ix)
		if rig==null:continue
		var cen:Vector2=g.world.cam.unproject_position(rig.global_position+Vector3.UP*.38)
		for y in range(-30,31,2):
			for x in range(-36,37,2):
				var at:=cen+Vector2(x,y)
				if g.world._is_crew_pointer_blocked(at):continue
				var picked:Vector2i=g.world._pick(at)
				if g.world._pick_vehicle(at,g.world._pick_distance_sq,picked)!=ix:continue
				input_click(at)
				if g._selected_vehicle==ix:selected=true;break
			if selected:break
		if selected:break
	assert(selected,str([tile,g.world.fleets.keys(),g._selected_vehicle,g.world.miners[0].visible,g.world.fleets.get(0)]))
	key(KEY_F3);assert(g.world.view_mode=="eye" and g.world.camera_worker==ix)
	for n in 4:
		if g.world.follow_cursor_direction(ix)==dir:break
		key(KEY_LEFT)
	assert(g.world.follow_cursor_direction(ix)==dir)

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;var w:Dictionary=s.workers[0];var boat:Dictionary=s.workers[1]
	assert(g.current_id=="m20" and s.active_worker_count()==2 and not s.finished and not s.recovered_hq and w.vehicle=="small_digger" and boat.vehicle=="cargo_carrier" and boat.get("carrier_passenger",-1)<0)
	if "wounded" in a:assert(s.resource_priority.get("gauntlet_rock_chassis",false) and w.get("gauntlet_hull_integrity",100)==90 and not w.has("gauntlet_strike_ticks"))
	key(KEY_F4);var note:String=g.pause_menu._brief_text.text;assert(note.contains("обойдите его стороной") and note.contains("пробурите южную стену")==("old" not in a));key(KEY_F4)
	if "old" in a:
		assert(w.cell==BEACH and s.hq_cell==Vector2i(26,14) and s.revealed.has(s.hq_cell))
		clock_until("old unloaded Digger can still coast straight to HQ",func():return s.finished and s.recovered_hq,8.)
		assert(w.cell==Vector2i(26,14) and s.crystals==0 and s.active_worker_count()==2);print("M20_OLD_SHORE_UNCHANGED air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit();return
	assert(s.hq_cell==NEW_HQ and s.base==NEW_HQ and s.cells[Vector2i(23,17)]=="wall" and s.crystals==0 and s.delivered_crystals==0)
	if "south" in a:
		assert(w.cell==BEACH and s.cells[SOUTH_FACE]=="wall" and s.cells[EAST_FACE]=="wall" and not s.recovered_hq)
		var tick:int=s.elapsed_ticks;clock_until("landing by itself does not reach HQ",func():return s.elapsed_ticks>=tick+120,9.)
		assert(w.cell==BEACH and not s.finished and not s.recovered_hq and not s.revealed.has(NEW_HQ) and not s.revealed.has(EAST_FACE));print("M20_BEACH_WAIT_OK visible_hq=",s.revealed.has(NEW_HQ)," east_face=",s.revealed.has(EAST_FACE))
		driver_face(Vector2i.DOWN);key(KEY_UP);clock_until("onboard drill works south",func():return w.state=="digging" and w.target==SOUTH_FACE and w.progress>.2,10.)
		assert(w.progress>.2 and w.target==SOUTH_FACE and w.state=="digging");key(KEY_F5);assert(Save.read_slot().state.workers[0]==w);print("M20_SHORE_SOUTH_F5 ",w.progress," t=",s.elapsed_ticks);quit();return
	if "east" in a:
		assert(w.state=="digging" and w.target==SOUTH_FACE and w.progress>.2 and s.cells[EAST_FACE]=="wall")
		clock_until("southern face clears, eastern rock still blocks the actual headquarters",func():return s.cells[SOUTH_FACE] in ["rubble","floor"],20.)
		assert(not s.finished and not s.recovered_hq);driver_face(Vector2i.DOWN);key(KEY_UP);clock_until("drive through the first physical breach",func():return w.cell==SOUTH_FACE and w.state=="idle",12.);driver_face(Vector2i.RIGHT);key(KEY_UP)
		clock_until("same Digger works the lateral face",func():return w.state=="digging" and w.target==EAST_FACE and w.progress>.2,10.)
		assert(s.cells[EAST_FACE]=="wall" and w.cell==SOUTH_FACE);key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers[0]==w)
		for issue in ["base","solid","floor"]:
			var edit:=slot.duplicate(true)
			match issue:
				"base":edit.state.hq_cell=Vector2i(26,14)
				"solid":edit.state.cells[Vector2i(26,14)]="floor"
				"floor":edit.state.cells[EAST_FACE]="ore"
			assert(Save._prepare(edit).is_empty(),issue)
		print("M20_SHORE_EAST_F5 ",w.progress," t=",s.elapsed_ticks);quit();return
	assert("win" in a and w.target==EAST_FACE and w.state=="digging" and w.progress>.2)
	clock_until("second drilling completes; scout has not yet reached HQ",func():return s.cells[EAST_FACE] in ["floor","rubble"],15.)
	assert(w.cell!=s.hq_cell and not s.recovered_hq and not g.hud._victory.visible)
	clock_until("the ferried driver physically reaches the Tool Store",func():return s.finished and s.recovered_hq,15.)
	assert(w.vehicle=="small_digger" and w.cell==NEW_HQ and s.workers.size()==2 and boat.cell==Vector2i(24,14) and s.oxygen_remaining>0. and s.crystals==0 and s.delivered_crystals==0 and s.cells[Vector2i(23,17)]=="wall")
	if "wounded" in a:
		assert(w.gauntlet_hull_integrity==90 and not w.has("vehicle_paid_crystals"));print("M20_WOUNDED_FERRIED_DIGGER_SAME_HULL_AT_HQ ",[s.elapsed_ticks,w.gauntlet_hull_integrity,s.oxygen_remaining])
	await preload("res://tests/support/expedition_story_checks.gd").show(self,g,"digger")
	print("M20_SHORE_TWO_DRILLS_AND_ARRIVAL_OK air=",s.oxygen_remaining," t=",s.elapsed_ticks," boat=",boat.cell);quit()
