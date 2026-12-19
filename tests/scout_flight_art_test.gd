extends SceneTree
const Flight:=preload("res://game/visual/scout_flight_art.gd")
func _initialize()->void: call_deferred("_test")
func _test()->void:
	var heights:Array[float]=[]
	var rotors:Array[float]=[]
	for fps in [30,60,120]:
		var rig:=Node3D.new();root.add_child(rig)
		var rotor:=Node3D.new();rotor.name="MainRotor";rig.add_child(rotor)
		Flight.pose(rig,true,false,false,0,1.0/fps,false)
		rotor.rotation=Vector3.ZERO
		for frame in fps/2: Flight.pose(rig,true,true,false,0,1.0/fps,false)
		heights.append(rig.position.y);rotors.append(rotor.rotation.y)
		assert(rig.position.y>.44 and rig.position.y<.53)
		var p:=rig.transform
		var r:=rotor.transform
		Flight.pose(rig,true,false,true,1.0,.4,true)
		assert(rig.transform==p and rotor.transform==r)
		for frame in fps/2: Flight.pose(rig,true,true,true,.9,1.0/fps,false)
		assert(rig.position.y>=.32 and absf(rig.rotation.y)<.05)
		for frame in fps: Flight.pose(rig,true,false,false,.9,1.0/fps,false)
		assert(rig.position.y>.10 and rig.position.y<.15 and absf(rig.rotation.z)<.01)
		rig.free()
	for h in heights: assert(absf(h-heights[0])<.001)
	for a in rotors: assert(absf(angle_difference(a,rotors[0]))<.001)
	var restored:=Node3D.new();root.add_child(restored)
	Flight.pose(restored,true,false,true,0,.01,false)
	assert(restored.position.y>.48)
	restored.free()
	print("SCOUT_FLIGHT_ART_OK exact rotor integral and altitude damping 30/60/120, bank, pause and safe restore")
	quit()
