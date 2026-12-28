extends SceneTree
const Sim=preload("res://game/mine_sim.gd")
const Crew=preload("res://game/campaign_crew.gd")
const Save=preload("res://game/mission_save.gd")
const Campaign=preload("res://missions/campaign.gd")
const CEILING:=Vector2i(6,7)
const SOURCE:=Vector2i(6,6)
const FALL:=Vector2i(5,6)
const EXPOSED:=Vector2i(5,7)
const OLD:="res://tests/fixtures/pre_hold_up_quota_m05_v31.rrs"

func fresh()->Variant:
	var s=Sim.new();s.load_mission(Campaign.mission("m05"));s.fog_enabled=true
	# Controlled simulation fixture, no fabricated damage: reveal the actual
	# initial connected dry gallery and its rim exactly as an initial flood.
	var queue:Array=[s.base];var visited:Dictionary={s.base:true}
	var j:=0
	while j<queue.size():
		var p:Vector2i=queue[j];j+=1;s.revealed[p]=true
		for d:Vector2i in Sim.DIRECTIONS:
			var n:=p+d
			if not s.cells.has(n) or visited.has(n):continue
			visited[n]=true;s.revealed[n]=true
			if s.cells[n] in ["floor","rubble","base"]:queue.append(n)
	assert(s.revealed.has(CEILING) and s.revealed.has(SOURCE) and s.resource_priority.get("natural_shield_falls")==true)
	return s

func until_tick(s,to:int)->void:
	assert(s.elapsed_ticks<=to)
	while s.elapsed_ticks<to:
		s.advance(1./30.)
		assert(not s.failed and not s.finished)

func exercise_quota(s,exits:Array)->void:
	assert(s.worker_shield(0)==100 and s.active_worker_count()==3)
	s.request_move(0,CEILING);assert(s.workers[0].target==CEILING)
	until_tick(s,209)
	assert(s.workers[0].cell==CEILING and s.worker_shield(0)==100 and exits.is_empty())
	until_tick(s,210)
	assert(s.worker_shield(0)==75 and s.workers[0].cell==CEILING and s.ceiling_hazards[CEILING].done and exits.is_empty())
	until_tick(s,235);s.request_move(0,EXPOSED);assert(s.workers[0].target==EXPOSED)
	until_tick(s,359);assert(s.workers[0].cell==EXPOSED and s.worker_shield(0)==75)
	until_tick(s,360);assert(s.worker_shield(0)==50 and s.collapse_sources[SOURCE].bursts==2 and exits.is_empty())
	until_tick(s,629);assert(s.worker_shield(0)==50)
	until_tick(s,630);assert(s.worker_shield(0)==25 and s.collapse_sources[SOURCE].bursts==1 and exits.is_empty())
	until_tick(s,899);assert(s.worker_shield(0)==25)
	until_tick(s,900)
	assert(s.worker_shield(0)==0 and s.workers[0].state=="evacuated" and s.collapse_sources[SOURCE].bursts==0 and exits==[[0,false]])
	assert(s.active_worker_count()==2 and not s.failed)
	for i in range(1,s.workers.size()):assert(s.worker_shield(i)==100)

func earned_roster()->Variant:
	var education=Sim.new()
	education.load_mission({"rows":["B.W.W.","......","......"],"goal":99,"ore":10,"crystals":4})
	education.action_at(Vector2i(0,1),"power_station");education.action_at(Vector2i(1,1),"support_station")
	assert(education.structures[Vector2i(1,1)].powered)
	var c=Crew.new();c.begin("m06")
	var watch:=func(i,role):c.taught(i,role)
	education.course_completed.connect(watch)
	for i in 2:
		assert(education.request_personal_course(i,"driver"))
		education.advance(10.)
		assert(education.workers[i].state=="idle" and education.workers[i].driver and c.earned.get(i)==1)
		var name:String="ТестА" if i==0 else "ТестБ"
		c.rename_worker(i,name,education.workers[i]);assert(c.name_edits[i].text==name)
	education.course_completed.disconnect(watch)
	assert(c.settle(education.workers) and c.roster=={"m06:0":1,"m06:1":1})
	assert(c.name_of("m06:0")=="ТестА" and c.name_of("m06:1")=="ТестБ")
	return c

func _initialize()->void:
	# Not a real M05 veteran: this isolated crew ledger demonstrates what
	# the real forced/voluntary signal does to an independently earned profile.
	var s=fresh();var c=earned_roster();c.begin("m05")
	assert(c.dispatch(0,s.workers[0])=="m06:0" and c.dispatch(1,s.workers[1])=="m06:1")
	var exits:Array=[]
	var service_watch:=func(i,deliberate):exits.append([i,deliberate]);c.evacuation(i,deliberate)
	s.shield_exit_for_service.connect(service_watch)
	exercise_quota(s,exits)
	assert(c.roster["m06:0"]==0 and c.name_of("m06:0")=="" and c.roster["m06:1"]==1 and not c.safe.has(0))
	assert(s.request_evacuate_worker(1))
	assert(exits==[[0,false],[1,true]] and s.workers[1].state=="evacuated" and c.roster["m06:1"]==1 and c.safe.has(1))
	assert(c.name_of("m06:1")=="ТестБ" and c.next_available(false)=="")
	s.shield_exit_for_service.disconnect(service_watch)
	var later=Crew.new();later.load_profile(c.profile());later.begin("m13")
	assert(later.dispatch(5,{"state":"idle"})=="m06:1" and later.dispatch(6,{"state":"idle"})=="")
	print("M05_CONTROLLED_ROSTER_REAL_FALL_OK trained two real drivers, shield natural 100/75/50/25/0, forced veteran removed, deliberate retained; not a native M05 veteran")

	# Separate authentic authored starting roster (no invented returning
	# personnel): save and schema tests use the actual M05 state, no fake health.
	s=fresh();var original:=Save.capture("m05",s);assert(not Save._prepare(original).is_empty())
	for issue in ["false","num","missing_periodic","wrong_target","wrong_interval","wrong_bursts","wrong_damage","missing_ceiling","wrong_warning","other_mission"]:
		var bad:=original.duplicate(true)
		match issue:
			"false":bad.state.resource_priority.natural_shield_falls=false
			"num":bad.state.resource_priority.natural_shield_falls=1
			"missing_periodic":bad.state.collapse_sources.clear()
			"wrong_target":bad.state.collapse_sources[SOURCE].target=EXPOSED
			"wrong_interval":bad.state.collapse_sources[SOURCE].interval=8.
			"wrong_bursts":bad.state.collapse_sources[SOURCE].bursts=4
			"wrong_damage":bad.state.ceiling_hazards[CEILING].damage=24
			"missing_ceiling":bad.state.ceiling_hazards.clear()
			"wrong_warning":bad.state.ceiling_hazards[CEILING].warning_seconds=3.
			"other_mission":bad.mission_id="m06"
		assert(Save._prepare(bad).is_empty(),issue)
	s.request_move(0,CEILING);assert(s.workers[0].target==CEILING);until_tick(s,210);assert(s.worker_shield(0)==75)
	until_tick(s,235);s.request_move(0,EXPOSED);assert(s.workers[0].target==EXPOSED);until_tick(s,360);assert(s.worker_shield(0)==50)
	var path:="user://m05_natural_shield_contract.rrs";assert(Save.write_slot("m05",s,path)==OK)
	var cold=Sim.new();assert(Save.restore(cold,Save.read_slot(path)) and cold.worker_shield(0)==50 and cold.elapsed_ticks==360)
	until_tick(cold,630);assert(cold.worker_shield(0)==25);until_tick(cold,900);assert(cold.worker_shield(0)==0 and cold.workers[0].state=="evacuated")
	assert(Save.delete_slot(path)==OK)

	var historic:=Save.read_slot(OLD);assert(not historic.is_empty() and not historic.state.resource_priority.has("natural_shield_falls"))
	var old=Sim.new();assert(Save.restore(old,historic) and not old.resource_priority.has("natural_shield_falls"))
	var old_roundtrip:=Save.capture("m05",old);assert(not old_roundtrip.state.resource_priority.has("natural_shield_falls") and not Save._prepare(old_roundtrip).is_empty())
	print("M05_SHIELD_NATURAL_SAVE_SCHEMA_OK old actual F5 unchanged, malformed exact hazard rejected, cold actual 50/25/0")

	two_busy_exceptions()
	quit()

func two_busy_exceptions()->void:
	# Explicit controlled busy/cargo counterexamples. Movement is real, the
	# one controlled task/cargo is injected only immediately before the actual
	# natural hazard tick; no worker health or hazard countdown is edited.
	var s=fresh()
	s.request_move(0,EXPOSED);s.request_move(1,EXPOSED);assert(s.workers[0].target==EXPOSED and s.workers[1].target==EXPOSED)
	until_tick(s,359)
	var w:Dictionary=s.workers[0];var b:Dictionary=s.workers[1]
	assert(w.cell==EXPOSED and b.cell==EXPOSED and s.worker_shield(0)==100 and s.worker_shield(1)==100)
	w.state="hauling";w.cargo="crystal";w.cargo_units=["crystal"];w.path=[Vector2i(4,7),Vector2i(3,7),Vector2i(2,7),s.base]
	b.state="reinforcing";b.target=SOURCE;b.progress=0.;b.path=[]
	var bank:int=s.crystals;var mined:int=s.delivered_crystals
	until_tick(s,360)
	assert(s.worker_shield(0)==100 and w.state=="hauling" and w.cargo=="crystal" and w.cargo_units==["crystal"] and not w.path.is_empty())
	assert(s.worker_shield(1)==100 and b.state=="reinforcing" and b.target==SOURCE)
	assert(s.crystals==bank and s.delivered_crystals==mined and not s.piles.has(EXPOSED))
	print("M05_SHIELD_BUSY_CARGO_NEGATIVE_OK controlled committed hauling/reinforcing unaffected in actual natural fall; no health edit, dropped cargo, order loss or credit")
