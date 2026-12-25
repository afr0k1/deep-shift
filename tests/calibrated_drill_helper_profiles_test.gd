extends SceneTree
const Tempo=preload("res://game/pc_tempo.gd")
const Sim=preload("res://game/mine_sim.gd")
const Save=preload("res://game/mission_save.gd")
const FACE:=Vector2i(3,2)
func _initialize():
	for profile in range(Tempo.LEGACY,Tempo.HOT_STUFF_HEAVY+1):
		for material in ["wall","dirt","ore","crystal","hard_rock","rubble"]:
			var expect:bool=material in ["wall","dirt"] and (profile==Tempo.STANDARD or Tempo.uses_selective_hand_drilling(profile)) and Tempo.hand_drill_real_seconds(profile,material,false)>0.
			assert(Tempo.supports_assisted_hand_drilling(profile,material)==expect)
	assert(not Tempo.supports_assisted_hand_drilling(Tempo.LEGACY) and not Tempo.supports_assisted_hand_drilling(Tempo.VEHICLE_TRAINING) and not Tempo.supports_assisted_hand_drilling(Tempo.LOOSE_WALL_ONLY,"dirt"))
	var s=Sim.new()
	s.load_mission({"rows":["SSSSSSS","SB....S","S.W#W.S","SSSSSSS"],"goal":99,"work_tempo":Tempo.LOOSE_WALL_ONLY})
	s.toggle_job(FACE);s.advance(Sim.STEP)
	assert(s.can_assign_drill_helper(FACE) and s.request_drill_helper(FACE))
	s.advance(.5)
	var real:=Save.capture("m23",s)
	assert(not Save._prepare(real).is_empty())
	for bad_profile in [Tempo.LEGACY,Tempo.VEHICLES_ONLY,Tempo.VEHICLE_TRAINING,Tempo.SEAMS_ONLY]:
		var broken:=real.duplicate(true);broken.state.work_tempo=bad_profile
		assert(Save._prepare(broken).is_empty())
	var staged:=real.duplicate(true);staged.state.staged_seams[FACE]=2
	assert(Save._prepare(staged).is_empty())
	var hard:=real.duplicate(true);hard.state.cells[FACE]="hard_rock"
	assert(Save._prepare(hard).is_empty())
	var dirt:=real.duplicate(true);dirt.state.cells[FACE]="dirt"
	assert(Save._prepare(dirt).is_empty())
	var locked:=real.duplicate(true);locked.state.assisted_drill_work[FACE]=1.
	assert(Save._prepare(locked).is_empty())
	print("CALIBRATED_ASSISTED_PROFILE_GUARDS_OK all profile/material combinations, ordinary late wall valid, legacy/vehicle/staged/hard/unmeasured/malformed invalid")
	quit()
