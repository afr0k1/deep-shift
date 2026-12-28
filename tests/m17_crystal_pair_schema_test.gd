extends SceneTree
# Current authored M17 geometry and genuine concurrent staged crystal jobs.
# Invalid snapshots below are detached data and are never applied to gameplay.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Sim=preload("res://game/mine_sim.gd")
const Save=preload("res://game/mission_save.gd")
const NORTH:=Vector2i(7,4)
const SOUTH:=Vector2i(7,12)
const REMOVED=[Vector2i(9,4),Vector2i(11,4),Vector2i(12,2),Vector2i(9,12),Vector2i(11,12),Vector2i(8,14)]
var g
func _initialize():call_deferred("go")
func ok(data:Dictionary)->bool:return not Save._prepare(data).is_empty()
func wait(s,condition:Callable,max_ticks:=3000)->bool:
	for k in max_ticks:
		if condition.call():return true
		s.advance(Sim.STEP)
		if s==g.sim and k%5==0:g._update_fog()
	return condition.call()
func total(s,kind:String)->int:
	var count:=0
	for p in s.piles.values():count+=int(p.get(kind,0))
	return count
func active(s,c:Vector2i)->int:return s.workers.find_custom(func(w):return w.target==c and w.state=="digging" and w.path.is_empty())
func stock_geometry(s)->Vector2i:
	var all:int=s.crystals;var west:int=s.crystals
	for at in s.cells:
		if s.cells[at]!="crystal":continue
		var amount:int=s.staged_seam_remaining(at) if s.staged_seam_remaining(at)>0 else 1
		all+=amount
		if at.x<13:west+=amount
	for at in s.piles:
		all+=int(s.piles[at].get("crystal",0))
		if at.x<13:west+=int(s.piles[at].get("crystal",0))
	return Vector2i(all,west)
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false);g.completed=Campaign.PLAYABLE.keys()
	g.menu.mission_selected.emit("m17");g.set_process(false);g._process(0.)
	var s=g.sim
	assert(s.staged_seams=={NORTH:4,SOUTH:4} and stock_geometry(s)==Vector2i(53,25))
	for at in REMOVED:assert(s.cells[at]=="wall")
	for at in [Vector2i(3,4),Vector2i(5,4),Vector2i(5,12),Vector2i(12,14),Vector2i(10,2)]:assert(s.cells[at]=="crystal")
	for at in [Vector2i(13,10),Vector2i(13,14)]:assert(s.cells[at]=="wall")
	assert(s.stock_lava_ambushes.map(func(a):return a.threshold)==[10,20])
	var fresh:=Save.capture("m17",s);assert(ok(fresh))
	# Restore the historic singleton topology in an explicit v61 test fixture.
	var old:=fresh.duplicate(true);old.state.resource_priority.erase("staged_crystal_pair");old.state.resource_priority.erase("staged_digger");old.state.staged_seams.clear()
	for at in REMOVED:old.state.cells[at]="crystal"
	assert(ok(old))
	var historic=Sim.new();assert(Save.restore(historic,old) and historic.staged_seams.is_empty() and stock_geometry(historic)==Vector2i(53,25))
	assert(historic._dig_duration({"target":NORTH,"vehicle":""})/Sim.PcTempo.CLOCK_RATE==Sim.PcTempo.MINERAL_HOST_SECONDS)
	for flaw in ["type","duplicate","reverse","three","wrong_cell","float_coord","missing_ledger","extra_ledger","wrong_material","fifth","negative","float","hidden_used","zero_but_wall","without_marker","wrong_mission","single_marker","bad_wave","bad_den","bad_warning","bad_tempo","bad_air","reintroduced_host"]:
		var x:=fresh.duplicate(true);var q:Dictionary=x.state
		match flaw:
			"type":q.resource_priority.staged_crystal_pair=true
			"duplicate":q.resource_priority.staged_crystal_pair=[NORTH,NORTH]
			"reverse":q.resource_priority.staged_crystal_pair=[SOUTH,NORTH]
			"three":q.resource_priority.staged_crystal_pair=[NORTH,SOUTH,Vector2i(3,4)]
			"wrong_cell":q.resource_priority.staged_crystal_pair=[NORTH,Vector2i(3,4)]
			"float_coord":q.resource_priority.staged_crystal_pair=[Vector2(NORTH),SOUTH]
			"missing_ledger":q.staged_seams.erase(SOUTH)
			"extra_ledger":q.staged_seams[Vector2i(3,4)]=4
			"wrong_material":q.cells[SOUTH]="ore"
			"fifth":q.staged_seams[SOUTH]=5
			"negative":q.staged_seams[NORTH]=-1
			"float":q.staged_seams[NORTH]=3.0
			"hidden_used":q.staged_seams[SOUTH]=3;q.revealed.erase(SOUTH)
			"zero_but_wall":q.staged_seams[NORTH]=0
			"without_marker":q.resource_priority.erase("staged_crystal_pair")
			"wrong_mission":x.mission_id="m18"
			"single_marker":q.resource_priority["staged_crystal_cell"]=Vector2i(12,7)
			"bad_wave":q.stock_lava_ambushes[0].threshold=9
			"bad_den":q.stock_lava_ambushes[1].den=Vector2i(17,9)
			"bad_warning":q.stock_lava_ambushes[1].warning=0.
			"bad_tempo":q.work_tempo=Sim.PcTempo.STANDARD
			"bad_air":q.oxygen_remaining=201.
			"reintroduced_host":q.cells[REMOVED[0]]="crystal"
		assert(not ok(x),flaw)
	# Fully unworked hidden seam is valid; direct sim order cannot queue it
	# or generate minerals. No actual mission fog is modified.
	var hidden:=fresh.duplicate(true);hidden.state.revealed.erase(SOUTH);assert(ok(hidden))
	var h=Sim.new();assert(Save.restore(h,hidden));h.action_at(SOUTH,"dig")
	for k in 800:h.advance(Sim.STEP)
	assert(not h.queued.has(SOUTH) and h.staged_seam_remaining(SOUTH)==4)
	print("CRYSTAL62_SCHEMA_BALANCE_OK total53/west25, 23 invalid marker variants, old singleton and hidden untouched")
	if s.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
	assert(not s.auto_collect and s.revealed.has(NORTH) and s.revealed.has(SOUTH))
	var initial:int=total(s,"crystal");var ore:int=total(s,"ore");var bank:int=s.crystals
	var yields:Dictionary={NORTH:[],SOUTH:[]}
	s.staged_seam_yielded.connect(func(c,at,left):if yields.has(c):yields[c].append([at,left]))
	for c in [NORTH,SOUTH]:s.action_at(c,"dig")
	assert(wait(s,func():return active(s,NORTH)>=0 and active(s,SOUTH)>=0))
	var n:=active(s,NORTH);var m:=active(s,SOUTH);assert(n!=m)
	assert(s._dig_duration(s.workers[n])/Sim.PcTempo.CLOCK_RATE==10. and s._dig_duration(s.workers[m])/Sim.PcTempo.CLOCK_RATE==10.)
	assert(wait(s,func():return s.staged_seam_remaining(NORTH)<=2 and s.staged_seam_remaining(SOUTH)<=2))
	# Both independent partial jobs are cold-saved with their same owners.
	var real:=Save.capture("m17",s);assert(ok(real))
	var nw:Dictionary=real.state.workers[n];var sw:Dictionary=real.state.workers[m]
	var nr:int=s.staged_seam_remaining(NORTH);var sr:int=s.staged_seam_remaining(SOUTH)
	assert(nr>0 and sr>0 and total(s,"crystal")==initial+8-nr-sr and total(s,"ore")==ore and s.crystals==bank)
	for flaw in ["copy_claim_north","copy_claim_south","chained_target","hidden_contact","wrong_face","cross_cargo","double_ledger","no_claim"]:
		var x:=real.duplicate(true);var q:Dictionary=x.state
		var w:Dictionary=q.workers[n];var v:Dictionary=q.workers[m]
		match flaw:
			"copy_claim_north":q.workers[m]=w.duplicate(true)
			"copy_claim_south":q.workers[n]=v.duplicate(true)
			"chained_target":w.target=SOUTH
			"hidden_contact":q.revealed.erase(w.cell)
			"wrong_face":w.cell=v.cell;w.pos=v.pos
			"cross_cargo":v.cargo="crystal";v.cargo_units=["crystal"]
			"double_ledger":q.assisted_drill_work[NORTH]=0.1
			"no_claim":q.queued.erase(SOUTH)
		assert(not ok(x),flaw)
	var filename:="user://m17_crystal_pair_schema.rrs"
	assert(Save.write_slot("m17",s,filename)==OK)
	var restored=Sim.new();assert(Save.restore(restored,Save.read_slot(filename)))
	assert(restored.workers[n]==nw and restored.workers[m]==sw and restored.staged_seam_remaining(NORTH)==nr and restored.staged_seam_remaining(SOUTH)==sr)
	var future:Dictionary={NORTH:[],SOUTH:[]};restored.staged_seam_yielded.connect(func(c,at,left):if future.has(c):future[c].append([at,left]))
	# Cancel just north (legitimate general job stop), south continues its own
	# exact cycle. North retains its earned drops and can be re-ordered.
	restored.action_at(NORTH,"dig");assert(not restored.queued.has(NORTH) and restored.queued.has(SOUTH))
	assert(wait(restored,func():return restored.staged_seam_remaining(SOUTH)<sr))
	assert(restored.staged_seam_remaining(NORTH)==nr and future[NORTH].is_empty() and ok(Save.capture("m17",restored)))
	restored.action_at(NORTH,"dig")
	assert(wait(restored,func():return restored.staged_seam_remaining(NORTH)==0 and restored.staged_seam_remaining(SOUTH)==0))
	for c in [NORTH,SOUTH]:
		var all:Array=yields[c]+future[c];assert(all.map(func(a):return a[1])==[3,2,1,0])
		for a in all:assert(Vector2i(a[0]).distance_squared_to(c)==1)
		assert(restored.cells[c]=="rubble")
	assert(total(restored,"crystal")==initial+8 and total(restored,"ore")==ore and restored.crystals==bank and restored.monsters.is_empty() and ok(Save.capture("m17",restored)))
	# Both depleted zero records remain valid even after ordinary clearance.
	for c in [NORTH,SOUTH]:restored.action_at(c,"dig")
	assert(wait(restored,func():return restored.cells[NORTH]=="floor" and restored.cells[SOUTH]=="floor"))
	assert(ok(Save.capture("m17",restored)))
	restored.action_at(REMOVED[0],"dig")
	assert(wait(restored,func():return restored.cells[REMOVED[0]] in ["floor","rubble"]))
	assert(total(restored,"crystal")==initial+8 and ok(Save.capture("m17",restored)))
	print("CRYSTAL62_ACTUAL_PAIR_OK two independent jobs cold, cancellation isolated, four each, 8 forged claims rejected, no premature stock wave")
	quit()
