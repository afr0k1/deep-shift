extends RefCounted
## Visual-only start/stop and steering. The simulation owns cell timing,
## path direction, cargo and collisions. The front axle steers around the
## existing round tire sleeves without disturbing the independently rolling tire.
const MAX_LAG:=.48
const MAX_STEER:=.32
const YAW_RATE:=2.8
const STEER_RATE:=5.5
const FAN_SPEED:=24.0

static func pose(rig:Node3D,previous_heading:float,heading:float,travel:float,dt:float,paused:bool,reset:bool,working:bool)->void:
	if reset:
		rig.rotation.y=0.
		rig.set_meta("truck_steer",0.)
		rig.set_meta("truck_fan_speed",0.)
		for i in 2:
			var sleeve:=rig.find_child("RoundTire%d"%i,true,false) as Node3D
			if sleeve!=null:sleeve.rotation.y=0.
	if paused or dt<=0.0:return
	var moving:=travel>.0005 and not reset
	var delta:=angle_difference(previous_heading,heading) if moving else 0.
	# At grid corners the real heading changes instantaneously. Ease just
	# the render chassis, limited to a small angle so it stays in its cell.
	var lag:=rig.rotation.y
	if absf(delta)>.08:
		lag=clampf(lag-delta,-MAX_LAG,MAX_LAG)
	if working:lag=0.
	else:lag=move_toward(lag,0.,dt*YAW_RATE)
	rig.rotation.y=lag
	var steer:=float(rig.get_meta("truck_steer",0.0))
	var desired:=clampf(-lag*1.35,-MAX_STEER,MAX_STEER) if moving and not working else 0.
	steer=move_toward(steer,desired,dt*STEER_RATE)
	rig.set_meta("truck_steer",steer)
	for i in 2:
		var sleeve:=rig.find_child("RoundTire%d"%i,true,false) as Node3D
		if sleeve!=null:
			# The inner front wheel takes a slightly tighter steering angle.
			var factor:=1.0 if (i==0 and steer<0.) or (i==1 and steer>0.) else .82
			sleeve.rotation.y=steer*factor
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
