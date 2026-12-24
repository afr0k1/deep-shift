extends RefCounted
## Pure presentation for the two PC-inspired catamarans. A distance filter
## avoids propeller/wake surges from the simulation's discrete movement ticks.
const FILTER := 8.0
const SPIN_RESPONSE := 7.0

static func _smooth(old:float,target:float,dt:float,response:float)->float:
	return target+(old-target)*exp(-response*dt)

static func _spin(hull:Node3D,name_:String,target:float,dt:float)->void:
	var prop:=hull.find_child(name_,true,false) as Node3D
	if prop==null:return
	var old:=float(prop.get_meta("water_rpm",0.0))
	var next:=_smooth(old,target,dt,SPIN_RESPONSE)
	prop.rotate_z(target*dt+(old-target)*(1.0-exp(-SPIN_RESPONSE*dt))/SPIN_RESPONSE)
	if absf(next)<.015 and target==0.0:next=0.0
	prop.set_meta("water_rpm",next)

static func reset_mount(hull:Node3D,heading:float)->void:
	for key in ["water_speed","water_still","water_wake","water_yaw","water_clock","wake_forward","ramp_bank_heading","ramp_transfer_left"]:
		if hull.has_meta(key):hull.remove_meta(key)
	hull.set_meta("water_yaw",heading)
	for name_ in ["Propeller","PropellerLeft","PropellerRight"]:
		var prop:=hull.find_child(name_,true,false) as Node3D
		if prop!=null:prop.set_meta("water_rpm",0.0)

static func transfer(hull:Node3D,heading:float)->void:
	# A real load/unload transaction, not a fictional boarding order.
	hull.set_meta("ramp_transfer_left",.95)
	hull.set_meta("ramp_bank_heading",heading)

static func pose(hull:Node3D,carrier:bool,travel:float,heading:float,dt:float,paused:bool,offset:float=0.0,departing:bool=false)->float:
	if paused:return float(hull.get_meta("water_wake",0.0))
	dt=maxf(dt,.00001)
	var distance:=clampf(travel,0.0,maxf(.22,dt*4.0))
	var norm:=1.5 if carrier else 2.5
	var old:=float(hull.get_meta("water_speed",0.0))
	var speed:=_smooth(old,distance/dt/norm,dt,FILTER)
	if distance<.0005 and speed<.008:speed=0.0
	hull.set_meta("water_speed",speed)
	var strength:=clampf(speed,0.0,1.0)
	var age:=0.0 if distance>.0005 else float(hull.get_meta("water_still",1.0))+dt
	hull.set_meta("water_still",age)
	var wake:=strength if age<.13 else 0.0
	hull.set_meta("water_wake",wake)
	var clock:=float(hull.get_meta("water_clock",offset))+dt
	hull.set_meta("water_clock",clock)
	var transfer_left:=maxf(0.0,float(hull.get_meta("ramp_transfer_left",0.0))-dt)
	if departing:
		transfer_left=0.0
		if hull.has_meta("ramp_bank_heading"): hull.remove_meta("ramp_bank_heading")
	hull.set_meta("ramp_transfer_left",transfer_left)
	var target_yaw:=float(hull.get_meta("ramp_bank_heading",heading)) if carrier else heading
	var yaw:=float(hull.get_meta("water_yaw",heading))
	yaw=wrapf(yaw+angle_difference(yaw,target_yaw)*(1.0-exp(-9.0*dt)),-PI,PI)
	hull.set_meta("water_yaw",yaw)
	var bank:=clampf(-angle_difference(yaw,target_yaw)*.12,-.10,.10)*strength
	hull.position.y=(-.012 if carrier else -.009)+sin(clock*(2.5 if carrier else 3.2))*(.007 if carrier else .010)
	hull.rotation.y=angle_difference(heading,yaw)
	hull.rotation.x=_smooth(hull.rotation.x,-strength*(.026 if carrier else .049)+sin(clock*2.0)*.008,dt,7.0)
	hull.rotation.z=_smooth(hull.rotation.z,bank+cos(clock*1.7)*(.010 if carrier else .020),dt,7.0)
	var motor:=strength*(40.0 if carrier else 62.0) if age<.13 else 0.0
	_spin(hull,"PropellerLeft" if carrier else "Propeller",motor,dt)
	_spin(hull,"PropellerRight",-motor,dt)
	if carrier:
		var ramp:=hull.find_child("BowRamp",true,false) as Node3D
		if ramp!=null:
			ramp.rotation.x=_smooth(ramp.rotation.x,.52 if transfer_left>0.0 else -.83,dt,7.5)
	return wake
