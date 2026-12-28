extends RefCounted
## Authored M19 shoreline. Grade is part of the floor, not a blocking obstacle.
const CELLS := [Vector2i(11,9),Vector2i(11,11)]
const REASON := "Неровный берег: для фундамента найдите ровную площадку."
const N := 4
# Heights at the shared vertices. The perimeter meets ordinary floor exactly.
const RISE := [[0.,0.,0.,0.,0.],[0.,.041,.083,.061,0.],[0.,.098,.213,.123,0.],[0.,.062,.137,.073,0.],[0.,0.,0.,0.,0.]]

static func vertex(grade:int,x:int,z:int)->Vector3:
	return Vector3(float(x)/N-.5,float(RISE[z if grade==1 else N-z][x])*(1. if grade==1 else .81),float(z)/N-.5)

static func height(grade:int,offset:Vector2)->float:
	if grade==0:return 0.
	var p:=(offset+Vector2(.5,.5)).clamp(Vector2.ZERO,Vector2.ONE)*N
	var x:=mini(floori(p.x),N-1);var z:=mini(floori(p.y),N-1)
	var u:=p.x-x;var v:=p.y-z
	var a:=vertex(grade,x,z).y;var c:=vertex(grade,x+1,z+1).y
	if u>=v:return a*(1.-u)+vertex(grade,x+1,z).y*(u-v)+c*v
	return a*(1.-v)+c*u+vertex(grade,x,z+1).y*(v-u)

static func hit(grade:int,origin:Vector3,ray:Vector3):
	var best=null;var distance:=INF
	for z in N:
		for x in N:
			var a:=vertex(grade,x,z);var b:=vertex(grade,x+1,z);var c:=vertex(grade,x+1,z+1);var d:=vertex(grade,x,z+1)
			for h in [Geometry3D.ray_intersects_triangle(origin,ray,a,b,c),Geometry3D.ray_intersects_triangle(origin,ray,c,d,a)]:
				if h!=null and origin.distance_squared_to(h)<distance:
					best=h;distance=origin.distance_squared_to(h)
	return best
