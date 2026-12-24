extends SceneTree
const Resolver=preload("res://game/visual/crew_renderer_model.gd")
func _initialize():call_deferred("run")
func run():
	var method=RenderingServer.get_current_rendering_method()
	assert(Resolver.path_for("gl_compatibility")==Resolver.COMPAT)
	assert(Resolver.path_for("forward_plus")==Resolver.LINEAR)
	for other in ["mobile","","new_method"]:assert(Resolver.path_for(other)==Resolver.ORIGINAL)
	var expected=Resolver.path_for(method)
	var walker=preload("res://game/visual/crew_art.gd").new().miner()
	assert(walker.scene_file_path==expected);walker.free()
	for script in [preload("res://game/visual/small_laser_cutter_model.gd"),preload("res://game/visual/large_laser_cutter_model.gd"),preload("res://game/visual/chrome_crusher_model.gd")]:
		var vehicle=script.new().create(true)
		var driver=vehicle.find_child("Driver",true,false)
		assert(driver.scene_file_path==expected and driver.get_node_or_null("LegRight")!=null)
		vehicle.free()
	print("CREW_ALL_FOUR_OK ",method," ",expected);quit()
