extends RefCounted
## Pure game art inspired by the fictional PC-era mining installation.
## Model changes do not affect simulation, power, range or extraction.
const SINGLE := preload("res://game/assets/buildings/mining_laser.glb")
const TWIN := preload("res://game/assets/buildings/mining_laser_twin.glb")
const FOUNDATION:=preload("res://game/visual/teleport_foundation.gdshader")
const GRAIN:=preload("res://game/visual/cave_stone.png")
const CrewArt:=preload("res://game/visual/crew_art.gd")

func create(level:int=1,powered:bool=true)->Node3D:
	var root:Node3D=(TWIN if level>=2 else SINGLE).instantiate()
	root.name="MiningLaser"
	var foundation:=ShaderMaterial.new()
	foundation.shader=FOUNDATION
	foundation.set_shader_parameter("grain",GRAIN)
	for mesh_instance in root.find_children("*","MeshInstance3D",true,false):
		for ix in mesh_instance.mesh.get_surface_count():
			var material:Material=mesh_instance.mesh.surface_get_material(ix)
			if material.resource_name.begins_with("FoundationConcrete"):
				mesh_instance.set_surface_override_material(ix,foundation)
			elif not powered and material is StandardMaterial3D and material.emission_enabled:
				var dim:StandardMaterial3D=material.duplicate()
				dim.emission_enabled=false
				dim.albedo_color=dim.albedo_color.darkened(.68)
				mesh_instance.set_surface_override_material(ix,dim)
	# Original PC art depicts molded seated figures as part of the building.
	# These are miniature visual ornaments only: no additional crew, work
	# assignment, selectable unit or population accounting.
	var crew:=CrewArt.new()
	for name_ in ["SeatA","SeatB"]:
		var seat:=root.find_child(name_,true,false) as Node3D
		if seat!=null:
			var figure:Node3D=crew._utility_driver(seat,"DecorativeOperator",Vector3(0,-.116,0),.55)
			figure.set_meta("decorative_only",true)
	var active:=root.find_child("StatusLight",true,false) as Node3D
	var idle:=root.find_child("IdleLight",true,false) as Node3D
	if active!=null:active.visible=powered
	if idle!=null:idle.visible=not powered
	root.set_meta("pick_extents",Vector3(.974,1.42,.974))
	return root
