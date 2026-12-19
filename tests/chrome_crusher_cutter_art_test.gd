extends SceneTree

const CrusherArt := preload("res://game/visual/chrome_crusher_model.gd")
const MineView := preload("res://game/mine_view.gd")
const ProductionScale := Vector3(.956938,.922352,1.016627)

func _initialize() -> void:
	var art := CrusherArt.new()
	var occupied := art.create()
	var parked := art.create(false)
	assert(occupied.get_node("Driver").visible and not parked.get_node("Driver").visible)
	assert(occupied.get_node("Seat").position == Vector3(.157,.630,.125))
	assert(occupied.get_node("Chassis").mesh == parked.get_node("Chassis").mesh)
	for label in ["Left","Right"]:
		for i in 3:
			var wheel := occupied.get_node("Wheel%s%d" % [label,i]) as Node3D
			var expected := Vector3(-.467 if label == "Left" else .467,.229,.474-i*.454)
			assert(wheel.position.is_equal_approx(expected))
	var mount := occupied.get_node("DrillMount") as Node3D
	var carriage := mount.get_node("DrillCarriage") as Node3D
	var bit := carriage.get_node("DrillHead") as MeshInstance3D
	assert(carriage.has_node("SpindleHousing") and bit.mesh.get_surface_count() > 0)
	assert(is_equal_approx(carriage.position.z,.027))
	var em := occupied.get_node("BeamEmitter") as Node3D
	var origin := em.get_node("BeamOrigin") as Node3D
	assert(((em.position+origin.position)*ProductionScale).distance_to(Vector3(-.145455,.7923,.116912)) < .00002)
	assert(MineView.render_vehicle_scale("chrome_crusher",AABB(Vector3.ZERO,Vector3.ONE)).is_equal_approx(ProductionScale))
	occupied.free()
	parked.free()
	print("CHROME_CRUSHER_CUTTER_ART_OK original stance, optical mount and separate sliding auger")
	quit(0)
