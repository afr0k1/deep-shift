extends RefCounted
## Distance-based two-ski gait. It is presentation only: locomotion speed,
## drill contact, mission clock and saved unit position do not change.
## The support ski slides rearward relative to the chassis by precisely the
## distance of chassis movement during the planted half of a full stride.
const STRIDE_WORLD:=.82
const SWING_HEIGHT_WORLD:=.085
const CONTACT_GRACE:=.075
const MAX_SAMPLE:=.48

func pose(rig:Node3D,travel:float,dt:float,paused:bool)->Array[int]:
	var contacts:Array[int]=[]
	var phase:=float(rig.get_meta("grinder_stride_phase",.25))
	var weight:=float(rig.get_meta("grinder_stride_weight",0.0))
	var since_motion:=float(rig.get_meta("grinder_stride_still",1.0))
	if not paused:
		if travel>.0008 and travel<MAX_SAMPLE:
			var previous:=phase
			phase=fposmod(phase+travel/STRIDE_WORLD,1.0)
			if weight>.27:
				for half_step in range(floori(previous*2.)+1,floori((previous+travel/STRIDE_WORLD)*2.)+1):
					contacts.append(half_step%2)
			since_motion=0.0
		else:
			since_motion+=maxf(0.0,dt)
		var target:=1.0 if since_motion<CONTACT_GRACE else 0.0
		weight=lerpf(weight,target,1.0-exp(-maxf(0.0,dt)*(22.0 if target>weight else 15.0)))
		if weight<.002:weight=0.0
	rig.set_meta("grinder_stride_phase",phase)
	rig.set_meta("grinder_stride_weight",weight)
	rig.set_meta("grinder_stride_still",since_motion)
	# Geometry uses local +Z forward; scaling in the vehicle view must not
	# change physical stride length. Preserve all imported joint rest transforms.
	var half_stride:=STRIDE_WORLD*.25/maxf(.001,rig.scale.z)
	var lift_height:=SWING_HEIGHT_WORLD/maxf(.001,rig.scale.y)
	for side in range(2):
		var foot:=rig.find_child("FootLeft" if side==0 else "FootRight",true,false) as Node3D
		if foot==null:continue
		if not foot.has_meta("grinder_rest"):
			foot.set_meta("grinder_rest",foot.transform)
		var rest:Transform3D=foot.get_meta("grinder_rest")
		var cycle:=fposmod(phase+.5*side,1.0)
		var supporting:=cycle<.5
		var longitudinal:float
		var lift:=0.0
		var pitch:=0.0
		if supporting:
			longitudinal=lerpf(half_stride,-half_stride,cycle*2.0)
		else:
			var progress:float=(cycle-.5)*2.0
			longitudinal=lerpf(-half_stride,half_stride,smoothstep(0.0,1.0,progress))
			var arc:=sin(PI*progress)
			lift=lift_height*arc*arc
			pitch=-.085*sin(TAU*progress)*arc
		foot.transform=rest
		foot.position+=Vector3(0,lift,longitudinal)*weight
		foot.rotate_x(pitch*weight)
	return contacts
