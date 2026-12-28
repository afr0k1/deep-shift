extends "res://tests/selected_driller_hold_frontend_test.gd"
# Genuine old/new M24 from earned access. Real external cutting and haul;
# the safe preserved-seam branch never exposes the optional lava pocket.
const CAP:=Vector2i(24,15)
const INNER:=Vector2i(24,14)
const LIQUID:=Vector2i(24,13)
const FACE:=Vector2i(24,16)
const PLANT:=Vector2i(2,8)
const AIR:=Vector2i(2,7)
var chunks:Array=[]
var notices:Array=[]
var generic:Array=[]
var receipts:Array=[]
var burns:Array=[]
func listen():
	g.sim.staged_seam_yielded.connect(func(p,f,r):if p==CAP:chunks.append([g.sim.elapsed_ticks,f,r,g.sim.crystals,g.sim.delivered_crystals]))
	g.sim.crystal_excavated.connect(func(p):if p==CAP or p.distance_squared_to(CAP)==1:notices.append([g.sim.elapsed_ticks,p]))
	g.sim.excavation_sound.connect(func(c,p):if p==CAP:generic.append([c,p,g.sim.elapsed_ticks]))
	g.sim.depot_crystal_delivered.connect(func(p):receipts.append([g.sim.elapsed_ticks,p]))
	g.sim.erosion_front_breached.connect(func(points):for p in points:burns.append([g.sim.elapsed_ticks,p]))
func auto_haul(v:bool):
	if g.sim.auto_collect==v:return
	if not g.hud._auto_button.is_visible_in_tree():
		input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
	assert(g.hud._auto_button.is_visible_in_tree() and g.sim.auto_collect!=v)
	input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(g.sim.auto_collect==v)
func use_mode(tile:Vector2i,k:Key):
	key(k);await click_map(tile)
func loose()->int:
	var tally:=0
	for d:Vector2i in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:tally+=int(g.sim.piles.get(CAP+d,{}).get("crystal",0))
	return tally
func budget()->int:
	var s=g.sim;var total:int=s.crystals
	for p in s.cells:
		if s.cells[p]=="crystal":total+=maxi(1,s.staged_seam_remaining(p))
	for p in s.piles:total+=int(s.piles[p].get("crystal",0))
	return total
func sealed(remaining:int):
	var s=g.sim
	assert(s.resource_priority.get("lava_pocket_seam",Vector2i(-1,-1))==CAP and s.staged_seam_material(CAP)=="crystal" and s.staged_seam_remaining(CAP)==remaining)
	assert(s.cells[CAP]=="crystal" and s.cells[INNER]=="floor" and s.cells[LIQUID]=="lava" and not s.revealed.has(INNER) and not s.revealed.has(LIQUID) and s.revealed.has(CAP))
	assert(not s.erosion_cracks.has(INNER) and not s.erosion_cracks.has(CAP) and not s.erosion_cracks.has(FACE) and s.cells[FACE]=="floor" and not s._erosion_age.has(INNER) and not s._erosion_age.has(CAP) and not s._erosion_age.has(FACE))
	assert(not s.finished and not s.failed and s.oxygen_remaining>0.)
func seed_route():
	var s=g.sim
	assert(s.crystals==5 and s.ore==31 and budget()==77)
	await auto_haul(false)
	await use_mode(PLANT,KEY_3);assert(s.structures.get(PLANT,{}).get("powered",false))
	await use_mode(AIR,KEY_5);assert(s.structures.get(AIR,{}).get("powered",false))
	await use_mode(Vector2i(4,8),KEY_F)
	# Real old lava front and original northern routes.
	for p in [Vector2i(13,5),Vector2i(22,5)]:
		assert(s.revealed.has(p) and s.cells[p]=="wall")
		await use_mode(p,KEY_1)
		clock_until("natural northern route gate "+str(p),func():return s.cells[p] in ["floor","rubble"],45.)
	assert(s.cells[Vector2i(8,13)]=="lava" and s.cells[Vector2i(11,15)]=="lava" and s.cells[Vector2i(11,14)]=="crystal")
	assert(s.revealed.has(CAP) and s.cells[CAP]=="crystal" and s.revealed.has(FACE))
	var chosen:=-1;var shortest:=9999
	for i in s.workers.size():
		var w:Dictionary=s.workers[i];var r=s._route(w.cell,FACE,false,false,false,true,false,w)
		if w.vehicle=="" and w.state=="idle" and w.stun<=0. and w.cargo.is_empty() and r!=null and r.size()<shortest:
			chosen=i;shortest=r.size()
	assert(chosen>=0)
	await hold_click(chosen);await click_right(FACE)
	assert(s.workers[chosen].state=="direct_move" and s.workers[chosen].target==FACE)
	clock_until("real selected worker approaches external southern dry face",func():return s.workers[chosen].state=="idle" and s.workers[chosen].cell==FACE,35.)
	return chosen
func stock_guard(delivered:int):
	assert(g.sim.delivered_crystals==delivered and not g.sim.auto_collect and not g.sim.finished and not g.sim.failed and g.sim.oxygen_remaining>0.)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a or "legacy_write" in a:
		await launch_row(23,true);g.set_process(false);g._process(0.)
		var s=g.sim;assert(g.current_id=="m24" and s.goal==45)
		var actor:int=await seed_route();listen()
		if "legacy_write" in a:
			assert(not s.resource_priority.has("lava_pocket_seam") and s.staged_seam_remaining(CAP)==0 and s.revealed.has(INNER) and s.revealed.has(LIQUID))
		else:sealed(4)
		await use_mode(CAP,KEY_1)
		clock_until("same physically adjacent miner begins cut",func():return s.workers[actor].state=="digging" and s.workers[actor].target==CAP and s.workers[actor].progress>0.,10.)
		assert(s.workers[actor].cell==FACE and s.workers[actor].path.is_empty() and s.workers[actor].vehicle=="")
		if "legacy_write" in a:
			assert(s.workers[actor].progress<1. and loose()==0 and chunks.is_empty())
			key(KEY_F5);var old:=Save.read_slot();assert(old.mission_id=="m24" and old.state.workers[actor]==s.workers[actor] and not old.state.resource_priority.has("lava_pocket_seam"))
			print("M24_HAZARD_SEAM_LEGACY_F5_OK actual old ordinary cap cut actor=",actor," tick=",s.elapsed_ticks," revealed inner/liquid true");quit();return
		var credit:int=s.delivered_crystals;var bank:int=s.crystals
		clock_until("first material leaves actual solid cap",func():return s.staged_seam_remaining(CAP)==3,30.)
		sealed(3);assert(loose()==1 and s.piles[FACE].crystal==1 and chunks.size()==1 and chunks[0][1]==FACE and chunks[0][2]==3 and generic.is_empty() and notices==[[chunks[0][0],FACE]])
		stock_guard(credit);assert(s.crystals==bank)
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id=="m24" and slot.state.staged_seams[CAP]==3 and slot.state.workers[actor]==s.workers[actor] and not slot.state.revealed.has(INNER) and not slot.state.revealed.has(LIQUID))
		print("M24_HAZARD_SEAM_FIRST_F5_OK actor=",actor," face=",FACE," tick=",s.elapsed_ticks," actual1 loose, remaining3, bank=",bank," air=",s.oxygen_remaining);quit();return
	var original:=Save.read_slot()
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;listen();assert(g.current_id=="m24" and s.workers==original.state.workers and s.elapsed_ticks==original.state.elapsed_ticks and s.piles==original.state.piles and s.revealed==original.state.revealed and s.crystals==original.state.crystals and s.oxygen_remaining==original.state.oxygen_remaining)
	if "legacy_read" in a:
		assert(not s.resource_priority.has("lava_pocket_seam") and s.staged_seam_remaining(CAP)==0 and s.cells[CAP]=="crystal" and s.revealed.has(INNER) and s.revealed.has(LIQUID))
		var credit:int=s.delivered_crystals;var bank:int=s.crystals
		clock_until("old ordinary cut finishes one material",func():return s.cells[CAP] in ["floor","rubble"],15.)
		assert(s.piles[CAP].crystal==1 and chunks.is_empty() and generic.size()==1 and notices.size()==1 and notices[0][1]==CAP and not s.erosion_cracks.has(CAP) and not s.erosion_cracks.has(INNER))
		stock_guard(credit);assert(s.crystals==bank)
		print("M24_HAZARD_SEAM_LEGACY_ORDINARY_OK original 1 crystal and open old map, no new erosion");quit();return
	if "second_third" in a:
		sealed(3);assert(loose()==1 and s.piles[FACE].crystal==1)
		var credit:int=s.delivered_crystals;var bank:int=s.crystals
		clock_until("second separate real crystal release",func():return s.staged_seam_remaining(CAP)==2,30.)
		sealed(2);assert(loose()==2 and s.piles[FACE].crystal==2 and chunks.size()==1 and chunks[0][2]==2)
		clock_until("third separate real crystal release",func():return s.staged_seam_remaining(CAP)==1,30.)
		sealed(1);assert(loose()==3 and s.piles[FACE].crystal==3 and chunks.map(func(k):return k[2])==[2,1] and generic.is_empty() and notices==chunks.map(func(k):return [k[0],k[1]]))
		stock_guard(credit);assert(s.crystals==bank)
		# Deliberate actual cancellation before the last section is destroyed.
		await use_mode(CAP,KEY_1);assert(not s.queued.has(CAP) and not s.workers.any(func(w):return w.target==CAP and w.state in ["moving","digging"]))
		sealed(1)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.staged_seams[CAP]==1 and not slot.state.queued.has(CAP) and slot.state.piles[FACE].crystal==3 and not slot.state.revealed.has(INNER))
		print("M24_HAZARD_SEAM_CANCEL_THREE_OK two further real events=",chunks," tick=",s.elapsed_ticks," three loose only, one cap untouched");quit();return
	if "hold" in a:
		sealed(1);assert(loose()==3 and not s.queued.has(CAP) and s.piles[FACE].crystal==3)
		var begin:int=s.elapsed_ticks;var credit:int=s.delivered_crystals;var bank:int=s.crystals
		clock_until("hold the intact last section longer than all old flood intervals",func():return s.elapsed_ticks-begin>=480,35.)
		sealed(1);assert(loose()==3 and chunks.is_empty() and not burns.any(func(k):return k[1] in [INNER,CAP,FACE]) and not s.queued.has(CAP) and s.crystals==bank)
		stock_guard(credit)
		await use_mode(FACE,KEY_G)
		clock_until("all three safely removed by actual carriers",func():return s.delivered_crystals==credit+3,100.)
		assert(s.piles.get(FACE,{}).get("crystal",0)==0 and receipts.size()==3 and s.crystals==bank+3 and chunks.is_empty())
		sealed(1)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.staged_seams[CAP]==1 and slot.state.delivered_crystals==credit+3 and not slot.state.revealed.has(INNER) and not slot.state.revealed.has(LIQUID))
		print("M24_HAZARD_SEAM_SAFE_HAUL_OK 480 real ticks without hidden breach, three actual bank receipts=",receipts," stock=",s.crystals," air=",s.oxygen_remaining," tick=",s.elapsed_ticks)
		if "win" in a:await finish_m24()
		quit();return
	assert(false)

func finish_m24():
	var s=g.sim;await auto_haul(true);key(KEY_1)
	var near:=false
	for wave in 160:
		if s.finished or s.failed:break
		var choices:Array=[]
		for c in s.revealed:
			if c!=CAP and s.cells[c]=="crystal" and not s.queued.has(c) and s._route(s.base,c,true)!=null:choices.append(c)
		choices.sort_custom(func(a,b):return a.distance_squared_to(s.base)<b.distance_squared_to(s.base))
		for c in choices.slice(0,maxi(0,8-s.queued.size())):
			if aim(c).is_finite():await click_map(c)
		for f in 110:
			if s.finished or s.failed:break
			g._process(1./30.);frame+=1
			if not near and s.crystals==44:
				assert(not s.finished and not g.hud._victory.visible and s.oxygen_remaining>0.);near=true
				key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.crystals==44 and slot.state.staged_seams[CAP]==1 and not slot.state.revealed.has(INNER))
	assert(s.finished and not s.failed and s.crystals==45 and near and s.staged_seam_remaining(CAP)==1 and s.cells[CAP]=="crystal" and not s.revealed.has(INNER) and not s.revealed.has(LIQUID) and not s.erosion_cracks.has(INNER) and s.cells[FACE]=="floor")
	print("M24_HAZARD_SEAM_SAFE_REAL_WIN_OK physical 44→45 with last cap section intact, no hidden lava breach, air=",s.oxygen_remaining," delivered=",s.delivered_crystals," tick=",s.elapsed_ticks)
