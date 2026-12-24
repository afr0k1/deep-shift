extends "support/screen_player.gd"
const Save=preload("res://game/mission_save.gd")
const Sim=preload("res://game/mine_sim.gd")
func go():
	root.size=Vector2i(640,400);g=Game.instantiate();root.add_child(g);await process_frame
	var slot:=Save.read_slot();assert(not slot.is_empty() and not slot.has("score_sec"))
	var model=Sim.new();assert(Save.restore(model,slot))
	var expected:=fposmod(maxf(0.,model.elapsed_active_seconds()/g.BASE_GAME_PACE),Save.SCORE_CYCLE_SEC)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	assert(g.world.visible and is_equal_approx(g._music_resume_sec,expected))
	print("LEGACY_MUSIC actual_mission=",g.current_id," live_save_active_s=",model.elapsed_active_seconds()," cue=",expected)
	key(KEY_ESCAPE);await process_frame
	for b in g.pause_menu._buttons:
		if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
	await process_frame
	# Fixture variant: zero is an explicit bookmark, not a missing value.
	slot.score_sec=0.0;assert(Save._write_data(slot,Save.SLOT)==OK)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	assert(g.world.visible and is_zero_approx(g._music_resume_sec))
	print("ZERO_MUSIC_EXPLICIT_OK");g.queue_free();await process_frame;await process_frame;quit()
