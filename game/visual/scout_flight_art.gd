extends RefCounted
## Presentation of a crewed scout only. Never alters pathfinding, fog,
## terrain access, travel rate, vehicle selection or saved simulation.
const ROTOR_RESPONSE := 6.5

static func _blend(value: float,target: float,dt: float,response: float) -> float:
	return target+(value-target)*exp(-response*dt)

static func _spin(rig: Node3D,joint_name: String,axis: Vector3,target: float,dt: float) -> void:
	var joint:=rig.find_child(joint_name,true,false) as Node3D
	if joint==null: return
	var old:=float(joint.get_meta("scout_rpm",target))
	var next:=_blend(old,target,dt,ROTOR_RESPONSE)
	# Exact integral of exponential spin-up/down, independent of render FPS.
	var angle:=target*dt+(old-target)*(1.0-exp(-ROTOR_RESPONSE*dt))/ROTOR_RESPONSE
	joint.set_meta("scout_rpm",next)
	joint.rotate(axis,angle)

static func pose(rig:Node3D,tunnel:bool,moving:bool,liquid:bool,heading:float,dt:float,paused:bool,offset:float=0.0)->void:
	var high:=tunnel and (moving or liquid)
	var rest_height:=.12 if tunnel else .035
	var target_height:=.50 if high else .065 if moving else rest_height
	if not rig.has_meta("scout_height"):
		# A fresh or restored rig over water/lava starts at a safe altitude.
		rig.set_meta("scout_height",target_height)
		rig.set_meta("scout_yaw",heading)
		rig.set_meta("scout_clock",offset)
		rig.position.y=target_height
	if paused: return
	dt=maxf(dt,0.0)
	var height:=_blend(float(rig.get_meta("scout_height")),target_height,dt,6.0 if high else 4.7)
	if tunnel and liquid: height=maxf(height,.32)
	rig.set_meta("scout_height",height)
	var clock:=float(rig.get_meta("scout_clock"))+dt
	rig.set_meta("scout_clock",clock)
	var yaw:=float(rig.get_meta("scout_yaw"))
	var error:=angle_difference(yaw,heading)
	yaw=wrapf(yaw+error*(1.0-exp(-8.0*dt)),-PI,PI)
	rig.set_meta("scout_yaw",yaw)
	var bank:=clampf(-angle_difference(yaw,heading)*.23,-.17,.17) if moving else 0.0
	var pitch:=.09 if tunnel and moving else .047 if moving else 0.0
	var bob:=.013 if high else .006 if moving else .003
	rig.position.y=height+sin(clock*4.3)*bob
	rig.rotation.y=angle_difference(heading,yaw)
	rig.rotation.x=_blend(rig.rotation.x,pitch,dt,7.0)
	rig.rotation.z=_blend(rig.rotation.z,bank,dt,7.5)
	if tunnel:
		_spin(rig,"MainRotor",Vector3.UP,20.0 if high else 9.0,dt)
		for name_ in ["ThrusterLeft","ThrusterRight"]:
			_spin(rig,name_,Vector3.BACK,23.0 if high else 10.0,dt)
	else:
		# The original wheelless ground scout stays close to the floor.
		var rotor_speed:=38.0 if moving and rig.get_meta("engine_installed",false) else 30.0 if moving else 12.0
		_spin(rig,"HoverRotorLeft",Vector3.UP,rotor_speed,dt)
		_spin(rig,"HoverRotorRight",Vector3.UP,-rotor_speed,dt)
