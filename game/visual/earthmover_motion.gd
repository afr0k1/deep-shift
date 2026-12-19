extends RefCounted
## Original-style separate loader arm/bucket and rear-hinged transport bed.
## Presentation only: work ticks, rubble layers and inventory remain authoritative.

const DUMP_SECONDS := .82

static func scoop_angles(progress: float) -> Vector2:
	# The cutting edge starts at the floor. Curl first, lift second, then
	# extend the bucket and lower the arm for the next rubble layer.
	var p := clampf(progress,0.0,1.0)
	var curl := smoothstep(.05,.46,p)*(1.0-smoothstep(.70,1.0,p))
	var lift := smoothstep(.24,.62,p)*(1.0-smoothstep(.79,1.0,p))
	return Vector2(-.29*lift,-.47*curl)

static func scoop_pose(rig: Node3D, progress: float, contact: bool, dt: float, paused: bool) -> void:
	if paused: return
	var target := scoop_angles(progress) if contact else Vector2.ZERO
	var boom := rig.find_child("LoaderBoom",true,false) as Node3D
	var blade := rig.find_child("Blade",true,false) as Node3D
	var blend := 1.0-exp(-maxf(dt,0.0)*(40.0 if contact else 21.0))
	if boom != null:
		boom.rotation.x=lerpf(boom.rotation.x,target.x,blend)
		if absf(boom.rotation.x)<.001: boom.rotation.x=0.0
	if blade != null:
		blade.rotation.x=lerpf(blade.rotation.x,target.y,blend)
		if absf(blade.rotation.x)<.001: blade.rotation.x=0.0

static func dump_angle(phase: float) -> float:
	var p:=clampf(phase,0.0,1.0)
	# Mechanical lift, a brief raised dwell, then a controlled return.
	return -.82*smoothstep(0.0,.38,p)*(1.0-smoothstep(.54,1.0,p))
