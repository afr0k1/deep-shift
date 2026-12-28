extends "res://tests/t04_standard_camera_lesson.gd"
const HERE:=Vector2i(8,3)
const AWAY:=Vector2i(5,3)
func target(c:Vector2i):
	g.world.focus_cell(c,8.,-.7);g.world.render(g.sim,0.)
	var pt:Vector2=g.world.cam.unproject_position(Vector3(c.x,.02,c.y))
	assert(g.world._pick(pt)==c)
	var hit:Array=[];var callback:=func(v):hit.append(v)
	g.world.truck_target_pressed.connect(callback);input_click(pt);g.world.truck_target_pressed.disconnect(callback)
	assert(hit==[c],str([c,pt,hit]))
func arm(x:String):
	var b:Button=g.hud._truck_load_ore if x=="ore" else g.hud._truck_load_crystal
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(g.world.truck_load_aim and g._truck_load_kind==x)
func select_truck(i:int):
	key(KEY_1);g.world.focus_cell(g.sim.workers[i].cell,8.,-.7);g.world.render(g.sim,0.)
	select_actor("vehicle",i);await process_frame;g._process(0.);assert(g._selected_vehicle==i)
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame
	var old:=Save.read_slot();input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;assert(g.current_id=="t04" and not s.auto_collect)
	var id:int=s.workers.find_custom(func(w):return w.vehicle=="small_truck");var w:Dictionary=s.workers[id]
	var a:=OS.get_cmdline_user_args();var actual:Array=[];var depot:Array=[]
	s.resource_handled.connect(func(c,p):if c.begins_with("truck_load_"):actual.append([c,p]))
	s.truck_unloaded.connect(func(i,units,t):depot.append(units.duplicate()))
	if "cancel_partial" in a:
		assert(w.get("truck_pickup_order",false) and w.cargo_units==["ore"] and w.pile_kind=="crystal")
		await select_truck(id);var pos:Vector2=w.pos;var next:Vector2i=w.path.front()
		input_click(g.hud._truck_load_crystal.get_global_rect().get_center());await process_frame
		assert(w.state=="hauling" and w.pos==pos and w.path.front()==next and w.cargo_units==["ore"] and not w.has("truck_pickup_order") and s._paused_piles.has(HERE))
		key(KEY_F5);assert(Save.read_slot().state.workers[id].state=="hauling")
		clock_until("cancelled second order still delivers first ore",func():return s.truck_delivered==1,30.)
		assert(s.piles[HERE]=={"ore":0,"crystal":1} and s.ore==1 and s.crystals==0 and s.delivered_crystals==0 and actual.is_empty() and depot==[["ore"]])
		print("TRUCK_SPECIFIC_CANCEL_PARTIAL_OK first ore delivered; cancelled second crystal unclaimed, still at original cell.");quit();return
	if "finish" in a:
		assert(w.get("truck_pickup_order",false) and w.pile_kind=="crystal" and w.pos==old.state.workers[id].pos and w.cargo_units==["ore"] and s._paused_piles.has(HERE))
		clock_until("specific second mineral physically taken",func():return w.cargo_units==["ore","crystal"],30.)
		assert(actual==[["truck_load_crystal",HERE]] and not s.piles.has(HERE) and depot.is_empty() and s.truck_delivered==0)
		var contacts:int=s.elapsed_ticks
		clock_until("dedicated truck carries both to the depot",func():return s.truck_delivered==2,40.)
		assert(depot==[["ore","crystal"]] and s.ore==1 and s.crystals==1 and s.delivered_crystals==1)
		print("TRUCK_SPECIFIC_DEPOT_OK two manual minerals, single warehouse credit, elapsed ",s.elapsed_ticks-contacts);await water_and_flight();return
	if "second" in a:
		assert(w.pos==old.state.workers[id].pos and w.get("truck_pickup_order",false) and w.pile_cell==HERE and w.pile_kind=="ore" and w.cargo_units.is_empty() and s._paused_piles.has(HERE))
		clock_until("bring only ordered ore into bed",func():return w.cargo_units==["ore"],30.)
		assert(actual==[["truck_load_ore",HERE]] and s.piles[HERE]=={"ore":0,"crystal":1} and s._paused_piles.has(HERE) and w.state=="hauling" and s.truck_delivered==0)
		await select_truck(id);assert(g.hud._truck_load_ore.disabled and s.truck_loading_remaining(w)>0.)
		clock_until("after physical contact, hauling mid-edge",func():return s.truck_pickup_status(id)=="ready" and w.pos.distance_to(Vector2(w.cell))>.12,8.)
		await arm("ore");target(HERE);assert(not w.has("truck_pickup_order") and g.world.truck_load_aim and w.cargo_units==["ore"])
		await arm("crystal");var edge:Vector2i=w.path.front();var pos:Vector2=w.pos;target(HERE)
		assert(w.get("truck_pickup_order",false) and w.pile_kind=="crystal" and w.pos==pos and w.path.front()==edge and w.cargo_units==["ore"] and not g.world.truck_load_aim)
		key(KEY_F5);assert(Save.read_slot().state.workers[id].get("truck_pickup_order",false))
		print("TRUCK_SPECIFIC_MID_SECOND_OK retained moving ",pos," -> edge ",edge,"; only second mineral reserved, no stock");quit();return
	assert(w.state=="truck_field_tipping" and s._paused_piles.has(HERE) and s.piles[HERE]=={"ore":1,"crystal":1})
	clock_until("previous discharge finishes",func():return w.state=="idle",5.)
	await select_truck(id);g.world.focus_cell(AWAY,8.,-.7);g.world.render(s,0.);right_cell(AWAY)
	clock_until("selected truck stands away from mixed ground pile",func():return w.cell==AWAY and w.state=="idle",20.)
	await select_truck(id);await arm("crystal");key(KEY_ESCAPE);assert(not g.world.truck_load_aim and not g.pause_menu.visible and not w.has("truck_pickup_order"))
	await arm("ore");key(KEY_SPACE);assert(not g.world.truck_load_aim and g.paused);key(KEY_SPACE)
	if "menu" in a:
		await arm("ore");g.hud.menu_requested.emit();assert(g.menu.visible and not g.world.truck_load_aim)
		input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
		assert(not g.world.truck_load_aim and g._truck_load_owner<0 and g._selected_vehicle<0 and not g.sim.workers.any(func(k):return k.has("truck_pickup_order")))
		print("TRUCK_AIM_MENU_CLEAR_OK unconfirmed aim absent after menu and cold Continue");quit();return
	await arm("ore");target(AWAY);assert(g.world.truck_load_aim and w.state=="idle" and s._paused_piles.has(HERE))
	target(HERE);assert(not g.world.truck_load_aim and w.get("truck_pickup_order",false) and w.pile_kind=="ore" and w.pile_cell==HERE and w.cargo_units.is_empty() and s.piles[HERE].ore==1 and s._available_pile(HERE).ore==0 and s._available_pile(HERE).crystal==1 and s._paused_piles.has(HERE))
	input_click(g.hud._truck_load_crystal.get_global_rect().get_center());await process_frame;assert(w.pile_kind=="ore" and not g.world.truck_load_aim)
	clock_until("truck committed, approaching specified ore",func():return w.pos.distance_to(Vector2(w.cell))>.15,5.)
	key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers[id].get("truck_pickup_order",false) and slot.state._paused_piles.has(HERE))
	for issue in ["foot","wrong_kind","wrong_cell","full","path","false","mismatch"]:
		var x:=slot.duplicate(true);var q:Dictionary=x.state.workers[id]
		match issue:
			"foot":q.vehicle=""
			"wrong_kind":q.pile_kind="stud"
			"wrong_cell":q.pile_cell=AWAY
			"full":q.cargo="ore";q.cargo_units=["ore","ore","ore"]
			"path":q.path.append(Vector2i(-8,-8))
			"false":q.truck_pickup_order=false
			"mismatch":q.cargo="crystal";q.cargo_units=["ore"]
		assert(Save._prepare(x).is_empty())
	print("TRUCK_SPECIFIC_MID_FIRST_OK mixed field pile left paused; only ore reserved; cold ",w.pos);quit()
