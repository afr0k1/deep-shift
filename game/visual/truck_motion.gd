extends RefCounted
## Visual-only start/stop and steering. The simulation owns cell timing,
## path direction, cargo and collisions. The front axle steers around the
## existing round tire sleeves without disturbing the independently rolling tire.
const MAX_STEER:=.32
const YAW_RATE:=2.8
const STEER_RATE:=5.5
const FAN_SPEED:=24.0

# Steering a sleeve beneath a longitudinally stretched chassis otherwise
# reintroduces shear and unequal wheel radii. Apply the desired rigid,
# round world basis through the actual parent inverse. The hub's local
# position stays untouched, and the wheel rolls independently below it.
static func _steer_sleeve(sleeve:Node3D,angle:float)->void:
	var parent_basis:=sleeve.get_parent_node_3d().global_basis
	var lengths:=parent_basis.get_scale()
	var desired:=parent_basis.orthonormalized()*Basis(Vector3.UP,angle)*Basis.from_scale(Vector3(lengths.x,lengths.y,lengths.y))
	sleeve.basis=parent_basis.inverse()*desired

static func pose(rig:Node3D,previous_heading:float,heading:float,travel:float,dt:float,paused:bool,reset:bool,working:bool,route_active:bool)->void:
	if reset:
		rig.rotation.y=0.
		rig.set_meta("truck_steer",0.)
		rig.set_meta("truck_fan_speed",0.)
		rig.set_meta("truck_route_moving",false)
		for i in 2:
			var sleeve:=rig.find_child("RoundTire%d"%i,true,false) as Node3D
			if sleeve!=null:_steer_sleeve(sleeve,0.)
	# Keep the world-facing heading of the entire truck (driver, bed and wheels
	# all live below rig). Its parent can change by a full grid corner even
	# while stopped, or during a redraw with no elapsed time.
	var facing:=float(rig.get_meta("truck_facing",previous_heading))
	if reset:facing=heading
	if not paused and dt>0.0:
		facing=rotate_toward(facing,heading,dt*YAW_RATE)
	rig.set_meta("truck_facing",facing)
	var lag:=angle_difference(heading,facing)
	rig.rotation.y=lag
	if paused:return
	# A real movement sample enables continuous steering/spool between fixed
	# simulation steps while that same route remains active. A fresh queued
	# order alone cannot spin anything; stopped, loading or stunned routes
	# release this latch. Wheel roll itself remains exact distance-driven.
	var moving:=not reset and (travel>.0005 or (route_active and bool(rig.get_meta("truck_route_moving",false))))
	rig.set_meta("truck_route_moving",moving)
	if dt<=0.0:return
	var steer:=float(rig.get_meta("truck_steer",0.0))
	var desired:=clampf(-lag*1.35,-MAX_STEER,MAX_STEER) if moving and not working else 0.
	steer=move_toward(steer,desired,dt*STEER_RATE)
	rig.set_meta("truck_steer",steer)
	for i in 2:
		var sleeve:=rig.find_child("RoundTire%d"%i,true,false) as Node3D
		if sleeve!=null:
			# The inner front wheel takes a slightly tighter steering angle.
			var factor:=1.0 if (i==0 and steer<0.) or (i==1 and steer>0.) else .82
			_steer_sleeve(sleeve,steer*factor)
	var engine:=rig.get_node_or_null("TruckEngineKit") as Node3D
	if engine==null or not engine.visible:return
	var fan_speed:=float(rig.get_meta("truck_fan_speed",0.0))
	# Spool follows actual translation, not a queued order; after a stop it
	# settles gently instead of continuously spinning in idle.
	fan_speed=move_toward(fan_speed,FAN_SPEED if moving else 0.,dt*(64. if moving else 48.))
	rig.set_meta("truck_fan_speed",fan_speed)
	for i in 2:
		var fan:=engine.get_node_or_null("EngineFan%d"%i) as Node3D
		if fan!=null:fan.rotate_z(fan_speed*dt*(1. if i==0 else -1.))
