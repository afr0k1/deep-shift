extends "res://tests/crane_course_and_truck_frontend_test.gd"
const MINE:=Vector2i(15,2)
func choose(i:int):
	key(KEY_1);g.world.focus_cell(g.sim.workers[i].cell,8.,-.7);g.world.render(g.sim,0.);assert(pick_rig(g.world.fleets[i],i));await process_frame;g._process(0.);assert(g._selected_vehicle==i)
func hud_button(kind:String):
	var b:Button=g.hud._truck_load_crystal if kind=="crystal" else g.hud._truck_load_ore;assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
func target(q:Vector2i):
	g.world.focus_cell(q,8.,-.7);g.world.render(g.sim,0.)
	var pt:=Vector2.INF
	for view in 24:
		pt=screen_cell(q)
		if pt.is_finite():break
		key(KEY_Q);g.world.render(g.sim,0.)
	assert(pt.is_finite(),str(q))
	var hits:Array=[];var handle:=func(p):hits.append(p)
	g.world.truck_target_pressed.connect(handle);input_click(pt);g.world.truck_target_pressed.disconnect(handle);assert(hits==[q])
func panel_geometry():
	var s=g.sim;var snapshot:=[s.elapsed_ticks,s.ore,s.crystals,s.workers.duplicate(true),s.revealed.duplicate()]
	for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
		root.size=size
		for option in ["compact","auto","large"]:
			g.hud.set_ui_scale(option);await process_frame;g._process(0.)
			var occupied:Array=[];var pane:Rect2=g.hud._inspection.get_global_rect()
			for child:Control in g.hud._inspection.get_children():
				if not child is Button or not child.is_visible_in_tree():continue
				var bounds:=child.get_global_rect()
				assert(root.get_visible_rect().grow(.7).encloses(bounds) and pane.grow(.7).encloses(bounds),str([size,option,child.text,bounds,pane]))
				assert(occupied.all(func(other):return not bounds.intersects(other)),str([size,option,child.text,bounds]));occupied.append(bounds)
			assert(g.hud._truck_load_ore.get_global_rect().size.x>30 and g.hud._truck_load_crystal.is_visible_in_tree() and g.hud._vehicle_action.is_visible_in_tree())
	assert(snapshot==[s.elapsed_ticks,s.ore,s.crystals,s.workers,s.revealed]);root.size=Vector2i(1280,720);g.hud.set_ui_scale("auto");await process_frame;g._process(0.)
	print("SELECTED_TRUCK_LAYOUTS_OK 18 real configurations considering other visible Truck actions")
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame
	var old:=Save.read_slot();input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;assert(g.current_id=="m24" and not s.auto_collect)
	var args:=OS.get_cmdline_user_args()
	var a:int=s.workers.find_custom(func(w):return w.vehicle=="small_truck" and (w.state=="upgrading_vehicle" or w.get("vehicle_upgraded",false)))
	var b:int=s.workers.find_custom(func(w):return w.vehicle=="small_truck" and w.state=="idle" and not w.get("vehicle_upgraded",false))
	assert(a>=0 and b>=0 and a!=b)
	var w:Dictionary=s.workers[a]
	if "read" in args or "cancel" in args:
		assert(w.get("truck_pickup_order",false) and w.pos==old.state.workers[a].pos and s.workers[b].state=="idle" and s.piles[MINE].crystal==1)
		var pos:Vector2=w.pos;var next:Vector2i=w.path.front();var stock:=[s.crystals,s.delivered_crystals,s.truck_delivered]
		await choose(a)
		if "cancel" in args:
			var button:Button=g.hud._truck_load_crystal;assert(button.text=="Отмена");await hud_button("crystal")
			assert(not w.has("truck_pickup_order") and w.state=="direct_move" and w.pos==pos and w.path==[next] and s._available_pile(MINE).crystal==1)
			key(KEY_F5);assert(Save.read_slot().state.workers[a].state=="direct_move")
			clock_until("cancelled truck parks at end of current edge",func():return w.state=="idle",8.)
			assert(w.cell==next and w.cargo_units.is_empty() and not s.workers.any(func(k):return k.has("truck_pickup_order")) and stock==[s.crystals,s.delivered_crystals,s.truck_delivered])
			await choose(b);await hud_button("crystal");target(MINE);assert(s.workers[b].get("truck_pickup_order",false))
		var owner:int=b if "cancel" in args else a;var receipts:Array=[]
		s.truck_unloaded.connect(func(i,units,t):receipts.append([i,units.duplicate()]))
		clock_until("chosen paid unit physically collects reserved crystal",func():return s.workers[owner].cargo_units==["crystal"],60.)
		assert(not s.piles.has(MINE) and receipts.is_empty() and stock==[s.crystals,s.delivered_crystals,s.truck_delivered])
		clock_until("chosen paid unit deposits distinct crystal",func():return not receipts.is_empty(),60.)
		assert(receipts==[[owner,["crystal"]]] and [s.crystals,s.delivered_crystals,s.truck_delivered]==[stock[0]+1,stock[1]+1,stock[2]+1])
		print("SELECTED_TRUCK_PHYSICAL_OK ",owner," was farther truck=",owner==a," no substitution; cancel=",("cancel" in args));quit();return
	clock_until("paid crane upgrade and pedestrian complete",func():return w.get("vehicle_upgraded",false) and not s.workers.any(func(k):return k.state=="training_engineer"),45.)
	assert(s.cells[MINE]=="crystal" and s.revealed.has(MINE))
	var staging:=Vector2i(-1,-1)
	for dir:Vector2i in Sim.DIRECTIONS:
		var p:Vector2i=MINE+dir
		if s.cells.get(p)=="floor" and s.revealed.has(p) and s._route(s.workers[b].cell,p,false,false,false,true)!=null:
			staging=p;break
	assert(staging.x>=0);move_to(b,staging);act("dig",MINE)
	clock_until("freshly mined single crystal",func():return s.piles.get(MINE,{}).get("crystal",0)==1,140.)
	assert(s.workers[b].cell==staging and s.workers[b].state=="idle" and w.cell.distance_to(MINE)>s.workers[b].cell.distance_to(MINE))
	await choose(a);await panel_geometry()
	await hud_button("crystal");target(MINE);assert(w.get("truck_pickup_order",false) and s._available_pile(MINE).crystal==0)
	await choose(b);await hud_button("crystal");target(MINE);assert(s.workers[b].state=="idle" and not s.workers[b].has("truck_pickup_order") and g.world.truck_load_aim)
	key(KEY_ESCAPE);g.hud.priority_requested.emit("toggle_auto_collect");g.hud.priority_requested.emit("toggle_auto_collect");assert(not s.auto_collect and w.has("truck_pickup_order") and s.workers[b].state=="idle")
	clock_until("only farther truck moves",func():return w.cell.distance_to(BAY_A)>=1. and w.pos.distance_to(Vector2(w.cell))>.12,10.)
	key(KEY_F5);assert(Save.read_slot().state.workers[a].truck_pickup_order and s.piles[MINE].crystal==1)
	print("SELECTED_TRUCK_WON_RESERVATION_OK chosen=",a," pos=",w.pos," nearer idle=",b," ",staging);quit()
