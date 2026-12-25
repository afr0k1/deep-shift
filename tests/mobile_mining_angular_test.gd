extends SceneTree
const Sim=preload("res://game/mine_sim.gd")

func _initialize()->void:
	var s=Sim.new()
	var data={"rows":[".......",".......",".......","...W...",".......",".......","B......"],"goal":99,"crystals":5}
	var origin:=Vector2i(3,3)
	for model in ["small_laser_cutter","large_laser_cutter","chrome_crusher"]:
		s.load_mission(data)
		var w:Dictionary=s.workers[0];w.vehicle=model;w["driver"]=true
		s.fog_enabled=true
		for c in s.cells:s.revealed[c]=true
		var diag:=Vector2i(5,4)
		s.cells[diag]="wall";s.cells[Vector2i(4,3)]="hard_rock"
		assert(not s.request_crusher_beam(0,diag) and s.crystals==5 and not w.has("crusher_pulses"))
		s.cells[Vector2i(4,3)]="floor"
		s.revealed.erase(Vector2i(4,4))
		assert(not s.request_crusher_beam(0,diag) and s.crystals==5 and not s.revealed.has(Vector2i(4,4)))
		s.revealed[Vector2i(4,4)]=true
		var corner:=Vector2i(2,2);s.cells[corner]="wall";s.cells[Vector2i(2,3)]="hard_rock"
		assert(not s.request_crusher_beam(0,corner) and s.crystals==5)
		s.cells[Vector2i(2,3)]="floor"
		var far:=Vector2i(6,4);s.cells[far]="wall"
		assert(not s.request_crusher_beam(0,far) and s.crystals==5)
		assert(s.request_crusher_beam(0,diag) and s.crystals==4 and s.cells[diag]=="floor")
		var charge:int=w.crusher_pulses
		assert(s.request_crusher_beam(0,corner) and w.crusher_pulses==charge-1 and s.crystals==4)
		print("ANGULAR_SIM_OK ",model," no hidden or corner shots, two real angular excavations")
	quit()
