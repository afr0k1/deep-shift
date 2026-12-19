extends SceneTree
# Confirm output lenses cannot alter the station's footprint or its height.
const ContactArt := preload("res://game/visual/reserve_contact_art.gd")
const IndustrialArt := preload("res://game/visual/industrial_art.gd")

func _initialize() -> void:
	var source := ContactArt.new()
	var plant := IndustrialArt.new().building("power_station",false)
	var station_bounds: AABB = plant.mesh.get_aabb()
	for on in [false,true]:
		var contacts := source.create(on)
		assert(contacts.get_child_count() == 4)
		for edge in contacts.get_children():
			assert(edge.get_child_count() == 4)
			for index in 4:
				var part: MeshInstance3D = edge.get_child(index)
				assert(station_bounds.encloses(edge.transform * part.transform * part.get_aabb()))
				if index != 0:
					assert(part.material_override.emission_enabled == on)
				assert(part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		contacts.free()
	plant.free()
	print("RESERVE_OUTPUT_CONTACT_ART_OK fixed footprint, all views, emission only when powered")
	quit(0)
