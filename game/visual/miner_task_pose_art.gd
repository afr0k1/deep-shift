extends RefCounted
## Boots and transit stay exactly on the simulated route. A tiny render-only
## action envelope follows real inventory changes and physical approach.

const HELD := ["ore","crystal","stud","discharged"]
const REACH_FROM := .49
const REACH_AT := .12
const LIFT_SECONDS := .46
const RELEASE_SECONDS := .32
const READY_SECONDS := .19

func _near_destination(worker: Dictionary, cell: Vector2i) -> float:
	if cell == Vector2i(-1,-1) or worker.path.size() > 1:
		return 0.0
	if not worker.path.is_empty() and worker.path.back() != cell:
		return 0.0
	if worker.path.is_empty() and worker.cell != cell:
		return 0.0
	var distance := Vector2(worker.pos).distance_to(Vector2(cell))
	return 1.0-smoothstep(REACH_AT,REACH_FROM,distance)

func sample(actor: Node3D, worker: Dictionary, depot: Vector2i, dt: float, walking: bool,
		construction_reach: float) -> Dictionary:
	if not walking:
		for key in ["task_cargo_pose","task_state_pose","task_reach_action","task_reach_age","task_tool_age","task_tool_kind"]:
			if actor.has_meta(key): actor.remove_meta(key)
		actor.set_meta("handle_reach",0.0)
		return {"reach":0.0,"ready":1.0}
	var kind: String = worker.cargo if worker.cargo in HELD else ""
	var state: String = worker.state
	var previous := str(actor.get_meta("task_cargo_pose",kind))
	var previous_state := str(actor.get_meta("task_state_pose",state))
	var gesture := str(actor.get_meta("task_reach_action",""))
	var age := float(actor.get_meta("task_reach_age",0.0))
	if not kind.is_empty() and previous.is_empty():
		gesture = "lift"
		age = 0.0
	elif kind.is_empty() and not previous.is_empty() and (previous_state == "supply_deliver" or (previous_state == "hauling" and worker.cell == depot)):
		gesture = "let_go"
		age = 0.0
	elif not gesture.is_empty():
		age += dt
	var reach := 0.0
	if gesture == "lift" and not kind.is_empty():
		reach = 1.0-smoothstep(.02,LIFT_SECONDS,age)
		if age >= LIFT_SECONDS: gesture = ""
	elif gesture == "let_go" and kind.is_empty():
		reach = .89*(1.0-smoothstep(.0,RELEASE_SECONDS,age))
		if age >= RELEASE_SECONDS: gesture = ""
	else:
		gesture = ""
	var preparing_pickup := 0.0
	var preparing_release := 0.0
	match state:
		"collecting":
			preparing_pickup = _near_destination(worker,worker.pile_cell)
		"supply_pickup", "refinery_pickup", "battery_pickup":
			preparing_pickup = _near_destination(worker,depot)
		"hauling":
			if not kind.is_empty(): preparing_release = _near_destination(worker,depot)
	reach = maxf(reach,maxf(.87*preparing_pickup,maxf(.96*preparing_release,construction_reach)))
	if state in ["digging","reinforcing","repairing"] and worker.path.is_empty():
		reach = 0.0
		gesture = ""
	var ready := 1.0
	var tool_action := state if state in ["digging","reinforcing"] and worker.path.is_empty() else ""
	var tool_age := float(actor.get_meta("task_tool_age",0.0))
	if not tool_action.is_empty():
		tool_age = tool_age+dt if actor.get_meta("task_tool_kind","") == tool_action else 0.0
		ready = lerpf(.19,1.0,smoothstep(0.0,READY_SECONDS,tool_age))
	else:
		tool_age = 0.0
	actor.set_meta("task_tool_kind",tool_action)
	actor.set_meta("task_tool_age",tool_age)
	actor.set_meta("task_cargo_pose",kind)
	actor.set_meta("task_state_pose",state)
	actor.set_meta("task_reach_action",gesture)
	actor.set_meta("task_reach_age",age)
	actor.set_meta("handle_reach",reach)
	return {"reach":reach,"ready":ready}

func body(suit: Node3D, reach: float) -> void:
	suit.rotation.x += .47*reach
	suit.position.y -= .055*reach
	suit.position.z += .050*reach

## Each producer computes its intended hinge pose. A single time-based
## presentation layer blends between gait, tool work, reaching and lifting.
## First render (including restore from a save) initializes from current task.
const SHOULDER_RESPONSE := 28.0

func blend_shoulders(suit: Node3D, dt: float, distance_gait := false) -> void:
	for name_ in ["ArmLeft","ArmRight"]:
		var arm := suit.get_node_or_null(name_) as Node3D
		if arm == null: continue
		var target := arm.rotation
		var previous: Vector3 = arm.get_meta("task_blended_rotation",target)
		var weight := 1.0-exp(-maxf(dt,0.0)*SHOULDER_RESPONSE)
		arm.rotation = Vector3(target.x if distance_gait else lerp_angle(previous.x,target.x,weight),
			lerp_angle(previous.y,target.y,weight),lerp_angle(previous.z,target.z,weight))
		if arm.rotation.distance_to(target) < .0005 and dt>0.0: arm.rotation=target
		arm.set_meta("task_blended_rotation",arm.rotation)

func reset_shoulders(suit: Node3D) -> void:
	for name_ in ["ArmLeft","ArmRight"]:
		var arm := suit.get_node_or_null(name_) as Node3D
		if arm != null and arm.has_meta("task_blended_rotation"):
			arm.remove_meta("task_blended_rotation")
