extends SceneTree

const Generator := preload("res://game/visual/industrial_art.gd")
const Retrofit := preload("res://game/assets/buildings/power_tier_ii.glb")

func _initialize() -> void:
	var model := Generator.new().building("power_station",true,1) as MeshInstance3D
	var bounds := model.get_aabb()
	var attachment := Retrofit.instantiate() as Node3D
	for piece in attachment.find_children("*","MeshInstance3D",true,false):
		var low: AABB = piece.transform * piece.get_aabb()
		var parent := piece.get_parent() as Node3D
		while parent != attachment:
			low = parent.transform * low
			parent = parent.get_parent() as Node3D
		assert(bounds.encloses(low), "Retrofit grew the production station's dimensions.")
	assert(attachment.find_children("*","Light3D",true,false).is_empty())
	assert(attachment.find_child("TierIIRegulator",true,false) != null)
	model.free()
	attachment.free()
	print("POWER_STATION_TIER_II_ART_OK within original AABB, no light nodes")
	quit(0)
