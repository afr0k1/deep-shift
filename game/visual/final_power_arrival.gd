extends RefCounted
## Presentation time only. Never saves, changes stock, advances workers or moves the camera.
const Assembly=preload("res://game/visual/pad_assembly.gd")
const HOLD:=1.68
var cell:=Vector2i(-1,-1)
var elapsed:=0.
var mesh:MeshInstance3D
var assembly:Node3D
var field:ShaderMaterial
var previous:Material
func active()->bool:return cell.x>=0
func begin(at:Vector2i)->void:
	clear();cell=at
func clear()->void:
	if is_instance_valid(assembly):
		assembly.hide();assembly.queue_free()
	if is_instance_valid(mesh):
		mesh.show()
		if field and mesh.material_overlay==field:mesh.material_overlay=previous
	assembly=null;mesh=null;field=null;previous=null;cell=Vector2i(-1,-1);elapsed=0.
func present(world,dt:float)->void:
	if not active():return
	if not is_instance_valid(mesh):
		var rec:Dictionary=world.buildings.get(cell,{})
		if rec.is_empty() or not rec.powered:clear();return
		mesh=rec.node.get_node_or_null("power_station") as MeshInstance3D
		if not mesh:clear();return
		# Expanded station geometry is not the compact kit. Keep its exact footprint.
		if rec.get("full_power",false) or rec.get("plant",false):
			field=ShaderMaterial.new();field.shader=Assembly.ARRIVAL_FIELD
			previous=mesh.material_overlay
			if DisplayServer.get_name()!="headless":mesh.material_overlay=field
		else:
			assembly=Assembly.spawn(mesh,rec.node,null,true,"power_station",true)
			if not assembly:clear();return
	else:
		elapsed+=maxf(0.,dt)
	if elapsed>=HOLD:clear();return
	if field:field.set_shader_parameter("field_strength",.8*(1.-smoothstep(.20,Assembly.POWER_DURATION,elapsed)))
	elif is_instance_valid(assembly):
		if elapsed>=Assembly.POWER_DURATION:
			assembly.hide();mesh.show()
		else:Assembly.pose(assembly,elapsed)
