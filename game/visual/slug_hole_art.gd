extends RefCounted
# Ground-level original rock relief, not a hovering warning or extracted asset.
var material:StandardMaterial3D

func create(c:Vector2i)->MeshInstance3D:
	if material==null:
		material=StandardMaterial3D.new();material.vertex_color_use_as_albedo=true
		material.roughness=1.;material.cull_mode=BaseMaterial3D.CULL_DISABLED
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(material)
	var edge:=PackedVector3Array();var lip:=PackedVector3Array();var throat:=PackedVector3Array()
	var seed_angle:=fmod(float(c.x*19+c.y*13),TAU)
	for i in 12:
		var a:=TAU*float(i)/12.+seed_angle
		var r:=1.+.11*sin(a*3.+seed_angle)+.06*cos(a*5.)
		var d:=Vector3(cos(a)*r,0.,sin(a)*.78*r)
		edge.append(d*.34+Vector3.UP*.009)
		lip.append(d*.245+Vector3.UP*(.023+.026*(.5+.5*sin(a*5.+.3))))
		throat.append(d*.155+Vector3.UP*.012)
	for i in 12:
		var j:=(i+1)%12
		var stone:=Color("424847").lerp(Color("66675c"),.5+.5*sin(float(i)*2.1+seed_angle))
		tri(st,edge[i],lip[j],edge[j],stone.darkened(.17))
		tri(st,edge[i],lip[i],lip[j],stone)
		tri(st,lip[i],throat[j],lip[j],stone.darkened(.51))
		tri(st,lip[i],throat[i],throat[j],stone.darkened(.60))
		tri(st,throat[i],Vector3.UP*.007,throat[j],Color("121819"))
	var node:=MeshInstance3D.new();node.name="ExposedSlugHole"
	node.mesh=st.commit();node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

static func tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,tint:Color)->void:
	var n:Vector3=(b-a).cross(c-a).normalized()
	if n.y<0.:n=-n
	for p in [a,b,c]:
		st.set_color(tint);st.set_normal(n);st.add_vertex(p)
