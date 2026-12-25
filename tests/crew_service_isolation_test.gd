extends SceneTree
const Crew=preload("res://game/campaign_crew.gd")
const Sim=preload("res://game/mine_sim.gd")
const Mission=preload("res://missions/campaign.gd")
const Save=preload("res://game/mission_save.gd")
func _initialize():
	var c=Crew.new();var s=Sim.new();s.load_mission(Mission.mission("m05"))
	c.begin("m05")
	var population=s.workers.size()
	# Seed *sim* with a scenario-only pilot, not a curriculum event.
	s.workers[1]["pilot"]=true
	s.workers[0]["engineer"]=true
	assert(not c.settle(s.workers) and c.roster.is_empty())
	for j in Crew.ROLES.size():
		var ix:=0 if j%2==0 else 1
		var role:String=Crew.ROLES[j];s.workers[ix][role]=true;c.taught(ix,role)
	assert(c.settle(s.workers) and c.roster=={"m05:0":21,"m05:1":42})
	assert(not c.settle(s.workers))
	var fresh=Crew.new();fresh.load_profile(c.profile());fresh.begin("m13")
	var first={"state":"idle"};var second={"state":"idle"};var third={"state":"idle"}
	assert(fresh.dispatch(5,first)=="m05:0" and fresh.dispatch(5,first)=="")
	assert(fresh.dispatch(6,second)=="m05:1" and fresh.dispatch(7,third)=="")
	assert(first.get("driver",false) and first.get("geologist",false) and first.get("sailor",false) and not first.has("engineer"))
	assert(second.has("engineer") and second.has("pilot") and second.has("explosives_expert") and not second.has("driver"))
	# Promote one of the returned individuals through a new course; now he must arrive first.
	second["driver"]=true;fresh.taught(6,"driver")
	var fake:Array=[];for i in 7:fake.append({"state":"idle"})
	fake[5]=first;fake[6]=second
	assert(fresh.settle(fake));assert(fresh.roster=={"m05:0":21,"m05:1":43})
	fresh.begin("m05");assert(fresh.dispatch(0,s.workers[0])=="m05:1")
	var before=fresh.checkpoint();assert(Crew.valid_checkpoint(before,s.workers))
	var invalid=before.duplicate(true);invalid.assigned[1]=invalid.assigned[0];assert(not Crew.valid_checkpoint(invalid,s.workers))
	var unknown=before.duplicate();unknown["other"]=1;assert(not Crew.valid_checkpoint(unknown,s.workers))
	var other=Crew.new();other.begin("m01");other.taught(0,"driver")
	other.resume("m05",before,s.workers);assert(other.archived and other.checkpoint()=={"archived":true})
	assert(other.dispatch(1,s.workers[1])=="" and not other.taught(0,"driver") and not other.settle(s.workers) and other.roster.is_empty())
	# Observe the simulation's actual two distinct evacuation paths.
	s.shield_exit_for_service.connect(func(i:int,voluntary:bool):fresh.evacuation(i,voluntary))
	assert(s.request_evacuate_worker(0) and s.worker_shield(0)==0 and fresh.safe.has(0) and fresh.roster["m05:1"]==43)
	assert(fresh.dispatch(1,s.workers[1])=="m05:0")
	var live=fresh.checkpoint();var saved_workers=s.workers.duplicate(true);assert(Crew.valid_checkpoint(live,saved_workers))
	s._set_worker_shield(s.workers[1],0);s._check_shield_evacuations()
	assert(fresh.roster["m05:0"]==0 and s.workers[1].state=="evacuated")
	fresh.resume("m05",live,saved_workers);assert(fresh.archived)
	var marker=fresh.checkpoint();assert(Crew.valid_checkpoint(marker,saved_workers))
	fresh.resume("m05",marker,saved_workers);assert(fresh.archived and fresh.dispatch(2,{})=="")
	fresh.begin("m04");assert(fresh.dispatch(0,{})=="m05:1" and fresh.dispatch(1,{})=="")
	fresh.begin("t05");assert(fresh.dispatch(0,{})=="" and not fresh.taught(0,"pilot") and not fresh.settle(s.workers));assert(fresh.checkpoint().is_empty())
	# A malformed persistent roster never imports skill flags, identity or a partial record.
	var damaged=fresh.profile();damaged.roster["unexpected"]=-1
	var clean=Crew.new();clean.load_profile(damaged);assert(clean.roster.is_empty() and clean.owner=="")
	print("CREW_ISOLATION_OK 6 earned roles; stable priority/IDs, first & second arrivals, shield loss vs voluntary rescue, no old-slot resurrection or profile crossover; starter/practice ignored")
	# The capacity level is numeric, unlike the independent role bits.
	var belt=Crew.new();belt.begin("m03")
	var learner:Dictionary={"state":"idle","belt_level":2,"driver":true}
	assert(belt.taught_belt(0,1))
	assert(not belt.taught_belt(0,2) and not belt.taught(0,"driver"))
	assert(belt.earned[0]==129 and Crew.belt_level(belt.earned[0])==2)
	var belt_slot:Dictionary=belt.checkpoint()
	assert(Crew.valid_checkpoint(belt_slot,[learner]))
	assert(not Crew.valid_checkpoint(belt_slot,[{"state":"idle","belt_level":1,"driver":true}]))
	assert(belt.settle([learner]) and belt.roster["m03:0"]==129)
	var returned=Crew.new();returned.load_profile(belt.profile());returned.begin("m05")
	var legacy:Dictionary={"state":"idle"}
	assert(returned.dispatch(0,legacy)=="m03:0" and legacy.driver and not legacy.has("belt_level"))
	assert(not returned.settle([legacy]) and returned.roster["m03:0"]==129)
	returned.begin("m04")
	var actual:Dictionary={"state":"idle","belt_level":0}
	assert(returned.dispatch(0,actual)=="m03:0" and actual.driver and actual.belt_level==2)
	actual.belt_level=3
	returned.taught_belt(0,3)
	assert(returned.settle([actual]) and returned.roster["m03:0"]==193)
	returned.begin("t11")
	assert(not returned.taught_belt(0,2) and returned.checkpoint().is_empty())
	var only=Crew.new();only.begin("m01");only.taught_belt(0,1)
	assert(only.settle([{"state":"idle","belt_level":1}]))
	only.begin("m09");assert(only.dispatch(0,{"state":"idle"})=="")
	only.begin("m02")
	var future:Dictionary={"state":"idle","belt_level":0}
	assert(only.dispatch(0,future)=="m01:0" and future.belt_level==1)
	print("CREW_BELT_COMPATIBILITY_OK numeric max merge, preserved old role bits, no belt injected into legacy worker, practice ignored")
	quit()
