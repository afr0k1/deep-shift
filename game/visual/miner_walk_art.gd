extends RefCounted
## Distance-driven walk on the actual shoulders and hinge legs of the minifigure.
## Render frames without a simulation tick continue the pose instead of
## snapping the joints back to their idle angles.

const RADIANS_PER_TILE := 10.2
const HINGE_REACH := .667 # sin(.73 rad), using the unchanged sculpted thigh pivot
const STRIDE_SOFTNESS := .995
const STEP_GRACE := .068
const MIN_TRAVEL := .0008
const HIP_HEIGHT := .222
const SOLE_Y := -.220
const HEEL_Z := -.072
const TOE_Z := .112

func _hip(suit: Node3D, update: bool, travel: float, dt: float, trusted_route:bool) -> Vector2:
	var phase := float(suit.get_meta("walk_phase",0.0))
	var weight := float(suit.get_meta("walk_weight",0.0))
	var since_step := float(suit.get_meta("since_walk_step",1.0))
	var contact := 0
	var contacts:Array[float]=[]
	if not update:
		weight = 0.0
		since_step = 1.0
	elif travel > MIN_TRAVEL and (trusted_route or travel < .55):
		# Cosine is the actual boot lift below. Its alternating falling
		# zero crossings are heel contacts. Compare before wrapping.
		var ahead := phase+travel*RADIANS_PER_TILE
		var last_plant := floori((phase-PI*.5)/PI)
		var next_plant := floori((ahead-PI*.5)/PI)
		if next_plant > last_plant:
			contact = 1 if next_plant % 2 == 0 else -1
			# Actual fixed-step route distance can span several heel
			# plants at a slow render rate. Their offsets preserve the
			# physical path instead of discarding all large samples.
			for plant in range(last_plant+1,next_plant+1):
				contacts.append(clampf((PI*.5+plant*PI-phase)/RADIANS_PER_TILE,0.,travel))
		phase = fposmod(ahead,TAU)
		since_step = 0.0
	else:
		since_step += dt
	var walking := since_step < STEP_GRACE
	if update:
		var ease := 1.0-exp(-dt*(24.0 if walking else 20.0))
		weight = lerpf(weight,1.0 if walking else 0.0,ease)
	if weight < .001:
		weight = 0.0
	suit.set_meta("walk_phase",phase)
	suit.set_meta("walk_weight",weight)
	suit.set_meta("since_walk_step",since_step)
	# The crossing already requires on-foot displacement and excludes warps.
	# Visual ease-in depends on draw rate, so it cannot veto a real heel strike.
	suit.set_meta("walk_contact",contact)
	suit.set_meta("walk_contact_offsets",contacts)
	return Vector2(phase,weight)

func pose(suit: Node3D, travel: float, dt: float, on_foot: bool, trusted_route:=false) -> float:
	var stance := _hip(suit,on_foot,travel,dt,trusted_route)
	var cycle := sin(stance.x)
	# A planted hinge must travel towards the rear of the miner, not with
	# the miner. Ease briefly around contact, but keep sole travel close to
	# linear during the rest of stance to match the measured root travel.
	var stance_curve := asin(cycle*STRIDE_SOFTNESS)/asin(STRIDE_SOFTNESS)
	var stride := -asin(HINGE_REACH*stance_curve)
	var weight := stance.y
	var support := INF
	var floor_edge := INF
	suit.rotation.x = .065*weight
	suit.rotation.z = -.044*cycle*weight
	var tilt := suit.basis
	for side in [-1,1]:
		var name_ := "LegLeft" if side < 0 else "LegRight"
		var leg := suit.get_node_or_null(name_) as Node3D
		if leg == null:
			continue
		var sign_ := float(side)
		var lean := stride*sign_*weight
		var lift := maxf(0.0,cos(stance.x)*sign_)*.047*weight
		leg.rotation.x = lean
		leg.position.y = HIP_HEIGHT+lift
		# Project the loaded boot's heel and toe when it swings about the
		# hip. Adjust pelvis height so one sole stays at the floor.
		var heel := SOLE_Y*cos(lean)-HEEL_Z*sin(lean)
		var toe := SOLE_Y*cos(lean)-TOE_Z*sin(lean)
		support = minf(support,minf(heel,toe)+leg.position.y)
		# Pitch and roll are visible but cannot force a planted edge through
		# the ground while the walk weight ramps up/down.
		for edge in [HEEL_Z,TOE_Z]:
			var point := tilt*(leg.position + leg.basis*Vector3(0,SOLE_Y,edge))
			floor_edge = minf(floor_edge,point.y)
	# Both boots hover if only pelvis rise is added; allow a slight dip
	# around the full extension as the hips move over the contact foot.
	if not is_finite(support): support = .002
	suit.position.x = cycle*.019*weight
	suit.position.y = (.002 - support)*weight + .009*weight*absf(cos(stance.x))
	if weight > 0.0 and is_finite(floor_edge):
		suit.position.y = maxf(suit.position.y,.002 - floor_edge)
	return -cycle*weight

func take_contact_offsets(suit:Node3D)->Array[float]:
	var offsets:Array[float]=[]
	offsets.assign(suit.get_meta("walk_contact_offsets",[]))
	suit.remove_meta("walk_contact_offsets")
	return offsets

## Consume the actual posed heel/toe position exactly once per render.
func take_contact(suit: Node3D) -> Vector3:
	var side := int(suit.get_meta("walk_contact",0))
	if side == 0:
		return Vector3.INF
	suit.set_meta("walk_contact",0)
	var leg := suit.get_node_or_null("LegRight" if side > 0 else "LegLeft") as Node3D
	if leg == null:
		return Vector3.INF
	var z := TOE_Z if leg.rotation.x > 0.0 else HEEL_Z
	return leg.to_global(Vector3(0,SOLE_Y,z))

func glance(suit: Node3D, waiting: bool, clock: float, worker_index: int, dt: float) -> void:
	var head := suit.get_node_or_null("Head") as Node3D
	var hat := suit.get_node_or_null("HardHat") as Node3D
	if head == null or hat == null:
		return
	var desired := Vector2.ZERO
	if waiting:
		# Clock comes from the game, not every rendered frame. Each miner
		# has a different rhythm, looking around with feet planted.
		var period := 6.7 + float(worker_index % 5) * 0.79
		var clock_for_worker := clock + float(worker_index) * 1.41
		var phase := fposmod(clock_for_worker,period)
		var strength := smoothstep(.60,1.12,phase) * (1.0 - smoothstep(1.48,2.27,phase))
		var direction := 1.0 if (worker_index + floori(clock_for_worker / period)) % 2 == 0 else -1.0
		desired = Vector2(.27 * direction * strength, .075 * strength + .014 * sin(clock * 2.2 + worker_index))
	var lag := 1.0-exp(-maxf(0.0,dt)*(8.0 if waiting else 23.0))
	head.rotation.y = lerp_angle(head.rotation.y,desired.x,lag)
	head.rotation.x = lerp_angle(head.rotation.x,desired.y,lag)
	hat.rotation.y = head.rotation.y
	hat.rotation.x = head.rotation.x

func swing_arms(suit: Node3D, swing: float) -> void:
	var left := suit.get_node_or_null("ArmLeft") as Node3D
	var right := suit.get_node_or_null("ArmRight") as Node3D
	if left != null: left.rotation.x = swing*.58
	if right != null: right.rotation.x = -swing*.58

## Remove only last frame's presentation overlay so a new order starts from
## its normal shoulders, not from an idle hand left at the helmet.
func clear_idle_helmet_pose(suit: Node3D) -> void:
	if not suit.has_meta("idle_helmet_rest"): return
	var arm := suit.get_node_or_null("ArmRight") as Node3D
	if arm != null: arm.rotation = suit.get_meta("idle_helmet_rest")
	suit.remove_meta("idle_helmet_rest")

func idle_helmet_check(suit: Node3D, waiting: bool, show_gesture: bool, i: int, dt: float) -> void:
	if not waiting:
		if suit.has_meta("idle_helmet_time"): suit.remove_meta("idle_helmet_time")
		return
	# Only once per uninterrupted idle stretch, staggered across the crew.
	var age := float(suit.get_meta("idle_helmet_time",0.0))
	var delay := 3.9 + float(i % 5)*1.13
	var finish := delay + 1.44
	age = minf(finish,age + dt)
	if not show_gesture: age = finish
	suit.set_meta("idle_helmet_time",age)
	if age <= delay or age >= finish: return
	var phase := age-delay
	var arm := suit.get_node_or_null("ArmRight") as Node3D
	if arm == null: return
	var reach := smoothstep(0.0,.48,phase)*(1.0-smoothstep(.88,1.44,phase))
	var tap := smoothstep(.49,.59,phase)*(1.0-smoothstep(.66,.79,phase))
	var rest := arm.rotation
	suit.set_meta("idle_helmet_rest",rest)
	# The real C-grip meets the right brim without rotating the head or helmet.
	arm.rotation.x = lerpf(rest.x,-2.36-.10*tap,reach)
	arm.rotation.z = lerpf(rest.z,.04+.18*(1.0-reach),reach)
