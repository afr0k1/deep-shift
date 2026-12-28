extends SceneTree
const Simulation=preload("res://game/mine_sim.gd")
const Campaign=preload("res://missions/campaign.gd")
const Game=preload("res://game/main.tscn")
var ui
const Save=preload("res://game/mission_save.gd")
const A:=Vector2i(4,3)
const B:=Vector2i(7,3)
const ISOLATED:=Vector2i(10,3)
const REAL_M03:=Vector2i(6,3)
const TEST_SLOT:="user://personal_wall_retarget_unit.rrs"

# Intentionally authored miniature topology for the unreachable branch;
# NOT the retail map or an actual M01/M03 campaign recording. Column 9
# is an unbroken solid barrier; A/B share the left cavern, ISOLATED has
# visible dry faces but belongs to a separate, inaccessible chamber.
const FIXTURE={"rows":["SSSSSSSSSSSSS","S........S..S","S.W......S..S","S.B.#..#.S#.S","S.W......S..S","S..W.....S..S","SSSSSSSSSSSSS"],"goal":99,"stored_crystal_goal":true,"collect_piles":true,"strict_tools":true,"starting_tools":["drill"],"selection_hold":true,"personal_wall_order":true,"work_tempo":Simulation.PcTempo.STANDARD,"fog":false,"allowed_modes":["dig","collect"]}

func _initialize():call_deferred("go")
func fixture(personal:bool=true,with_drill:bool=true):
	var sim=Simulation.new();var data:Dictionary=FIXTURE.duplicate(true)
	data["personal_wall_order"]=personal;data["starting_tools"]=["drill"] if with_drill else ["shovel"]
	sim.load_mission(data);return sim
func step(s):s.advance(Simulation.STEP)
func watch(s,check:Callable,max_ticks:int=500)->bool:
	for tick in max_ticks:
		if check.call():return true
		step(s)
	return check.call()
func endpoint(w:Dictionary)->Vector2i:return w.cell if w.path.is_empty() else w.path.back()
func actual(id:String):
	# Use the genuine mission entry for M01 fog initialization and profile
	# flags. The custom topology above uses only the simulation API.
	ui.menu.mission_selected.emit(id);ui.set_process(false);ui._process(0.);return ui.sim
func save_ok(data:Dictionary)->bool:return not Save._prepare(data).is_empty()

func go():
	var s=fixture()
	assert(s.workers.size()==3 and s.cells[A]=="wall" and s.cells[B]=="wall" and s.cells[ISOLATED]=="wall")
	assert(s._route(s.workers[0].cell,A,true)!=null and s._route(s.workers[0].cell,B,true)!=null and s._route(s.workers[0].cell,ISOLATED,true)==null)
	assert(s.cells[ISOLATED+Vector2i.UP]=="floor" and s.cells[ISOLATED+Vector2i.DOWN]=="floor")
	assert(s.request_personal_wall(0,A))
	var w:Dictionary=s.workers[0]
	assert(w.state=="moving" and w.target==A and endpoint(w).distance_squared_to(A)==1)
	var before_walk:=w.duplicate(true)
	assert(not s.request_personal_wall(0,B) and w==before_walk and not s.queued.has(B))
	assert(watch(s,func():return w.state=="digging" and w.progress>.18))
	assert(s.hold_selected_driller(0))
	var cut:float=w.progress;var pos:Vector2=w.pos
	for n in 9:step(s)
	assert(s.is_selected_driller_held(0) and w.progress==cut and w.pos==pos and s.queued==[A])
	# Selecting one's own held face is #56's existing no-op.
	assert(not s.request_personal_wall(0,A) and s.is_selected_driller_held(0) and w.progress==cut)
	# A genuinely visible but disconnected ordinary wall resumes the exact
	# former task; no new order, no new route and no ledger transfer.
	assert(not s.request_personal_wall(0,ISOLATED))
	assert(not s.is_selected_driller_held(0) and w.state=="digging" and w.target==A and w.progress==cut and w.pos==pos and s.queued==[A] and s.assisted_drill_work.is_empty())
	var increment:float=Simulation.STEP/s._dig_duration(w);step(s)
	assert(is_equal_approx(w.progress,cut+increment) and w.pos==pos)
	print("PERSONAL57_UNREACHABLE_FIXTURE_OK old exact cut ",cut," → ",w.progress," after one genuine tick")

	assert(s.hold_selected_driller(0));cut=w.progress
	# A second physical miner can own B. Do not steal his existing claim.
	assert(s.request_personal_wall(1,B));var other:Dictionary=s.workers[1];var their_order:=other.duplicate(true)
	assert(not s.request_personal_wall(0,B) and s.is_selected_driller_held(0) and w.progress==cut and other==their_order and s.queued.count(B)==1)
	# Global cancellation, then requeue before another dispatch tick. An
	# unclaimed existing queue item must be reserved, not toggled/cancelled.
	s.action_at(B,"dig");assert(not s.queued.has(B) and other.state=="idle")
	s.action_at(B,"dig");assert(s.queued.count(B)==1 and not s.workers.any(func(k):return k.target==B))
	assert(s.request_personal_wall(0,B))
	assert(not s.is_selected_driller_held(0) and w.state=="moving" and w.target==B and endpoint(w).distance_squared_to(B)==1 and w.progress==0. and w.pos==pos and s.queued.count(A)==1 and s.queued.count(B)==1 and s.assisted_drill_work.get(A)==cut)
	assert(s.workers.filter(func(k):return k.target==B).size()==1)
	assert(watch(s,func():return w.state=="digging" and w.target==B and w.progress>0.))
	assert((s.assisted_drill_work.has(A) and s.assisted_drill_work[A]>=cut) or s.cells[A] in ["floor","rubble"])
	assert(watch(s,func():return s.cells[B] in ["floor","rubble"]));assert(s.cells[B]!="wall")
	print("PERSONAL57_RETARGET_FIXTURE_OK other claimant protected; existing unclaimed queue reused; old cut ",cut," preserved and assigned actor reached second dry face")

	var wrong=fixture(true,false);var empty:Dictionary=wrong.workers[0].duplicate(true)
	assert(not wrong.request_personal_wall(0,A) and wrong.workers[0]==empty and wrong.queued.is_empty())
	var v56=fixture(false,true);assert(v56.resource_priority.has("selection_hold") and not v56.resource_priority.has("personal_wall_order"))
	assert(not v56.request_personal_wall(0,A) and v56.queued.is_empty())
	v56.action_at(A,"dig");assert(watch(v56,func():return v56.workers.any(func(k):return k.target==A and k.state=="digging" and k.progress>0.)))
	var old_ix:int=v56.workers.find_custom(func(k):return k.target==A);assert(v56.hold_selected_driller(old_ix))
	assert(not v56.request_personal_wall(old_ix,B) and v56.is_selected_driller_held(old_ix))
	print("PERSONAL57_TOOL_FLAG_FIXTURE_OK no borrowing a drill, no new personal wall action in #56")

	# Actual authored M01/M03 structural validation, without relaxing the
	# save whitelist for the miniature topology above. That custom fixture
	# is deliberately not a legal campaign checkpoint.
	assert(not save_ok(Save.capture("m03",fixture())))
	root.size=Vector2i(1280,720);ui=Game.instantiate();root.add_child(ui);await process_frame;ui.set_process(false);ui.completed=Campaign.PLAYABLE.keys()
	for id in ["m01","m03"]:
		var real=actual(id);var fresh:=Save.capture(id,real)
		assert(fresh.state.resource_priority.get("personal_wall_order",false) and save_ok(fresh),id)
		var older:=fresh.duplicate(true);older.state.resource_priority.erase("personal_wall_order")
		assert(save_ok(older));var before56:=older.duplicate(true);before56.state.resource_priority.erase("selection_hold");assert(save_ok(before56))
		for flaw in ["int","string","false","wrong_id","without_hold","typo","transient_worker","transient_root"]:
			var bad:=fresh.duplicate(true)
			match flaw:
				"int":bad.state.resource_priority.personal_wall_order=1
				"string":bad.state.resource_priority.personal_wall_order="true"
				"false":bad.state.resource_priority.personal_wall_order=false
				"wrong_id":bad.mission_id="m02"
				"without_hold":bad.state.resource_priority.erase("selection_hold")
				"typo":bad.state.resource_priority.erase("personal_wall_order");bad.state.resource_priority["personal_wall_orderr"]=true
				"transient_worker":bad.state.workers[0]["personal_wall_actor"]=0
				"transient_root":bad.state["personal_wall_actor"]=0
			assert(not save_ok(bad),id+" "+flaw)
		var restored=Simulation.new();assert(Save.restore(restored,older));assert(not restored.request_personal_wall(0,A))
	# Genuine M03 has only one authored ordinary wall, so use its actual
	# personal walk/cut for the round-trip rather than masquerading the
	# disconnected fixture as a valid campaign save.
	var real=actual("m03");assert(real.request_personal_wall(2,REAL_M03))
	var chosen:Dictionary=real.workers[2];assert(chosen.target==REAL_M03 and not chosen.path.is_empty() and endpoint(chosen).distance_squared_to(REAL_M03)==1)
	step(real);assert(chosen.state=="moving")
	assert(Save.write_slot("m03",real,TEST_SLOT)==OK)
	var slot=Save.read_slot(TEST_SLOT);assert(slot.mission_id=="m03" and slot.state.workers[2]==chosen)
	var cold=Simulation.new();assert(Save.restore(cold,slot));assert(cold.workers[2]==chosen and not cold.is_selected_driller_held(2))
	assert(watch(cold,func():return cold.workers[2].state=="digging" and cold.workers[2].target==REAL_M03 and cold.workers[2].progress>0.))
	assert(watch(cold,func():return cold.cells[REAL_M03] in ["floor","rubble"]))
	print("PERSONAL57_ACTUAL_M03_SAVE_OK exact chosen actor/path restored through actual serialized slot then drilled; M01/M03 current and #56 historical markers accepted; malformed markers/claims rejected")
	quit()
