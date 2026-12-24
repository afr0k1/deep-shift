extends SceneTree
const Save=preload("res://game/mission_save.gd")
const Sim=preload("res://game/mine_sim.gd")
func _initialize():
	var p:="res://tests/fixtures/pre_hold_up_quota_m05_v31.rrs"
	var old:Dictionary=Save.read_slot(p);assert(not old.is_empty() and not old.has("score_sec"))
	var s=Sim.new();assert(Save.restore(s,old))
	var blank:=Save.capture("m05",s)
	for good in [0.0,12.25,127.9999]:
		var data:=blank.duplicate(true);data.score_sec=good
		assert(Save._validate(data) and Save.restore(Sim.new(),data))
	for bad in [0, "0.5", null, -0.5, 128., INF, NAN]:
		var data:=blank.duplicate(true);data.score_sec=bad
		assert(not Save._validate(data) and not Save.restore(Sim.new(),data))
	print("SCORE_FORMAT_OK zero finite fractional old and invalid");quit()
