extends "res://tests/t01_t03_first_shift_screen.gd"
const ENTRY:=Vector2i(2,5)
const EDGE:=Vector2i(4,7)
const MID:=Vector2i(5,7)
const FAR:=Vector2i(6,7)
const GOAL_WALL:=Vector2i(4,2)
const CRYSTAL:=Vector2i(5,2)
const Save:=preload("res://game/mission_save.gd")
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await open_training(1)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="t02" and s.strict_tools and s.required_tools==["drill","shovel","hammer"] and s.goal==1)
	if "old" in a:
		assert(s.width==11 and s.height==6 and s.cells[ENTRY]=="solid_rock" and not s.cells.has(EDGE))
		if "fresh" in a:
			await take_tool("drill");key(KEY_F5);assert(Save.read_slot().state.workers[0].tools==["drill"])
			print("PRE_WALL_SUPPORT_T02_F5 original shaft and actual drill");quit();return
		assert(s.workers[0].tools==["drill"])
		key(KEY_F4);assert(g.pause_menu.reading_brief and not g.pause_menu._brief_text.text.contains("2×2"));key(KEY_F4)
		cell(GOAL_WALL,KEY_1);clock_until("historical gate opens",func():return s.cells[GOAL_WALL]=="rubble",40.)
		await take_tool("shovel");await take_tool("hammer");cell(CRYSTAL,KEY_1)
		clock_until("original lesson wins without a second room",func():return s.finished and s.delivered_crystals==1,70.)
		print("HISTORICAL_T02_NO_NEW_OUTCROP_OK");quit();return
	assert(s.resource_priority.get("support_outcrop")==true and s.width==11 and s.height==11)
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("2×2"));key(KEY_F4)
	var hits:Array=[];s.excavation_sound.connect(func(cue,p):if cue=="cave_in":hits.append(p))
	var slides:Array=[];s.visible_landslide_impact.connect(func(p):slides.append(p))
	if "fresh" in a:
		assert(not s.revealed.has(MID) and s.cells[ENTRY]=="dirt" and s.cells[GOAL_WALL]=="wall" and not s.revealed.has(CRYSTAL))
		await take_tool("drill");await take_tool("shovel");await take_tool("hammer")
		cell(ENTRY,KEY_1);clock_until("worker opens the optional southern exhibition chamber",func():return s.revealed.has(MID),35.)
		assert(hits.is_empty() and slides.is_empty() and s.cells[ENTRY]=="rubble" and s.cells[GOAL_WALL]=="wall" and not s.revealed.has(CRYSTAL))
		frame_at(FAR);cell(FAR,KEY_1);steps_for_test(360);assert(s.queued.has(FAR) and s.workers[0].state=="idle" and s.cells[FAR]=="hard_rock" and s.cells[Vector2i(6,8)]=="hard_rock" and hits.is_empty())
		cell(FAR,KEY_1);assert(not s.queued.has(FAR))
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers[0].tools==["drill","shovel","hammer"] and slot.state.resource_priority.support_outcrop)
		var bad:=slot.duplicate(true);bad.state.resource_priority.erase("support_outcrop");assert(Save._prepare(bad).is_empty())
		bad=slot.duplicate(true);bad.state.cells[FAR]="crystal";assert(Save._prepare(bad).is_empty())
		bad=slot.duplicate(true);bad.state.cells[EDGE]="rubble";bad.state.rubble_depth[EDGE]=1;assert(Save._prepare(bad).is_empty())
		print("T02_OUTCROP_DISCOVERED_BUT_HARD_NOT_DRILLABLE first chamber undisturbed t=",s.elapsed_ticks);quit();return
	var edge:bool="edge" in a;var cut:=EDGE if edge else MID
	if "begin" in a:
		frame_at(cut);cell(cut,KEY_1)
		clock_until("actual partial drill into chosen supporting face",func():return s.workers[0].target==cut and s.workers[0].state=="digging" and s.workers[0].progress>.36,30.)
		assert(hits.is_empty() and s.cells[FAR]=="hard_rock")
		# A second physical wall may already be queued; the collapse must
		# cancel only orders for faces that in fact cease to exist.
		var queued:=Vector2i(4,8)
		frame_at(queued);cell(queued,KEY_1);assert(s.queued.has(queued))
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers[0]==s.workers[0] and slot.state.queued.has(queued))
		print("T02_PARTIAL_CUT_F5 ",a," ",cut," progress=",s.workers[0].progress);quit();return
	if "collapse" in a:
		var old:=Save.read_slot();assert(s.workers[0]==old.state.workers[0] and s.queued.has(Vector2i(4,8)))
		var t:int=s.elapsed_ticks;key(KEY_SPACE);steps_for_test(90);assert(s.elapsed_ticks==t and hits.is_empty());key(KEY_SPACE)
		var money:=[s.ore,s.crystals,s.delivered_crystals];var unchanged:Dictionary=s.cells.duplicate();var fog:Dictionary=s.revealed.duplicate()
		clock_until("actual mined face breaks",func():return s.cells[cut]=="rubble",15.)
		var rubble:Array=[];var standing:Array=[]
		for y in range(7,9):
			for x in range(4,7):
				var c:=Vector2i(x,y);unchanged.erase(c)
				if s.cells[c]=="rubble":rubble.append(c);assert(s.rubble_depth[c]==1)
				else:standing.append(c)
		assert(rubble.size()==(2 if edge else 6) and standing.size()==(4 if edge else 0))
		if edge:assert(standing==[Vector2i(5,7),FAR,Vector2i(5,8),Vector2i(6,8)])
		assert(hits==[cut] and slides.is_empty() and not g._threat_notices.has("landslide") and s.queued.is_empty() and s.piles.is_empty())
		assert(s.revealed==fog and unchanged.keys().all(func(p):return s.cells[p]==unchanged[p]) and money==[s.ore,s.crystals,s.delivered_crystals] and s.delivered_crystals==0 and not s.finished)
		key(KEY_F5);assert(Save.read_slot().state.cells==s.cells and Save.read_slot().state.rubble_depth==s.rubble_depth)
		print("T02_CUT_AND_REAL_FALL ",a," rubble=",rubble," standing=",standing," sounds=",hits," no extra ore/goal/fog");quit();return
	assert("finish" in a and s.cells[cut]=="rubble" and s.queued.is_empty())
	steps_for_test(45);assert(hits.is_empty())
	# These two cells were previously hard rock and could not be drilled
	# directly. A real ground order can cross only the fallen pair.
	frame_at(s.workers[0].cell);select_worker();frame_at(FAR)
	var pt:=screen_cell(FAR);assert(pt.is_finite() and g._selected_miner==0)
	btn(MOUSE_BUTTON_RIGHT,pt,true);btn(MOUSE_BUTTON_RIGHT,pt,false)
	if edge:
		assert(s.workers[0].state=="idle" and s.cells[FAR]=="hard_rock")
	else:
		assert(s.workers[0].state=="direct_move" and s.workers[0].target==FAR)
		clock_until("worker physically steps on former hard rock",func():return s.workers[0].cell==FAR and s.workers[0].state=="idle",25.)
		assert(s.cells[FAR]=="rubble");print("FORMER_HARD_ROCK_WALKABLE ",FAR)
	var tile:=Vector2i(4,8);frame_at(tile);cell(tile,KEY_1)
	clock_until("physically shovel a fallen wall section",func():return s.cells[tile]=="floor",25.)
	assert(hits.is_empty() and not s.rubble_depth.has(tile) and s.delivered_crystals==0 and not s.revealed.has(CRYSTAL))
	frame_at(GOAL_WALL);cell(GOAL_WALL,KEY_1)
	clock_until("ordinary goal gate still needs a distinct drill action",func():return s.revealed.has(CRYSTAL),35.)
	frame_at(CRYSTAL);cell(CRYSTAL,KEY_1)
	clock_until("the one original crystal actually reaches the depot",func():return s.finished and s.delivered_crystals==1,65.)
	assert(hits.is_empty() and slides.is_empty())
	print("T02_OUTCROP_COLD_SHOVEL_NORMAL_VICTORY ",a," 1/1 no repeated fall");quit()
func steps_for_test(n:int):
	for i in n:g._process(1./30.)
func frame_at(c:Vector2i):
	assert(g.sim.revealed.has(c))
	if not g.radar.visible:key(KEY_M)
	g._process(0.)
	var pt:Vector2=g.radar.panel.get_global_rect().position+g.radar._map_point(Vector2(c))*g.radar.panel.scale
	assert(g.radar.panel.get_global_rect().has_point(pt));input_click(pt);key(KEY_M);g.world.render(g.sim,0.)
