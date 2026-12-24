extends RefCounted
## Teleport Pad construction: the identical Blender geometry grouped by logical
## modules. No physics, stock or power changes. Positions are in model units.
const Scene = preload("res://game/assets/buildings/teleport_pad_assembly.glb")
const ARRIVAL_FIELD := preload("res://game/visual/pad_arrival_field.gdshader")
const PowerScene=preload("res://game/assets/buildings/power_station_assembly.glb")
const SupportScene=preload("res://game/assets/buildings/support_station_assembly.glb")
const SuperScene=preload("res://game/assets/buildings/super_teleport_assembly.glb")
const SUPER_DURATION:=1.48
const SUPER_SEQUENCE:={
	"Foundation":[0.,.39,1.05],
	"LoadingDeck":[.19,.43,.84],
	"GuideRailsA":[.34,.40,.65],
	"GuideRailsB":[.40,.40,.65],
	"PortalPylonA":[.47,.52,1.03],
	"PortalPylonB":[.54,.52,1.03],
	"TransmitterA":[.68,.45,.82],
	"TransmitterB":[.74,.45,.82],
	"CableBridge":[.96,.52,.73],
}
const SUPPORT_DURATION:=1.15
const SUPPORT_SEQUENCE := {
	"Foundation":[0.,.31,.82],
	"Footing":[.16,.33,.79],
	"FilterBody":[.32,.37,.87],
	"IntakeLeft":[.46,.37,.81],
	"IntakeRight":[.51,.37,.81],
	"ServiceGrille":[.59,.31,.68],
	"VentRoof":[.72,.43,.84],
}
const DURATION := 1.02
const POWER_DURATION:=1.22
const POWER_SEQUENCE := {
	"Foundation":[0.,.32,.93],
	"Pedestal":[.19,.34,.86],
	"Coil":[.36,.40,.96],
	"ServiceFrame":[.52,.40,.87],
	"CrystalBank":[.61,.36,.78],
	"Crown":[.76,.46,.91],
}
const SEQUENCE := {
	"Foundation":[0.,.31,.82],
	"Deck":[.19,.32,.76],
	"Ramp":[.32,.29,.68],
	"GuardLeft":[.38,.33,.79],
	"GuardRight":[.43,.33,.79],
	"Emitter0":[.54,.34,.86],
	"Emitter1":[.61,.34,.89],
	"Emitter2":[.68,.34,.86],
}

static func spawn(model: Node3D, parent: Node3D, foundation: Material, powered: bool, kind:="teleport_pad", arrival_field:=false) -> Node3D:
	var kit:PackedScene={ "power_station":PowerScene,"support_station":SupportScene, "super_teleport":SuperScene }.get(kind,Scene)
	var assembly:Node3D=kit.instantiate()
	assembly.name={"power_station":"PowerAssembly","support_station":"SupportAssembly","super_teleport":"SuperAssembly"}.get(kind,"PadAssembly")
	assembly.set_meta("assembly_kind",kind)
	for name in _sequence(assembly):
		if assembly.find_child(name,true,false)==null:
			assembly.free()
			return null
	assembly.transform=model.transform
	parent.add_child(assembly)
	for part in assembly.find_children("*","MeshInstance3D",true,false):
		var mesh:MeshInstance3D=part
		for i in mesh.mesh.get_surface_count():
			var material:Material=mesh.mesh.surface_get_material(i)
			if material==null:continue
			if material.resource_name=="FoundationConcrete" and foundation!=null:
				mesh.set_surface_override_material(i,foundation)
			elif not powered and material is StandardMaterial3D and material.emission_enabled:
				var off:StandardMaterial3D=material.duplicate()
				off.emission_enabled=false
				off.albedo_color=material.albedo_color.darkened(.68)
				mesh.set_surface_override_material(i,off)
	for name in _sequence(assembly):
		var module:Node3D=assembly.find_child(name,true,false)
		module.set_meta("assembly_rest",module.position)
		if kind=="teleport_pad" or arrival_field:
			# One overlay per module per arrival, never per frame. Each pass
			# uses the real module vertices and the ordinary scene depth.
			var field:=ShaderMaterial.new()
			field.shader=ARRIVAL_FIELD
			field.set_shader_parameter("field_strength",0.)
			module.set_meta("arrival_overlay",field)
			# The dummy display has no material RIDs. Keep timing available to
			# headless simulation without asking it for a second draw pass.
			if DisplayServer.get_name()!="headless":
				if module is MeshInstance3D:
					(module as MeshInstance3D).material_overlay=field
				for member in module.find_children("*","MeshInstance3D",true,false):
					(member as MeshInstance3D).material_overlay=field
	pose(assembly,0.)
	model.hide()
	return assembly

static func _sequence(assembly:Node3D)->Dictionary:
	match assembly.get_meta("assembly_kind",""):
		"power_station":return POWER_SEQUENCE
		"support_station":return SUPPORT_SEQUENCE
		"super_teleport":return SUPER_SEQUENCE
	return SEQUENCE

static func duration(kind:String)->float:
	match kind:
		"power_station":return POWER_DURATION
		"support_station":return SUPPORT_DURATION
		"super_teleport":return SUPER_DURATION
	return DURATION

static func pose(assembly:Node3D, elapsed:float)->void:
	var order:=_sequence(assembly)
	for name in order:
		var module:Node3D=assembly.find_child(name,true,false)
		var sequence:Array=order[name]
		var phase:=clampf((elapsed-float(sequence[0]))/float(sequence[1]),0.,1.)
		var rest:Vector3=module.get_meta("assembly_rest")
		module.visible=elapsed>=float(sequence[0])
		if module.has_meta("arrival_overlay"):
			var field:ShaderMaterial=module.get_meta("arrival_overlay")
			# One broad onset, then each settled part quietly returns to its
			# paint as the later modules arrive. All clocks are mission time.
			var overall:=1.-smoothstep(.20,DURATION,elapsed)
			var strength:float=(.40*overall+.60*(1.-smoothstep(.19,1.,phase))) if module.visible else 0.
			field.set_shader_parameter("field_strength",strength)
		# Accelerating drop that stops exactly at the authored rest height.
		var descent:=float(sequence[2])*(1.-phase*phase)
		# The standard pad materialises just above its footprint, not a storey overhead.
		if assembly.get_meta("assembly_kind","")=="teleport_pad":descent*=.28
		module.position=rest+Vector3.UP*descent
