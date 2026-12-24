extends RefCounted
# Small rock backing behind the exposed inside angle made by two known
# frozen cliff faces meeting diagonally. Never consult a concealed tile.
const CLIFF=["dirt","wall","hard","hard_rock","solid","solid_rock"]
const OPEN=["floor","rubble","base"]
const SIDES=[Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN]
static func make(shown:Dictionary)->ArrayMesh:
	var vertices:=PackedVector3Array();var normals:=PackedVector3Array();var colors:=PackedColorArray()
	for c:Vector2i in shown:
		if shown[c] not in OPEN:continue
		for i in 4:
			var a:Vector2i=SIDES[i];var b:Vector2i=SIDES[(i+1)%4]
			if shown.get(c+a,"") not in CLIFF or shown.get(c+b,"") not in CLIFF or shown.get(c+a+b,"")!="fog":continue
			var x:=Vector3(a.x,0,a.y);var z:=Vector3(b.x,0,b.y)
			var corner:=Vector3(c.x,0,c.y)+(x+z)*.5
			# Ends overlap known rock. Center is recessed, not a rectangular pillar.
			var ring:Array=[]
			for y:float in [-.04,.74,1.52]:
				var width:=.23 if y<1. else .17
				var row: Array=[corner+x*.075-z*width+Vector3.UP*y,corner-(x+z)*.055+Vector3.UP*(y+.027),corner+z*.075-x*width+Vector3.UP*(y-.016)]
				if not ring.is_empty():
					for j in 2:
						for tri in [[ring[j],row[j+1],row[j]],[ring[j],ring[j+1],row[j+1]]]:
							var n:Vector3=(tri[2]-tri[0]).cross(tri[1]-tri[0]).normalized()
							if n.dot(-x-z)<0:
								var tmp=tri[1];tri[1]=tri[2];tri[2]=tmp;n=-n
							for pt in tri:
								vertices.append(pt);normals.append(n);colors.append(Color("#3a404b"))
				ring=row
	if vertices.is_empty():return null
	var out:=ArrayMesh.new();var data:=[];data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices;data[Mesh.ARRAY_NORMAL]=normals;data[Mesh.ARRAY_COLOR]=colors
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return out
