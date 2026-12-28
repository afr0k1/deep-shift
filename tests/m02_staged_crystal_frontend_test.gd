extends "res://tests/selected_driller_hold_frontend_test.gd"
# Four distinct physical chunks in the newly staged OPTIONAL M02 crystal
# cell, never four stock credits at excavation. Real F5, ordinary player
# LMB cancellation/restart, physical manual collection and generator route.
const TARGET:=Vector2i(12,7)
const FACE:=Vector2i(11,7)
const GATE:=Campaign.PATH_TO_POWER_GATE
const POOL:=Campaign.PATH_TO_POWER_RESERVE
const HOME_ORE:=Vector2i(4,3)
const ROAD:=Vector2i(1,4)
const PAD:=Vector2i(1,3)
var events:Array=[]
var notices:Array=[]
var generic:Array=[]
var receipts:Array=[]

func no_auto():
	if not g.hud._auto_button.is_visible_in_tree():
		input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
	assert(g.hud._auto_button.is_visible_in_tree() and g.sim.auto_collect)
	input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(not g.sim.auto_collect)

func listen():
	g.sim.staged_seam_yielded.connect(func(p,foot,left):if p==TARGET:events.append([g.sim.elapsed_ticks,foot,left]))
	g.sim.crystal_excavated.connect(func(p):if p==TARGET or p.distance_squared_to(TARGET)==1:notices.append([g.sim.elapsed_ticks,p]))
	g.sim.excavation_sound.connect(func(cue,p):if p==TARGET:generic.append([cue,g.sim.elapsed_ticks]))
	g.sim.depot_crystal_delivered.connect(func(p):receipts.append(p))

func driller()->int:return g.sim.workers.find_custom(func(k):return k.target==TARGET and k.state=="digging" and k.path.is_empty())
func bank()->Array:return [g.sim.ore,g.sim.crystals,g.sim.delivered_crystals]
func crystals_on_face()->int:return g.sim.piles.get(FACE,{}).get("crystal",0)
func phase_stock(chunks:int):
	var s=g.sim
	assert(s.crystals==0 and s.delivered_crystals==0 and s.ore==30 and not s.auto_collect)
	assert(crystals_on_face()==chunks and s.piles.get(FACE,{}).get("ore",0)==0 and not s.piles.has(TARGET))
	assert(not s.revealed.has(POOL) and s.cells[GATE]=="wall" and not s.finished and not s.failed)

func use_mode(tile:Vector2i,k:Key):
	key(k);await click_map(tile)

func visible_site(kind:String,prefer:Vector2i)->Vector2i:
	var s=g.sim
	var options:Array=s.cells.keys()
	options.sort_custom(func(a:Vector2i,b:Vector2i):return a.distance_squared_to(prefer)<b.distance_squared_to(prefer))
	for p:Vector2i in options:
		if s.single_cell_placement_preview(p,kind).get("role","")=="valid" and aim(p).is_finite():return p
	return Vector2i(-1,-1)

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(1,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;listen()
	assert(g.current_id=="m02" and g.completed.has("m01") and s.revealed.has(TARGET) and not s.revealed.has(POOL) and s.cells[GATE]=="wall")
	if "legacy" in a:
		# Actual saved #59 ordinary M02, independently produced in separate
		# archive. Never insert a new stage marker into this old save.
		assert(not s.resource_priority.has("staged_crystal_cell") and s.staged_seam_material(TARGET)=="" and s.staged_seam_remaining(TARGET)==0 and s.cells[TARGET]=="crystal" and not s.auto_collect)
		var i:=driller();assert(i>=0)
		var old:=Save.read_slot();assert(s.workers[i].progress==old.state.workers[i].progress and s.elapsed_ticks==old.state.elapsed_ticks)
		var before:=bank()
		clock_until("archived ordinary single crystal physically drops",func():return s.cells[TARGET] in ["floor","rubble"],80.)
		assert(s.piles[TARGET].crystal==1 and s.piles[TARGET].ore==0 and events.is_empty() and notices.size()==1 and notices[0][1]==TARGET and bank()==before and not s.revealed.has(POOL))
		print("M02_STAGED_CRYSTAL_HISTORIC_ONE_OK actual old partial save still drops exactly one ordinary crystal; no staged yield at tick ",s.elapsed_ticks);quit();return
	assert(s.resource_priority.get("staged_crystal_cell",Vector2i(-1,-1))==TARGET and s.staged_seam_material(TARGET)=="crystal")
	if "fresh" in a:
		assert(s.staged_seam_remaining(TARGET)==4 and s.cells[TARGET]=="crystal" and s.crystals==0 and s.ore==30)
		await no_auto();phase_stock(0)
		await click_map(TARGET)
		clock_until("actual miner reaches dry face and begins first of four seam sections",func():return driller()>=0 and s.workers[driller()].progress>.35,95.)
		var i:=driller();var w:Dictionary=s.workers[i]
		assert(w.cell==FACE and s.cells[FACE]=="floor" and s._route(s.base,FACE,false,false,false,true)!=null and w.tools.has("drill") and w.path.is_empty() and s.staged_seam_remaining(TARGET)==4 and events.is_empty() and notices.is_empty(),str([w.cell,w.tools,s.staged_seam_remaining(TARGET),events,notices]))
		phase_stock(0);key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id=="m02" and slot.state.resource_priority.staged_crystal_cell==TARGET and slot.state.staged_seams[TARGET]==4 and slot.state.workers[i].progress==w.progress and slot.state.workers[i].target==TARGET)
		print("M02_STAGED_CRYSTAL_FIRST_CUT_OK real exposed face ",FACE," first incomplete section ",w.progress," tick ",s.elapsed_ticks," no crystals or stock yet");quit();return
	if "first" in a:
		assert(s.staged_seam_remaining(TARGET)==4)
		var i:=driller();assert(i>=0);var w:Dictionary=s.workers[i];var old:=Save.read_slot()
		assert(w.progress==old.state.workers[i].progress and w.pos==old.state.workers[i].pos and s.elapsed_ticks==old.state.elapsed_ticks)
		phase_stock(0)
		clock_until("first physical energy crystal chip hits dry face",func():return s.staged_seam_remaining(TARGET)==3,65.)
		assert(s.cells[TARGET]=="crystal" and w.target==TARGET and driller()==i and w.progress==0. and events.size()==1 and events[0][1]==FACE and events[0][2]==3 and notices==[[events[0][0],FACE]] and generic.is_empty())
		phase_stock(1);key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.state.staged_seams[TARGET]==3 and slot.state.piles[FACE].crystal==1 and slot.state.workers[i].progress==0.)
		print("M02_STAGED_CRYSTAL_ONE_LOOSE_OK exact one actual yield and matching one discovery notification at tick ",s.elapsed_ticks," wall still crystal; no stock credit");quit();return
	if "middle" in a:
		assert(s.staged_seam_remaining(TARGET)==3 and s.cells[TARGET]=="crystal")
		var i:=driller();assert(i>=0 and s.workers[i].progress==0.);phase_stock(1)
		clock_until("next physical section advanced part way without second chip",func():return s.workers[i].progress>.35,45.)
		assert(events.is_empty() and notices.is_empty() and s.staged_seam_remaining(TARGET)==3 and s.queued.has(TARGET))
		phase_stock(1);key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.state.workers[i].progress==s.workers[i].progress and slot.state.staged_seams[TARGET]==3 and slot.state.piles[FACE].crystal==1)
		print("M02_STAGED_CRYSTAL_SECOND_PARTIAL_OK exact cold one loose, second section now ",s.workers[i].progress," tick ",s.elapsed_ticks," still only one actual chip");quit();return
	if "cancel" in a:
		assert(s.staged_seam_remaining(TARGET)==3 and s.cells[TARGET]=="crystal")
		var i:=driller();assert(i>=0);var old:=Save.read_slot();assert(s.workers[i].progress==old.state.workers[i].progress and s.elapsed_ticks==old.state.elapsed_ticks)
		var tick:int=s.elapsed_ticks;phase_stock(1)
		await click_map(TARGET)
		assert(s.elapsed_ticks==tick and not s.queued.has(TARGET) and driller()==-1 and s.staged_seam_remaining(TARGET)==3 and s.cells[TARGET]=="crystal" and events.is_empty() and notices.is_empty())
		phase_stock(1);key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.state.staged_seams[TARGET]==3 and not slot.state.queued.has(TARGET) and slot.state.piles[FACE].crystal==1)
		print("M02_STAGED_CRYSTAL_CANCEL_OK stopped second work by actual LMB, first physical chip preserved, no phantom repeat; F5 at ",tick);quit();return
	if "remaining" in a:
		assert(s.staged_seam_remaining(TARGET)==3 and s.cells[TARGET]=="crystal" and not s.queued.has(TARGET) and driller()==-1)
		phase_stock(1);await click_map(TARGET)
		clock_until("all remaining three real sections are physically yielded",func():return s.staged_seam_remaining(TARGET)==0,145.)
		assert(s.cells[TARGET]=="rubble" and not s.queued.has(TARGET) and events.size()==3 and events.map(func(k):return k[2])==[2,1,0] and events.all(func(k):return k[1]==FACE) and notices==events.map(func(k):return [k[0],k[1]]) and generic.is_empty())
		phase_stock(4);key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.state.staged_seams[TARGET]==0 and slot.state.piles[FACE].crystal==4 and not slot.state.queued.has(TARGET) and slot.state.crystals==0 and slot.state.delivered_crystals==0)
		print("M02_STAGED_CRYSTAL_FOUR_LOOSE_OK cancellation+continuation yields ",events," and earlier first chip, total4 on physical floor; no bank/duplicate or generic impact");quit();return

	assert("build" in a and s.staged_seam_remaining(TARGET)==0 and s.cells[TARGET]=="rubble")
	phase_stock(4)
	# With automatic collection still off, manually mark this exact floor
	# pile and only the revealed initial eight-ore reserve near home.
	await use_mode(FACE,KEY_G)
	clock_until("all four actual seam crystals physically carried to the Tool Store",func():return s.crystals==4 and s.delivered_crystals==4,230.)
	assert(receipts.size()==4 and receipts.all(func(p):return p==s.base) and crystals_on_face()==0 and events.is_empty() and notices.is_empty() and s.ore==30)
	assert(not s.revealed.has(POOL) and s.cells[GATE]=="wall")
	await use_mode(HOME_ORE,KEY_G)
	clock_until("actual initial eight loose ore delivered",func():return s.ore==38,180.)
	clock_until("crew free before construction",func():return s.workers.all(func(k):return k.state=="idle"),40.)
	assert(s.crystals==4 and not s.revealed.has(POOL))
	await use_mode(s.base,KEY_7);assert(s.structures[s.base].level==2)
	await use_mode(ROAD,KEY_2);clock_until("physical first power path",func():return s.roads.get(ROAD,false),100.)
	await use_mode(PAD,KEY_4);clock_until("actual paid teleport pad",func():return s.structures.has(PAD),165.)
	assert(not s.structures[PAD].powered and s._connected.has(PAD))
	await use_mode(PAD,KEY_7);assert(s.structures[PAD].level==2)
	var next_road:=visible_site("road",Vector2i(2,5));assert(next_road!=Vector2i(-1,-1))
	await use_mode(next_road,KEY_2);clock_until("physical second connected path",func():return s.roads.get(next_road,false),120.)
	assert(s.ore>=12 and s.crystals==4 and not s.revealed.has(POOL))
	var plant:=visible_site("power_station",Vector2i(2,6));assert(plant!=Vector2i(-1,-1))
	await use_mode(plant,KEY_3);assert(s.construction_sites.has(plant) and s.crystals==2 and not s.finished)
	clock_until("actual paid generator gets real ore/crystal carriers",func():return s.workers.any(func(k):return k.supply_site==plant and k.state=="supply_deliver" and k.cargo=="ore"),180.)
	assert(not s.structures.has(plant))
	clock_until("real generator completes and powers mission objective",func():return s.finished and s.structures.get(plant,{}).get("powered",false),180.)
	assert(not s.failed and s.crystals==2 and s.delivered_crystals==4 and not s.revealed.has(POOL) and s.cells[GATE]=="wall")
	print("M02_STAGED_CRYSTAL_REAL_GENERATOR_WIN_OK four genuine loose pickups, exactly two spent in actual physical generator, bank2, eastern reserve never accessed, paid station ",plant);quit()
