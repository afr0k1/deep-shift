extends "res://tests/m17_m19_standard_camera_routes.gd"
const BANK_FACE:=Vector2i(4,9)
const EDGE:=Vector2i(5,9)
func inspect(p:Vector2i):
	g.hud.select_mode("dig");g.world.tile_pressed.emit(p);g._process(0.)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(9,true)
	else:g.set_process(false);input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;assert(g.current_id=="m10")
	assert(g._continued_briefing(Campaign.mission("m10").briefing).ends_with(Campaign.M10_EROSION_PATCH)==s.resource_priority.has("erosion_patch_locks"))
	if "historic" in a:
		assert(not s.resource_priority.has("erosion_patch_locks"));s.request_erosion_patch(BANK_FACE);key(KEY_F5);assert(not Save.read_slot().state.resource_priority.has("erosion_patch_locks"));print("M10_EROSION_HISTORIC_OK no pre-existing run acquires a repair desk");quit();return
	assert(s.resource_priority.has("erosion_patch_locks"))
	if "fresh" in a:
		clock_until("first genuine warning",func():return s.erosion_cracks.has(EDGE),3.)
		inspect(EDGE);assert(g.hud._erosion_patch_button.visible and g.hud._erosion_patch_button.disabled and s.ore==1);g.hud.erosion_patch_requested.emit();assert(not s.construction_sites.has(EDGE) and s.ore==1)
		point(Vector2i(4,4));point(Vector2i(2,4));clock_until("two physical ore deliveries earn sufficient stock",func():return s.ore==3,20.)
		assert(s.cells[EDGE]=="lava" and not s.erosion_patchable(EDGE) and not s.erosion_patchable(Vector2i(3,10)) and s.erosion_cracks.has(BANK_FACE))
		point(BANK_FACE,KEY_2);assert(s.roads[BANK_FACE] and s.ore==2);inspect(BANK_FACE)
		assert(g.hud._erosion_patch_button.is_visible_in_tree() and not g.hud._erosion_patch_button.disabled and g.hud._road_reclaim_button.visible)
		var tested:=0
		for dims in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1080),Vector2i(3840,2160)]:
			root.size=dims;await process_frame
			for scale in ["compact","auto","large"]:
				g.graphics.set_preferences({"hud_scale":scale});g._apply_hud_scale();g.hud.render(s);var patch:Rect2=g.hud._erosion_patch_button.get_global_rect();var remove:Rect2=g.hud._road_reclaim_button.get_global_rect()
				assert(root.get_visible_rect().encloses(patch) and not patch.intersects(remove));tested+=1
		assert(tested==18);root.size=Vector2i(1280,720);g.graphics.set_preferences({"hud_scale":"auto"});g._apply_hud_scale();await process_frame
		if "untouched" in a:
			clock_until("unrepaired paid road gives way normally",func():return s.cells[BANK_FACE]=="lava",20.);assert(not s.roads.has(BANK_FACE) and s.ore==2 and s.resource_priority.erosion_patch_locks.is_empty());print("M10_EROSION_CONTROL_OK normal unrepaired road gave way at unchanged tick ",s.elapsed_ticks);quit();return
		if "partial" in a:
			clock_until("limited time for first unit only",func():return s.elapsed_ticks==364,18.)
		if "late" in a:
			clock_until("last three ticks of surviving floor",func():return s.erosion_cracks[BANK_FACE]>.988,18.)
		input_click(g.hud._erosion_patch_button.get_global_rect().get_center());g.hud.erosion_patch_requested.emit();assert(s.construction_sites[BANK_FACE].surface_patch and s.ore==0)
		if "partial" in a:
			clock_until("one paid material physically laid before collapse",func():return s.construction_sites.has(BANK_FACE) and s.construction_sites[BANK_FACE].delivered==1,3.)
			assert(not s.ore and s.erosion_cracks.has(BANK_FACE));key(KEY_F5);assert(Save.read_slot().state.construction_sites[BANK_FACE].delivered==1)
			print("M10_EROSION_PARTIAL_OK one physical material on still burning road at tick ",s.elapsed_ticks);quit();return
		if "late" in a:
			clock_until("lava before work done",func():return s.cells[BANK_FACE]=="lava",4.);assert(not s.construction_sites.has(BANK_FACE) and not s.resource_priority.erosion_patch_locks.has(BANK_FACE) and not s.roads.has(BANK_FACE) and not s.piles.has(BANK_FACE))
			inspect(BANK_FACE);g.hud.erosion_patch_requested.emit();assert(not s.construction_sites.has(BANK_FACE));print("M10_EROSION_TOO_LATE_OK lava consumed uncompleted job at tick ",s.elapsed_ticks," no resurrection or ore on lava");quit();return
		clock_until("actual outbound material",func():return s.workers.any(func(k):return k.supply_site==BANK_FACE and k.cargo=="ore") and s.construction_sites[BANK_FACE].delivered==0,7.)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="m10" and slot.state.construction_sites[BANK_FACE].surface_patch and not slot.state.erosion_cracks.is_empty())
		print("M10_EROSION_REAL_ORE_OK two ore paid after genuine mining, two HUD controls separate in 18 layouts, first actual loaded worker at tick ",s.elapsed_ticks);quit();return
	if "loss" in a:
		assert(s.construction_sites[BANK_FACE].delivered==1)
		clock_until("collapse after just one completed delivery",func():return s.cells[BANK_FACE]=="lava",3.)
		assert(not s.roads.has(BANK_FACE) and not s.construction_sites.has(BANK_FACE) and not s.piles.has(BANK_FACE) and not s.resource_priority.erosion_patch_locks.has(BANK_FACE))
		var left:int=s.ore;for stock in s.piles.values():left+=stock.ore
		assert(left<2 and not s.failed);print("M10_EROSION_PARTIAL_LOSS_OK local material lost to real lava; no double refund, physical remainder ",left);quit();return
	if "finish" in a:
		assert(s.resource_priority.erosion_patch_locks.get(BANK_FACE)==109 and s.ore==0 and not s.recovered_hq)
		for p in [Vector2i(8,7),Vector2i(13,8),Vector2i(17,5),Vector2i(17,13),Vector2i(22,13),Vector2i(23,13)]:
			assert(s.revealed.has(p),str(["not revealed",p]))
			g.world.focus_cell(p,8.,-.7);g.world.render(s,0.);point(p);assert(s.queued.has(p) or s.workers.any(func(k):return k.target==p),str([p,s.message]))
			clock_until("ordinary dry breach: "+str(p),func():return s.cells[p] in ["floor","rubble"],95.)
		clock_until("actual miner reaches abandoned HQ without the paid shortcut",func():return s.recovered_hq,90.)
		assert(s.blast_count==0 and s.structures[s.base].level==1 and s.cells[Vector2i(23,4)]=="hard_rock" and s.cells[BANK_FACE]=="lava")
		await collect(15);assert(s.crystals==15 and s.finished and not s.failed and s.blast_count==0)
		print("M10_EROSION_FULL_WIN_OK both early ore actually spent on ground, old road later lava; ordinary wall bypass still reaches HQ and 15/15 with no training or hard shortcut");quit();return
	if "abort" in a:
		var job:Dictionary=s.construction_sites[BANK_FACE];var carried:Array=s.workers.filter(func(k):return k.supply_site==BANK_FACE and k.cargo=="ore")
		var before:int=s.ore;var drops:=0
		for stock in s.piles.values():drops+=stock.ore
		assert(not carried.is_empty() and job.delivered==0)
		inspect(BANK_FACE);assert(g.hud._site_cancel.visible and g.hud._site_cancel.text=="Отменить ремонт");input_click(g.hud._site_cancel.get_global_rect().get_center());assert(not s.construction_sites.has(BANK_FACE) and s.ore==before+2-carried.size())
		var after:=0;for stock in s.piles.values():after+=stock.ore
		assert(after-drops==carried.size() and s.roads[BANK_FACE] and s.erosion_cracks.has(BANK_FACE))
		key(KEY_F5);assert(Save.read_slot().state.piles==s.piles);print("M10_EROSION_CANCEL_OK unsent ore returned, ",carried.size()," actual carried ore left on ground; normal erosion did not pause");quit();return
	if "shovel" in a:
		assert(s.construction_sites[BANK_FACE].delivered==0 and s.ore==0);var first:=false
		for n in 450:
			g._process(1./30.);frame+=1
			if s.construction_sites.has(BANK_FACE) and s.construction_sites[BANK_FACE].delivered==1:first=true
			if s.workers.any(func(k):return k.state=="patching_erosion" and k.progress>.12):break
		var ix:int=s.workers.find_custom(func(k):return k.state=="patching_erosion");assert(ix>=0 and first);var w:Dictionary=s.workers[ix]
		g.world.render(s,0.);assert(w.cell==BANK_FACE and w.cargo=="" and s.construction_sites[BANK_FACE].delivered==2 and s.erosion_cracks.has(BANK_FACE) and not s.resource_priority.erosion_patch_locks.has(BANK_FACE))
		assert(not w.tools.has("shovel") and g.world.miners[ix].find_child("ShovelTool",true,false).visible)
		inspect(BANK_FACE);assert(g.hud._site_material_label.text.contains("лопатой"));key(KEY_F5)
		var slot:=Save.read_slot();assert(slot.state.workers[ix].state=="patching_erosion")
		var bad:=slot.duplicate(true);bad.state.construction_sites[BANK_FACE].delivered=1;assert(Save._prepare(bad).is_empty())
		print("M10_EROSION_SHOVEL_OK actual first placement 1/2, then two delivered, worker ",ix," at ",w.cell," shovel displayed but belt unchanged; saved during work at ",w.progress);quit();return
	if "lock" in a:
		assert(s.erosion_cracks.has(BANK_FACE) and s.construction_sites[BANK_FACE].delivered==2);var w:Dictionary=s.workers.filter(func(k):return k.state=="patching_erosion")[0]
		key(KEY_SPACE);var before:=[w.progress,s.erosion_cracks[BANK_FACE],s.elapsed_ticks];for n in 30:g._process(1./30.)
		assert(before==[w.progress,s.erosion_cracks[BANK_FACE],s.elapsed_ticks]);key(KEY_SPACE)
		clock_until("physical patch completion",func():return s.resource_priority.erosion_patch_locks.has(BANK_FACE),5.)
		assert(s.cells[BANK_FACE]=="floor" and s.roads[BANK_FACE] and s.resource_priority.erosion_patch_locks[BANK_FACE]==150 and not s.erosion_cracks.has(BANK_FACE) and not s.construction_sites.has(BANK_FACE))
		clock_until("part consumed of temporary cooling lock",func():return s.resource_priority.erosion_patch_locks[BANK_FACE]==109,6.)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.resource_priority.erosion_patch_locks[BANK_FACE]==109)
		for issue in ["far","over","double"]:
			var x:=slot.duplicate(true)
			match issue:
				"far":x.state.resource_priority.erosion_patch_locks[Vector2i(1,1)]=20
				"over":x.state.resource_priority.erosion_patch_locks[BANK_FACE]=151
				"double":x.state.erosion_cracks[BANK_FACE]=.3
			assert(Save._prepare(x).is_empty())
		print("M10_EROSION_LOCK_OK exact paused work, two real ore spent, road preserved and active erosion cleared; saved with 109/150 hold ticks left");quit();return
	assert(s.resource_priority.erosion_patch_locks[BANK_FACE]==109 and not s.erosion_cracks.has(BANK_FACE))
	var start:int=s.elapsed_ticks;clock_until("temporary protection expires",func():return not s.resource_priority.erosion_patch_locks.has(BANK_FACE),10.)
	assert(s.elapsed_ticks-start==109 and not s.erosion_cracks.has(BANK_FACE) and s.roads[BANK_FACE]);clock_until("new genuine erosion after lock",func():return s.erosion_cracks.has(BANK_FACE),1.)
	assert(s.elapsed_ticks-start==110 and s.erosion_cracks[BANK_FACE]<.01);clock_until("unrepaired again eventually lava",func():return s.cells[BANK_FACE]=="lava",18.)
	assert(not s.roads.has(BANK_FACE) and not s.failed and s.ore==0);print("M10_EROSION_RESTART_OK hold restored for exactly 109 ticks, fresh crack then normal 8s path erosion, actual lava tick ",s.elapsed_ticks);quit()
