extends SceneTree
# Current authored M02 actual mineral route and strict schema. Synthetic
# negatives mutate detached snapshots only, never the active mine.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Sim=preload("res://game/mine_sim.gd")
const Save=preload("res://game/mission_save.gd")
const SEAM:=Vector2i(12,7)
const OTHER:=Vector2i(8,4)
var g
func _initialize():call_deferred("go")
func ok(data:Dictionary)->bool:return not Save._prepare(data).is_empty()
func wait(s,condition:Callable,max_ticks:=3000)->bool:
	for k in max_ticks:
		if condition.call():return true
		s.advance(Sim.STEP)
		if s==g.sim and k%5==0:g._update_fog()
	return condition.call()
func pile_total(s,kind:String)->int:
	var count:=0
	for p in s.piles.values():count+=int(p.get(kind,0))
	return count
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false);g.completed=Campaign.PLAYABLE.keys()
	g.menu.mission_selected.emit("m02");g.set_process(false);g._process(0.)
	var s=g.sim
	var fresh:=Save.capture("m02",s)
	assert(s.staged_seams=={SEAM:4} and s.staged_seam_material(SEAM)=="crystal" and ok(fresh))
	# Previous M02 had this same ordinary C with no yield ledger.
	var old:=fresh.duplicate(true);old.state.resource_priority.erase("staged_crystal_cell");old.state.staged_seams.erase(SEAM);assert(ok(old))
	var previous=Sim.new();assert(Save.restore(previous,old) and previous.staged_seam_remaining(SEAM)==0 and previous.staged_seam_material(SEAM)=="")
	for flaw in ["wrong_type","wrong_mission","wrong_coordinate","missing_ledger","wrong_material","fifth","negative","float","extra_ore","zero_but_wall","without_marker","bad_profile","bad_goal","hidden_used"]:
		var x:=fresh.duplicate(true);var q:Dictionary=x.state
		match flaw:
			"wrong_type":q.resource_priority.staged_crystal_cell=true
			"wrong_mission":x.mission_id="m03"
			"wrong_coordinate":q.resource_priority.staged_crystal_cell=OTHER
			"missing_ledger":q.staged_seams.erase(SEAM)
			"wrong_material":q.cells[SEAM]="ore"
			"fifth":q.staged_seams[SEAM]=5
			"negative":q.staged_seams[SEAM]=-1
			"float":q.staged_seams[SEAM]=3.0
			"extra_ore":q.staged_seams[Vector2i(3,1)]=4
			"zero_but_wall":q.staged_seams[SEAM]=0
			"without_marker":q.resource_priority.erase("staged_crystal_cell")
			"bad_profile":q.work_tempo=Sim.PcTempo.LEGACY
			"bad_goal":q.goal=99
			"hidden_used":q.staged_seams[SEAM]=3;q.revealed.erase(SEAM)
		assert(not ok(x),flaw)
	# A full, untouched seam does not magically require prior discovery.
	var hidden:=fresh.duplicate(true);hidden.state.revealed.erase(SEAM);assert(ok(hidden))
	var h=Sim.new();assert(Save.restore(h,hidden));h.action_at(SEAM,"dig")
	for k in 800:h.advance(Sim.STEP)
	assert(not h.queued.has(SEAM) and h.staged_seam_remaining(SEAM)==4 and h.cells[SEAM]=="crystal" and pile_total(h,"crystal")==pile_total(s,"crystal"))
	print("CRYSTAL61_SCHEMA_FRESH_OK fourteen malformed rejected; historical singleton and hidden unmined accepted")
	if s.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
	assert(not s.auto_collect and s.revealed.has(SEAM))
	var start_crystals:int=pile_total(s,"crystal");var start_ore:int=pile_total(s,"ore");var bank:int=s.crystals
	var yields:Array=[]
	s.staged_seam_yielded.connect(func(c,at,left):if c==SEAM:yields.append([at,left]))
	s.action_at(SEAM,"dig")
	assert(wait(s,func():return s.staged_seam_remaining(SEAM)==2))
	assert(s.cells[SEAM]=="crystal" and pile_total(s,"crystal")==start_crystals+2 and pile_total(s,"ore")==start_ore and s.crystals==bank)
	assert(yields.size()==2 and yields[0][0].distance_squared_to(SEAM)==1 and yields[0][1]==3 and yields[1][1]==2 and yields[0][0]==yields[1][0])
	var ix:int=s.workers.find_custom(func(w):return w.target==SEAM and w.state=="digging")
	assert(ix>=0 and wait(s,func():return s.workers[ix].progress>.15,80))
	var actual:=Save.capture("m02",s);assert(ok(actual))
	var worker:Dictionary=actual.state.workers[ix];var leg:Vector2i=worker.cell
	assert(worker.path.is_empty() and worker.cell.distance_squared_to(SEAM)==1)
	for flaw in ["hidden_face","hidden_seam","remote","solid_contact","carrying","driver","unclaimed","no_drill","extra_progress","stolen_claim"]:
		var x:=actual.duplicate(true);var q:Dictionary=x.state;var w:Dictionary=q.workers[ix]
		match flaw:
			"hidden_face":q.revealed.erase(leg)
			"hidden_seam":q.revealed.erase(SEAM)
			"remote":w.cell=q.base;w.pos=Vector2(q.base)
			"solid_contact":q.cells[leg]="solid"
			"carrying":w.cargo="crystal";w.cargo_units=["crystal"]
			"driver":w.vehicle="small_digger"
			"unclaimed":q.queued.erase(SEAM)
			"no_drill":w.tools.erase("drill")
			"extra_progress":w.progress=1.0
			"stolen_claim":q.workers[(ix+1)%q.workers.size()]=w.duplicate(true)
		assert(not ok(x),flaw)
	var filename:="user://m02_crystal_seam_schema.rrs"
	assert(Save.write_slot("m02",s,filename)==OK)
	var saved:=Save.read_slot(filename);assert(saved.state.workers[ix]==worker and saved.state.staged_seams[SEAM]==2)
	var resumed=Sim.new();assert(Save.restore(resumed,saved))
	assert(resumed.workers[ix]==worker and resumed.staged_seam_remaining(SEAM)==2 and pile_total(resumed,"crystal")==start_crystals+2)
	var later:Array=[];resumed.staged_seam_yielded.connect(func(c,at,left):if c==SEAM:later.append([at,left]))
	assert(wait(resumed,func():return resumed.staged_seam_remaining(SEAM)==0))
	assert(later==[[leg,1],[leg,0]] and resumed.cells[SEAM]=="rubble" and not resumed.queued.has(SEAM))
	assert(pile_total(resumed,"crystal")==start_crystals+4 and pile_total(resumed,"ore")==start_ore and resumed.crystals==bank)
	assert(ok(Save.capture("m02",resumed)) and resumed.staged_seam_material(SEAM)=="crystal")
	# Clear the depleted tile via ordinary actual shovel cycle, then prove
	# that a subsequent legal occupied floor is not excluded by seam history.
	resumed.action_at(SEAM,"dig")
	assert(wait(resumed,func():return resumed.cells[SEAM]=="floor"))
	var cleared:=Save.capture("m02",resumed);assert(ok(cleared) and cleared.state.staged_seams[SEAM]==0)
	# There need not be an externally recognizable difference between a
	# historical exhausted ore ledger and the new exhausted crystal ledger.
	var historic_zero:=cleared.duplicate(true);historic_zero.state.resource_priority.erase("staged_crystal_cell");assert(ok(historic_zero))
	print("CRYSTAL61_REAL_COLD_OK 2+2 actual crystal drops, ten invalid claims rejected; empty floor remains valid")
	g.menu.mission_selected.emit("m18");g.set_process(false);g._process(0.)
	var ores:=Save.capture("m18",g.sim);assert(ok(ores) and g.sim.staged_seam_material(Vector2i(1,3))=="ore")
	var fake:=ores.duplicate(true);fake.state.cells[Vector2i(1,3)]="crystal";assert(not ok(fake))
	print("CRYSTAL61_OLD_ORE_OK authentic M18 ore ledger and wrong-material rejection");quit()
