extends "res://tests/m24_truck_terrain_freight_frontend_test.gd"
# Bootstrap: the genuine post-collapse F5 from m24_truck_terrain_freight_frontend_test fresh.
const WEST_ORE:=Vector2i(1,9)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var old:=Save.read_slot();input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;var w:Dictionary=s.workers[5];var a:=OS.get_cmdline_user_args()
	assert(g.current_id=="m24" and s.rubble_depth[FALL]==1 and w==old.state.workers[5] and s._paid_truck_routes(w))
	var events:Array=[]
	var on_load:=func(c,p):if c.begins_with("truck_load_"):events.append([c,p,g.sim.elapsed_ticks])
	s.resource_handled.connect(on_load)
	if "finish" in a:
		assert(w.state=="collecting" and w.cargo_units==["crystal"] and w.pile_kind=="ore" and w.path.size()>0)
		var visited:Array=[];var prev:Vector2i=w.cell
		var goal:Vector2i=w.pile_cell;var start:int=s.elapsed_ticks
		for k in 1400:
			if events.size()>0:break
			g._process(1./30.)
			if w.cell!=prev:visited.append(w.cell);prev=w.cell
		s.resource_handled.disconnect(on_load)
		assert(events.size()==1 and events[0][0]=="truck_load_ore" and events[0][1]==goal and w.cargo_units==["crystal","ore"] and s.delivered_crystals==0)
		assert(visited.has(FALL)==("baseline" in a) and events[0][2]-start==(216 if "baseline" in a else 193))
		var receipts:Array=[];var carry0:int=s.truck_delivered
		var delivered:=func(i,units,t):if i==5:receipts.append(units.duplicate())
		s.truck_unloaded.connect(delivered)
		clock_until("ordinary multi-stop cargo physically unloaded at store",func():return receipts.size()>0,60.)
		s.truck_unloaded.disconnect(delivered)
		assert(receipts.size()==1 and receipts[0][0]=="crystal" and receipts[0][1]=="ore" and receipts[0].size()<=s.TRUCK_CAPACITY and s.delivered_crystals==1 and s.truck_delivered==carry0+receipts[0].size(),str([receipts,s.truck_delivered,s.delivered_crystals]))
		print("M24_FREIGHT_DEPOT_RECEIPT ",receipts," mining credit=",s.delivered_crystals)
		print("M24_FREIGHT_SECOND_COLD_LOAD_OK ",a," goal=",goal," route=",visited," ticks=",events[0][2]-start," event=",events);quit();return
	assert(w.cell==Vector2i(5,5) and w.state=="idle" and s.piles[MINE].crystal==1 and not s.auto_collect)
	await choose_truck(5)
	g.world.focus_cell(MINE,8.,-.7);g.world.render(s,0.)
	var pt:=screen_cell(MINE);assert(pt.is_finite() and not g.world._is_crew_pointer_blocked(pt))
	right_click(pt);assert(w.state=="direct_move" and w.target==MINE)
	clock_until("actual empty Truck at northern crystal",func():return w.state=="idle" and w.cell==MINE,7.)
	assert(w.cargo_units.is_empty() and not s.priority_order.has(MINE))
	if "auto" in a:
		if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
		input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame
		assert(s.auto_collect)
	else:tile(WEST_ORE,KEY_G)
	tile(MINE,KEY_G)
	clock_until("first load followed by unscripted next assignment",func():return not events.is_empty(),8.)
	print("M24_SECOND_ROUTE ",a," tick=",s.elapsed_ticks," goal=",w.pile_cell," path=",w.path," marked=",s.priority_order)
	assert(w.cargo_units==["crystal"] and events[0][0]=="truck_load_crystal" and events[0][1]==MINE and w.state=="collecting" and w.pile_kind=="ore" and s.delivered_crystals==0)
	assert(not w.has("truck_pickup_order") and w.path.has(FALL)==("baseline" in a))
	s.resource_handled.disconnect(on_load)
	key(KEY_F5);assert(w==Save.read_slot().state.workers[5])
	print("M24_FREIGHT_SECOND_F5_OK ",a," goal=",w.pile_cell," path=",w.path);quit()
