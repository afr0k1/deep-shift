extends "res://tests/m10_depot_screen_playthrough.gd"
const Save=preload("res://game/mission_save.gd")
const Sim=preload("res://game/mine_sim.gd")
const FIELD:=Vector2i(19,7)
const STOCK:=Vector2i(19,6)
func press_store():
	if g.hud._tool_page!="build":
		if g.hud._tool_page!="mine":input_click(g.hud._page_buttons["mine"].get_global_rect().get_center());await process_frame
		input_click(g.hud._page_buttons["build"].get_global_rect().get_center());await process_frame
	var b:Button=g.hud._tools["tool_store"][0];assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;assert(g.mode=="tool_store")
func view_tile(p:Vector2i):
	g.world.focus_cell(p,8.,-.7);g.world.render(g.sim,0.);click_tile(p,KEY_NONE)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var args:=OS.get_cmdline_user_args()
	if "fresh" in args:await launch_row(9,true);g.set_process(false);g._process(0.)
	else:
		input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;assert(g.current_id=="m10" and s.field_stores_enabled())
	if "fresh" in args:
		assert(not s.revealed.has(s.hq_cell) and not s.recovered_hq and not g.sim.structures.has(FIELD));click_tile(Vector2i(4,9),KEY_2);assert(s.ore==0)
		assert(s.single_cell_placement_preview(s.hq_cell,"tool_store").is_empty())
		for c in [Vector2i(8,7),Vector2i(13,8),Vector2i(17,5)]:
			click_tile(c,KEY_1);ready("real northern passage "+str(c),func():return s.cells[c] in ["floor","rubble"])
		ready("crew free",func():return s.workers.all(func(w):return w.state=="idle"))
		assert(not s.recovered_hq and not s.revealed.has(s.hq_cell) and s.revealed.has(FIELD) and s.single_cell_placement_preview(FIELD,"tool_store").role=="valid")
		var oldfog:Dictionary=s.revealed.duplicate();await press_store();view_tile(FIELD)
		assert(s.construction_sites.has(FIELD) and not s.structures.has(FIELD) and not s.recovered_hq and s.ore==0 and s.crystals==0 and s.revealed==oldfog)
		view_tile(FIELD);assert(not s.construction_sites.has(FIELD) and s.ore==0 and s.crystals==0)
		view_tile(FIELD);clock_until("one actual worker on the way",func():return s.workers.any(func(k):return k.state=="building_field_store" and not k.path.is_empty() and k.pos.distance_to(Vector2(k.cell))>.12),20.)
		var id:int=s.workers.find_custom(func(k):return k.state=="building_field_store");var door:Vector2i=FIELD+s.construction_sites[FIELD].field_store_front
		assert(s.workers[id].path.back()==door and s.workers.filter(func(k):return k.state=="building_field_store").size()==1)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="m10" and slot.state.workers[id].state=="building_field_store" and not slot.state.recovered_hq)
		for issue in ["cost","receipt","target","facing","extra"]:
			var x:=slot.duplicate(true);var q:Dictionary=x.state.construction_sites[FIELD]
			match issue:
				"cost":q.ore=1
				"receipt":q.delivered=1
				"target":x.state.workers[id].target=s.base
				"facing":q.field_store_front=Vector2i(8,8)
				"extra":x.state.workers[(id+1)%s.workers.size()]=x.state.workers[id].duplicate(true)
			assert(Save._prepare(x).is_empty())
		print("M10_FIELD_STORE_REAL_BUILDER_OK new site ",FIELD," front=",door," builder=",id," ore=0 scope independent from HQ");quit();return
	if "build" in args:
		assert(s.construction_sites[FIELD].ore==0 and not s.structures.has(FIELD))
		var id:int=s.workers.find_custom(func(k):return k.state=="building_field_store");assert(id>=0)
		var w:Dictionary=s.workers[id];var door:Vector2i=FIELD+s.construction_sites[FIELD].field_store_front
		clock_until("builder physically assembling at field door",func():return w.progress>.25 and w.state=="building_field_store",90.)
		assert(w.cell==door and w.pos==Vector2(door) and not s.recovered_hq and s.crystals==0 and s.ore==0)
		key(KEY_F5);assert(Save.read_slot().state.workers[id].progress==w.progress);print("M10_FIELD_STORE_ASSEMBLY_MID_OK door=",door," fraction=",w.progress);quit();return
	if "service" in args:
		var id:int=s.workers.find_custom(func(k):return k.state=="building_field_store");assert(id>=0)
		var w:Dictionary=s.workers[id];var face:Vector2i=s.construction_sites[FIELD].field_store_front;var door:=FIELD+face
		clock_until("builder completes free field store",func():return s.structures.has(FIELD),10.)
		assert(w.cell==door and not s.construction_sites.has(FIELD) and s.structures[FIELD].kind=="tool_store" and s.structures[FIELD].powered and s.structures[FIELD].field_store_front==face and not s.recovered_hq and not s.revealed.has(s.hq_cell) and s.ore==0 and s.crystals==0)
		g.world.render(s,0.);assert(g.world.buildings[FIELD].facing==face and g.world.buildings[FIELD].node.is_visible_in_tree())
		var away:=Vector2i(21,8);key(KEY_1);g.world.focus_cell(w.cell,8.,-.7);g.world.render(s,0.);assert(click_worker_pixel(id));g.world.ground_command.emit(away)
		clock_until("selected builder moves away",func():return w.state=="idle" and w.cell==away,35.)
		g.world.focus_cell(away,8.,-.7);g.world.render(s,0.);assert(click_worker_pixel(id));g._process(0.);await process_frame
		var b:Button=g.hud._miner_buttons["hammer"][0];assert(b.is_visible_in_tree() and not b.disabled);input_click(b.get_global_rect().get_center());await process_frame
		assert(w.state=="fetching_tool" and w.target==FIELD and w.path.back()==door and not w.tools.has("hammer"))
		clock_until("field tool order physically in flight",func():return w.pos.distance_to(Vector2(w.cell))>.12,10.)
		key(KEY_F5);assert(Save.read_slot().state.workers[id].target==FIELD);print("M10_FIELD_STORE_SERVICE_ROUTE_OK tool ordered at field store, physical approach ",w.pos);quit();return
	if "haul" in args:
		var id:int=s.workers.find_custom(func(k):return k.state=="fetching_tool" and k.target==FIELD);assert(id>=0);var w:Dictionary=s.workers[id]
		var door:Vector2i=FIELD+s.structures[FIELD].field_store_front
		clock_until("actual hammer issued at field entrance",func():return w.tools.has("hammer"),70.);assert(w.cell==door and not s.recovered_hq)
		click_tile(STOCK,KEY_1)
		clock_until("real ore picked up for forward store",func():return s.workers.any(func(k):return k.get("field_store_receipt",Sim.NONE)==FIELD and k.cargo=="ore"),70.)
		var carrier:int=s.workers.find_custom(func(k):return k.get("field_store_receipt",Sim.NONE)==FIELD);assert(s.ore==0 and (s.workers[carrier].path.back() if not s.workers[carrier].path.is_empty() else s.workers[carrier].cell)==door)
		key(KEY_F5);assert(Save.read_slot().state.workers[carrier].field_store_receipt==FIELD)
		print("M10_FIELD_STORE_HAUL_IN_FLIGHT_OK genuine ore directed to ",door,"; stock still zero");quit();return
	if "qualified_cold" in args:
		var j:int=s.workers.find_custom(func(k):return k.state=="training_explosives" and k.target==FIELD)
		assert(j>=0 and s.workers[j].cell==FIELD+s.structures[FIELD].field_store_front and s.workers[j].progress>0. and s.structures[FIELD].level==2 and s.structures[s.base].level==1)
		ready("cold qualification at forward Tool Store",func():return s.workers[j].get("explosives_expert",false))
		await actual_hq_win();return
	assert("win" in args and s.ore==0 and not s.recovered_hq)
	var sounds:Array=[];s.resource_handled.connect(func(c,p):if c=="deposit_ore":sounds.append(p))
	clock_until("one ore accepted at field warehouse",func():return s.ore==1,35.);assert(sounds==[FIELD] and not s.recovered_hq and not s.revealed.has(s.hq_cell))
	for c in [Vector2i(2,4),Vector2i(4,4),Vector2i(11,6),Vector2i(20,6)]:click_tile(c,KEY_1)
	ready("5 physically shared ore",func():return s.ore==5)
	var school:Vector2i=FIELD if "forward_school" in args else s.base
	click_tile(school,KEY_7);assert(s.structures[school].level==2 and s.ore==0)
	click_tile(school,KEY_1);assert(not g.hud._explosives_action.disabled);input_click(g.hud._explosives_action.get_global_rect().get_center())
	if school==FIELD:
		clock_until("specialist course at real front of remote store",func():return s.workers.any(func(k):return k.state=="training_explosives" and k.target==FIELD and k.progress>.15),80.)
		var j:int=s.workers.find_custom(func(k):return k.state=="training_explosives");assert(s.workers[j].cell==FIELD+s.structures[FIELD].field_store_front and s.structures[s.base].level==1)
		key(KEY_F5);assert(Save.read_slot().state.workers[j].target==FIELD);print("M10_FORWARD_STORE_SCHOOL_OK real shared 5 ore paid at new store, field builder trains at its door, original stays level I");quit();return
	ready("qualified specialist",func():return s.workers.any(func(k):return k.get("explosives_expert",false)))
	await actual_hq_win()
func actual_hq_win():
	var s=g.sim
	click_tile(HARD,KEY_9);ready("genuine abandoned headquarters sighted",func():return s.revealed.has(s.hq_cell))
	assert(not s.recovered_hq);ready("physical recovery",func():return s.recovered_hq)
	var crystals:Array=s.revealed.keys().filter(func(c):return s.cells[c]=="crystal")
	for c:Vector2i in crystals:click_tile(c,KEY_1)
	ready("recovered mission HQ and 15 actually stored",func():return s.finished,900.)
	assert(not s.failed and s.crystals==15 and s.blast_count==1 and s.structures.has(FIELD))
	print("M10_FIELD_STORE_AUTHENTIC_WIN_OK new shared intake, 5 ore paid once, actual specialist and hard shortcut, original HQ and 15 EC");quit()
