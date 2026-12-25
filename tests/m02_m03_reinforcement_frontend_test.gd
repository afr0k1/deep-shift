extends "res://tests/campaign_field_belt_frontend_test.gd"

func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	if "legacy" in args:
		g.completed=["m01"];g._show_menu();await process_frame
		for row in [1,2]:
			await launch_row(row);g.set_process(false);g._process(0.)
			assert(not g.sim.reinforcements_enabled and g.sim.oxygen_remaining<0 and (not g.sim.fog_enabled or g.sim.revealed.has(g.sim.base)),str([g.current_id,g.sim.reinforcements_enabled,g.sim.oxygen_remaining,g.sim.fog_enabled,g.sim.revealed.has(g.sim.base)]))
			cell(g.sim.base,KEY_1);await process_frame
			assert(g._selected_structure==g.sim.base and not g.hud._reinforcement_button.is_visible_in_tree())
			g.hud.menu_requested.emit();await process_frame
		print("M02_M03_LEGACY_BASELINE_OK visible Store yet no recruit in both")
		quit();return
	if "write" in args:
		# This profile is produced by completing the actual fresh M01 and
		# M02 path in m02_standard_camera_playthrough, not by unlocking M03.
		assert(g.completed.has("m01") and g.completed.has("m02") and not g.completed.has("m03"))
		await launch_row(2);g.set_process(false);g._process(0.)
		assert(g.current_id=="m03" and g.sim.oxygen_remaining<0 and (not g.sim.fog_enabled or g.sim.revealed.has(g.sim.base)),str([g.current_id,g.sim.reinforcements_enabled,g.sim.oxygen_remaining,g.sim.fog_enabled,g.sim.revealed.has(g.sim.base)]))
		assert(g.sim.allowed_modes==["dig","reinforce","request_reinforcement"])
		cell(g.sim.base,KEY_1);await process_frame
		var b:Button=g.hud._reinforcement_button
		assert(b.is_visible_in_tree() and not b.disabled)
		var stock:=[g.sim.ore,g.sim.crystals]
		var count:int=g.sim.workers.size()
		input_click(b.get_global_rect().get_center());input_click(b.get_global_rect().get_center())
		await process_frame
		assert(b.disabled and g.sim.workers.size()==count and not g.sim.pending_reinforcement.is_empty())
		assert([g.sim.ore,g.sim.crystals]==stock)
		clock_until("M03 actual recruitment in transit",func():return g.sim.pending_reinforcement.remaining<.85,5.)
		key(KEY_F5)
		assert(Save.read_slot().state.pending_reinforcement==g.sim.pending_reinforcement)
		print("M03_REINFORCEMENT_IN_FLIGHT_OK genuine campaign profile, unchanged modes and stock")
		quit();return
	if "read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m03" and g.sim.workers.size()==3 and not g.sim.pending_reinforcement.is_empty())
		clock_until("M03 physical continued arrival",func():return g.sim.workers.size()==4,5.)
		assert(g.sim.workers[3].cell.distance_to(g.sim.base)==1. and g.sim.pending_reinforcement.is_empty())
		cell(Vector2i(3,7),KEY_1)
		cell(Vector2i(6,3),KEY_H)
		clock_until("real tool and brace progress",func():return g.sim.reinforced_walls.has(Vector2i(6,3)),60.)
		assert(g.sim.workers.any(func(w):return w.tools.has("hammer")))
		cell(Vector2i(6,4),KEY_1)
		clock_until("real rubble cleared after shovel pickup",func():return g.sim.cells[Vector2i(6,4)]=="floor",60.)
		assert(g.sim.workers.any(func(w):return w.tools.has("shovel")))
		for c in [Vector2i(10,1),Vector2i(8,3),Vector2i(12,3)]:
			cell(c,KEY_1)
		clock_until("M03 four actual crystals",func():return g.sim.crystals==4,150.)
		assert(not g.sim.finished and g.sim.workers.size()==4)
		cell(Vector2i(13,4),KEY_1)
		clock_until("M03 actual fifth crystal wins",func():return g.sim.finished,150.)
		assert(g.sim.crystals==5 and g.sim.workers.size()==4)
		print("M03_REINFORCEMENT_COLD_VICTORY_OK real arrival, hammer/shovel work, 4 then 5 crystals, no duplication")
		quit();return
	assert(false,"required mode")
