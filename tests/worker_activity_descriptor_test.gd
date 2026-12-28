extends SceneTree
## Controlled state-record fixture: no simulated work or saved state is
## fabricated. Native M06/M16 tests independently exercise real jobs.
const Activity=preload("res://game/worker_activity.gd")
const Sim=preload("res://game/mine_sim.gd")
const Save=preload("res://game/mission_save.gd")
const Campaign=preload("res://missions/campaign.gd")
var failures:Array=[]
func expect(s,w:Dictionary,text:String)->void:
	var actual:=Activity.describe(s,w,-1)
	if actual!=text:failures.append([w.state,text,actual])
func _initialize()->void:
	var s=Sim.new()
	s.load_mission(Campaign.mission("m06"))
	s.fog_enabled=true
	# The actual opening is known only around the starter. A copy of a
	# worker record is used for labels; never assign it into the sim.
	var original:=Save.capture("m06",s)
	var w:Dictionary=s.workers[0].duplicate(true)
	w.path=[]
	w.state="training_engineer"
	expect(s,w,"Идёт учиться ремонту")
	w.state="reinforcing";expect(s,w,"Идёт укреплять")
	w.state="patching_erosion";expect(s,w,"Идёт на ремонт")
	w.state="cargo_waiting";w.cargo="ore";expect(s,w,"Ждёт с грузом")
	w.state="refinery_processing";expect(s,w,"Идёт к переработчику")
	w.state="recharging";expect(s,w,"Идёт к жиле")
	w.state="boarding_parked";w.path=[Vector2i(2,3)];expect(s,w,"Идёт на посадку")
	w.state="recovery_return";expect(s,w,"Возвращает технику")
	w.state="fetching_tool";w.tool_pending="shovel";w.personal_rubble_target=Vector2i(9,2)
	expect(s,w,"Идёт за лопатой")
	w.state="digging";w.target=Vector2i(9,2);w.path=[];expect(s,w,"Работает")
	w.state="idle";w.cargo="";w.path=[];expect(s,w,"Свободен")
	w.stun=1.;expect(s,w,"Оглушён")
	if Activity.command_hint(s,w,-1)!="":failures.append(["stun false command"])
	w.stun=0.;w.state="training_driver"
	if Activity.command_hint(s,w,-1)!="":failures.append(["busy false command"])
	w.state="unrecognized_test_state";expect(s,w,"Занят")
	if Activity.command_hint(s,w,-1)!="":failures.append(["unknown false command"])
	# Read real hold/exhaustion/guard and task descriptions on genuine
	# current worker dictionaries; ensure the complete saved state stays
	# byte-equivalent and no temporary held-unit metadata is generated.
	for i in s.workers.size():
		Activity.describe(s,s.workers[i],i)
		Activity.command_hint(s,s.workers[i],i)
	if Save.capture("m06",s)!=original or s.is_selected_driller_held(0) or s.is_classic_worker_held(0):
		failures.append(["read-only snapshot changed"])
	# Controlled real pickup/hold, not an invented cargo state.
	var loaded=Sim.new()
	loaded.load_mission({"rows":["SSSSSSSSS","SB.....WS","S.......S","SSSSSSSSS"],"goal":99,"collect_piles":true,"initial_piles":[{"cell":Vector2i(5,2),"crystal":1}]})
	for i in 500:
		if loaded.workers[0].state=="hauling":break
		loaded.advance(1./30.)
	if loaded.workers[0].state!="hauling" or not loaded.hold_classic_worker(0):
		failures.append(["actual loaded hold required"])
	else:
		var record:Dictionary=loaded.workers[0]
		var before:=Save.capture("activity-hold-fixture",loaded)
		if Activity.describe(loaded,record,0)!="Выбран · ждёт приказа" or Activity.command_hint(loaded,record,0)!="ПКМ — продолжить доставку, не менять путь." or not loaded.is_classic_worker_held(0) or Save.capture("activity-hold-fixture",loaded)!=before:
			failures.append(["classic loaded hold falsely promises route"])
	var intake=Sim.new()
	intake.load_mission({"rows":["SSSSSSSSS","SB....W.S","S.......S","SSSSSSSSS"],"goal":99,"collect_piles":true,"field_crystal_intake":true,"initial_structures":[{"cell":Vector2i(2,1),"kind":"power_station"}],"initial_piles":[{"cell":Vector2i(5,1),"crystal":1}]})
	for i in 500:
		if intake.workers[0].state=="hauling":break
		intake.advance(1./30.)
	var carrier:Dictionary=intake.workers[0]
	if carrier.state!="hauling" or carrier.path.is_empty() or carrier.path.back()!=Vector2i(2,1):
		failures.append(["actual intake route required"])
	else:
		var before:=Save.capture("activity-intake-fixture",intake)
		if Activity.describe(intake,carrier,0)!="Несёт к станции" or Save.capture("activity-intake-fixture",intake)!=before:failures.append(["actual plant receipt mislabeled"])
	if not failures.is_empty():
		printerr("WORKER_ACTIVITY_FIXTURE_FAIL ",failures);quit(1);return
	print("WORKER_ACTIVITY_FIXTURE_OK actual state-record labels, hidden target withheld, busy/stunned fallback, no state or hold mutation")
	quit(0)
