extends SceneTree
const Sim=preload("res://game/mine_sim.gd")
const Save=preload("res://game/mission_save.gd")
func _initialize():
	var s=Sim.new()
	var hard:=Vector2i(5,3)
	var data={"rows":[".......",".......",".......","...W.H.",".......",".......",".......",".......","...C...","B..O..."],"goal":99,"crystals":20,"ore":40,"collect_piles":true,"vehicle_parking":true}
	# Controlled model fixture; no campaign resource claims.
	s.load_mission(data)
	var w:Dictionary=s.workers[0]
	w.vehicle="chrome_crusher";w["driver"]=true;w["independent_driver"]=true;w["vehicle_paid_crystals"]=5;w["progressive_mining"]=true
	# Two accepted pulses open a hard wall; another two across distinct
	# faces consume the same paid charge. Rejected repeats never discharge.
	var post:Vector2i=w.cell
	assert(s.request_crusher_beam(0,hard) and s.request_crusher_beam(0,hard))
	assert(s.crystals==19 and w.crusher_pulses==2 and s.discharged_crystals==0)
	assert(not s.request_crusher_beam(0,hard) and s.discharged_crystals==0)
	var a:=post+Vector2i(0,-1);var b:=post+Vector2i(-1,0)
	s.cells[a]="wall";s.cells[b]="wall"
	assert(s.request_crusher_beam(0,a) and w.crusher_pulses==1 and s.discharged_crystals==0)
	var file:="user://laser_exhaustion_fixture.rrs"
	assert(Save.write_slot("m-exhausted",s,file)==OK and Save.restore(s,Save.read_slot(file)))
	assert(s.request_crusher_beam(0,b) and s.workers[0].crusher_pulses==0 and s.crystals==19 and s.discharged_crystals==1)
	assert(not s.request_crusher_beam(0,b) and s.discharged_crystals==1)
	assert(Save.write_slot("m-exhausted",s,file)==OK and Save.restore(s,Save.read_slot(file)))
	var old:=Save.read_slot(file);old.state.discharged_crystals=-1
	assert(not Save.restore(s,old) and s.discharged_crystals==1)
	Save.delete_slot(file)
	# Upgraded stationary laser: one crystal across four valid shots, no
	# credit due to an invalid target both in an active cycle and after it.
	s.load_mission({"rows":[".......",".......","...#...","..#.#..","...#...",".......","B.W...."],"goal":99,"crystals":6,"ore":40})
	var c:=Vector2i(3,3)
	s.structures[c]={"kind":"mining_laser","level":2,"powered":true}
	var targets:=[c+Vector2i.UP,c+Vector2i.RIGHT,c+Vector2i.DOWN,c+Vector2i.LEFT]
	for i in 4:
		assert(s.request_stationary_mining_pulse(c,targets[i]))
		assert(s.crystals==5 and s.stationary_mining_pulses(c)==3-i and s.discharged_crystals==int(i==3))
		assert(not s.request_stationary_mining_pulse(c,targets[i]))
		assert(s.crystals==5 and s.discharged_crystals==int(i==3))
	print("LASER_EXHAUSTION_FIXTURE_OK Chrome 4, stationary upgraded 4, rejection, save, malformed negative")
	quit()
