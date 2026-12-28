extends SceneTree
# Detached validation mutations: malformed snapshots never enter gameplay.
# The baseline is the physical M17 paid mounted worker from a played slot.
# Separate cardinal-route/part-cut mutations below are schema fixtures only.
const Save=preload("res://game/mission_save.gd")
const Sim=preload("res://game/mine_sim.gd")
const Campaign=preload("res://missions/campaign.gd")
const NORTH:=Vector2i(7,4)
const SOUTH:=Vector2i(7,12)
func _initialize():call_deferred("go")
func ok(data:Dictionary)->bool:return not Save._prepare(data).is_empty()
# Separate genuine combined-purchase milestones. The historical branch
# must retain an unqualified paid shortcut exactly as it existed.
func ownership(slot:Dictionary,mode:String):
	var q:Dictionary=slot.state
	var marked:=is_same(q.resource_priority.get("staged_digger"),true)
	assert(marked==(mode!="legacy_owner"))
	var boarding:=mode=="boarding_owner"
	var i:int=q.workers.find_custom(func(w):return w.boarding_vehicle=="small_digger" if boarding else w.vehicle=="small_digger")
	assert(i>=0)
	var w:Dictionary=q.workers[i]
	if mode=="legacy_owner":
		assert(not w.get("driver",false) and w.vehicle_paid_crystals==1 and w.state=="idle")
		var x:=slot.duplicate(true);x.state.resource_priority["staged_digger"]=true;assert(not ok(x))
	else:
		assert(w.get("driver")==true and ((boarding and w.state=="boarding" and w.boarding_cost==Vector2i(2,1)) or (not boarding and w.vehicle_paid_crystals==1 and w.state=="idle")))
		for flaw in ["unknown_driver","driver_false","driver_int"]:
			var x:=slot.duplicate(true);var v:Dictionary=x.state.workers[i]
			match flaw:
				"unknown_driver":v.erase("driver")
				"driver_false":v.driver=false
				"driver_int":v.driver=1
			assert(not ok(x),flaw)
		if boarding:
			for flaw in ["wrong_ore","wrong_crystal","wrong_pad","fake_state","already_mounted","fake_receipt"]:
				var x:=slot.duplicate(true);var v:Dictionary=x.state.workers[i]
				match flaw:
					"wrong_ore":v.boarding_cost=Vector2i(0,1)
					"wrong_crystal":v.boarding_cost=Vector2i(2,2)
					"wrong_pad":v.boarding_cell=x.state.base
					"fake_state":v.state="idle"
					"already_mounted":v.vehicle="small_digger";v.vehicle_paid_crystals=1
					"fake_receipt":v.vehicle_paid_crystals=1
				assert(not ok(x),flaw)
			# Detached outage fixture: the runtime can refund a legitimate
			# driver order after loss of power; don't reject the snapshot.
			var dark:=slot.duplicate(true);dark.state.structures[w.boarding_cell].powered=false
			assert(ok(dark),"paid pending order on temporarily unpowered pad")
		else:
			for flaw in ["free_hull","wrong_payment","float_payment"]:
				var x:=slot.duplicate(true);var v:Dictionary=x.state.workers[i]
				match flaw:
					"free_hull":v.erase("vehicle_paid_crystals")
					"wrong_payment":v.vehicle_paid_crystals=2
					"float_payment":v.vehicle_paid_crystals=1.0
				assert(not ok(x),flaw)
	var restored:=Sim.new();assert(Save.restore(restored,slot) and restored.workers[i]==w)
	print("M17_DIGGER_CREW_OWNERSHIP_SCHEMA_OK ",mode," tick=",q.elapsed_ticks," exact real restore and scoped negatives");quit()
func go():
	var slot:=Save.read_slot()
	assert(slot.mission_id=="m17" and slot.state.resource_priority.get("staged_crystal_pair",[])==[NORTH,SOUTH] and ok(slot))
	var args:=OS.get_cmdline_user_args()
	for mode in ["boarding_owner","idle_owner","legacy_owner"]:
		if mode in args:ownership(slot,mode);return
	var source:=slot.duplicate(true);var q:Dictionary=source.state
	assert(is_same(q.resource_priority.get("staged_digger"),true))
	var i:int=q.workers.find_custom(func(w):return w.target in [NORTH,SOUTH] and w.vehicle=="small_digger" and w.state in ["moving","digging"])
	assert(i>=0)
	var w:Dictionary=q.workers[i];var target:Vector2i=w.target
	assert(w.get("driver")==true and w.get("vehicle_paid_crystals")==1 and q.staged_seams[target]>0 and ok(source))
	var old:=source.duplicate(true)
	old.state.resource_priority.erase("staged_digger")
	assert(not ok(old),"v62 may not accept mounted staged claim")
	# Older pair format stays compatible without mounted seam ownership.
	old.state.workers[i].vehicle="";old.state.workers[i].erase("vehicle_paid_crystals")
	old.state.workers[i].erase("mounted_yaw_deg")
	if not old.state.workers[i].tools.has("drill"):old.state.workers[i].tools.append("drill")
	assert(ok(old))
	# A trained operator's personal hand drill is not needed inside the
	# paid vehicle when the capability marker and all other proofs hold.
	var no_hand:=source.duplicate(true);no_hand.state.workers[i].tools.erase("drill");assert(ok(no_hand))
	var face:Vector2i=w.cell if w.path.is_empty() else w.path.back()
	var cutting:=source.duplicate(true);var c:Dictionary=cutting.state.workers[i]
	c.state="digging";c.cell=face;c.pos=Vector2(face);c.path=[];c.progress=.25
	c.erase("mounted_yaw_deg");assert(ok(cutting))
	# Separate parser fixture with a cardinal intermediate route position.
	# This is not a played route, but rejects forged diagonal movement.
	var predecessor:=Vector2i(-1,-1)
	for d:Vector2i in Sim.DIRECTIONS:
		var p:=face+d
		if q.cells.get(p) in ["base","floor","rubble"] and q.revealed.has(p) and not q.structures.has(p) and not q.construction_sites.has(p):predecessor=p;break
	assert(predecessor!=Vector2i(-1,-1))
	var moving:=cutting.duplicate(true);var m:Dictionary=moving.state.workers[i]
	m.state="moving";m.cell=predecessor;m.path=[face];m.pos=Vector2(predecessor).lerp(Vector2(face),.42);m.progress=0.
	assert(ok(moving))
	var checked:=0
	for flaw in ["marker_false","marker_int","marker_string","marker_null","marker_without_pair","marker_other_mission","unknown_driver","driver_false","driver_int","free_hull","wrong_payment","float_payment","grinder","truck","dozer","cargo","cargo_units","recovery_hull","boarding","other_owner","not_queued","hidden_face","wrong_face","drill_with_path","forged_pos","nan_progress","two_ledgers","blast","reinforced"]:
		var x:=cutting.duplicate(true);var z:Dictionary=x.state;var v:Dictionary=z.workers[i]
		match flaw:
			"marker_false":z.resource_priority.staged_digger=false
			"marker_int":z.resource_priority.staged_digger=1
			"marker_string":z.resource_priority.staged_digger="true"
			"marker_null":z.resource_priority.staged_digger=null
			"marker_without_pair":z.resource_priority.erase("staged_crystal_pair")
			"marker_other_mission":x.mission_id="m18"
			"unknown_driver":v.erase("driver")
			"driver_false":v.driver=false
			"driver_int":v.driver=1
			"free_hull":v.erase("vehicle_paid_crystals")
			"wrong_payment":v.vehicle_paid_crystals=2
			"float_payment":v.vehicle_paid_crystals=1.0
			"grinder":v.vehicle="granite_grinder"
			"truck":v.vehicle="small_truck"
			"dozer":v.vehicle="loader_dozer"
			"cargo":v.cargo="crystal"
			"cargo_units":v.cargo_units=["crystal"]
			"recovery_hull":v.recovery_rig=true
			"boarding":v.boarding_vehicle="small_digger";v.boarding_cell=z.base;v.boarding_cost=Vector2i(0,1)
			"other_owner":
				var ix:int=(i+1)%z.workers.size()
				z.workers[ix]=v.duplicate(true);z.workers[ix].vehicle="";z.workers[ix].erase("vehicle_paid_crystals")
			"not_queued":z.queued.erase(target)
			"hidden_face":z.revealed.erase(face)
			"wrong_face":v.cell=z.base;v.pos=Vector2(z.base)
			"drill_with_path":v.cell=predecessor;v.pos=Vector2(predecessor);v.path=[face]
			"forged_pos":v.pos=Vector2(face)+Vector2(.1,.1)
			"nan_progress":v.progress=NAN
			"two_ledgers":z.assisted_drill_work[target]=.2
			"blast":z.blast_cells[target]=true
			"reinforced":z.reinforced_walls[target]=true
		assert(not ok(x),flaw);checked+=1
	for flaw in ["diagonal_pos","beyond_edge","nan_pos","infinite_pos","moving_work","water_route","hidden_route","wrong_end"]:
		var x:=moving.duplicate(true);var z:Dictionary=x.state;var v:Dictionary=z.workers[i]
		match flaw:
			"diagonal_pos":v.pos+=Vector2(face-predecessor).orthogonal()*.2
			"beyond_edge":v.pos=Vector2(face)+Vector2(face-predecessor)*.2
			"nan_pos":v.pos=Vector2(NAN,v.pos.y)
			"infinite_pos":v.pos=Vector2(INF,v.pos.y)
			"moving_work":v.progress=.25
			"water_route":z.cells[predecessor]="water"
			"hidden_route":z.revealed.erase(predecessor)
			"wrong_end":v.path=[target]
		assert(not ok(x),flaw);checked+=1
	# Literal marker cannot leak into any earlier/later campaign seam.
	for id in ["t03","m02","m18"]:
		var sim:=Sim.new();sim.load_mission(Campaign.mission(id))
		var snapshot:=Save.capture(id,sim)
		snapshot.state.resource_priority.staged_digger=true
		assert(not ok(snapshot),id);checked+=1
	var restored:=Sim.new();assert(Save.restore(restored,slot) and restored.workers[i]==slot.state.workers[i])
	print("M17_PAID_SEAM_DIGGER_SCHEMA_OK actual paid source state=",w.state," rejected=",checked," real marker, old pedestrian paired slot accepted, detached moving/cutting valid");quit()
