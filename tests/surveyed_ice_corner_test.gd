extends SceneTree
const Ice=preload("res://game/visual/ice_corner_backs.gd")
func _initialize():
	for j in 4:
		var a:Vector2i=Ice.SIDES[j];var b:Vector2i=Ice.SIDES[(j+1)%4]
		var shown:Dictionary={Vector2i.ZERO:"floor",a:"wall",b:"solid_rock",a+b:"fog"}
		var m:=Ice.make(shown);assert(m!=null and m.get_faces().size()==24)
		for p in m.get_faces():
			assert(maxf(absf(p.x-.5*(a.x+b.x)),absf(p.z-.5*(a.y+b.y)))<=.231)
		var retained:=m.get_faces()
		shown[Vector2i(12,12)]="fog"
		assert(Ice.make(shown).get_faces()==retained)
		shown[a]="fog";assert(Ice.make(shown)==null);shown[a]="wall"
		shown[b]="water";assert(Ice.make(shown)==null);shown[b]="solid"
		shown[a+b]="crystal";assert(Ice.make(shown)==null)
	print("ICE_KNOWN_CORNERS_OK 4 rotations, 8 triangles each, no backing for 1 wall or known diagonal")
	quit()
