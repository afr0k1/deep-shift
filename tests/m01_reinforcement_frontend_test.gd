extends "res://tests/campaign_field_belt_frontend_test.gd"

const WALL:=Vector2i(4,4)
const FAR:=Vector2i(15,2)
const NEXT:=Vector2i(11,2)

func start_m01():
	await launch_row(0);g.set_process(false);g._process(0.)
	assert(g.current_id=="m01" and g.sim.workers.size()==3 and g.sim.oxygen_remaining<0)

func check_hidden():
	assert(not g.sim.revealed.has(g.sim.base) and not g.sim.revealed.has(FAR))
	assert(not g.hud._reinforcement_button.is_visible_in_tree() and g.sim.pending_reinforcement.is_empty())
	var visibility:Dictionary=g.sim.revealed.duplicate()
	# Defensive check: an underlying command to the guessed coordinate must
	# not expose the Store or allow a recruit before the player finds it.
	g.sim.request_reinforcement(g.sim.base)
	assert(g.sim.revealed==visibility and g.sim.pending_reinforcement.is_empty() and g.sim.workers.size()==3)
	assert(not g.hud._reinforcement_button.is_visible_in_tree())

func reveal_store():
	cell(WALL,KEY_1)
	clock_until("actual wall broken reveals store",func():return g.sim.revealed.has(g.sim.base),30.)
	assert(not g.sim.revealed.has(FAR) and g.sim.workers.size()==3)
	cell(g.sim.base,KEY_1);await process_frame
	assert(g._selected_structure==g.sim.base)

func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	if "legacy" in args:
		await start_m01();check_hidden();await reveal_store()
		assert(not g.hud._reinforcement_button.is_visible_in_tree() and not g.sim.reinforcements_enabled)
		key(KEY_F5);assert(not Save.read_slot().state.reinforcements_enabled)
		print("M01_LEGACY_BASELINE_OK actual store found yet missing reinforcement")
		quit();return
	if "legacy-read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m01" and g.sim.revealed.has(g.sim.base) and not g.sim.reinforcements_enabled)
		cell(g.sim.base,KEY_1);await process_frame
		assert(not g.hud._reinforcement_button.is_visible_in_tree() and g.sim.pending_reinforcement.is_empty())
		print("M01_LEGACY_CONTINUE_OK legacy rules preserved")
		quit();return
	if "write" in args:
		await start_m01();check_hidden();await reveal_store()
		assert(g.sim.allowed_modes==["dig","collect","request_reinforcement"],str(g.sim.allowed_modes))
		var b:Button=g.hud._reinforcement_button
		assert(b.is_visible_in_tree() and not b.disabled)
		var stock:=[g.sim.ore,g.sim.crystals]
		var at:=b.get_global_rect().get_center()
		input_click(at);input_click(at);await process_frame
		assert(b.disabled and g.sim.pending_reinforcement.cell==g.sim.base and g.sim.workers.size()==3)
		assert([g.sim.ore,g.sim.crystals]==stock)
		# Save the real in-flight request part way through its existing timer.
		clock_until("arrival pending in flight",func():return g.sim.pending_reinforcement.remaining<.85,3.)
		assert(g.sim.pending_reinforcement.remaining>0 and g.sim.workers.size()==3)
		key(KEY_F5)
		var slot:=Save.read_slot()
		assert(slot.state.pending_reinforcement==g.sim.pending_reinforcement and slot.state.reinforcements_enabled)
		print("M01_REINFORCEMENT_IN_FLIGHT_OK hidden denial, discovered button, second click ignored, existing modes, physical stock unchanged, saved request ",slot.state.pending_reinforcement)
		quit();return
	if "read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m01" and g.sim.revealed.has(g.sim.base) and g.sim.workers.size()==3 and not g.sim.pending_reinforcement.is_empty())
		assert(not g.sim.revealed.has(FAR) and g.sim.allowed_modes==["dig","collect","request_reinforcement"])
		var stock:=[g.sim.ore,g.sim.crystals];var allowed:Dictionary=g.sim.revealed.duplicate()
		clock_until("cold Continue actual arrival",func():return g.sim.workers.size()==4,5.)
		var w:Dictionary=g.sim.workers[3]
		assert(w.cell.distance_to(g.sim.base)==1. and g.sim.revealed.has(w.cell) and w.tools==["drill"])
		assert(g.sim.pending_reinforcement.is_empty() and g.sim.revealed==allowed and [g.sim.ore,g.sim.crystals]==stock)
		for count in 90:g._process(1./30.)
		assert(g.sim.workers.size()==4 and g.sim.pending_reinforcement.is_empty())
		# Ordinary drill input clears visible mineral walls; hidden cells are
		# still not orders. Check the original two-chamber victory threshold.
		for c in [Vector2i(4,7),Vector2i(3,2),Vector2i(8,3),Vector2i(7,2),Vector2i(7,6)]:
			cell(c,KEY_1)
		clock_until("three nearby crystals actually stored",func():return g.sim.crystals==3 and g.sim.queued.is_empty(),150.)
		assert(not g.sim.finished and not g.sim.revealed.has(FAR))
		cell(NEXT,KEY_1)
		clock_until("second gallery actually revealed",func():return g.sim.revealed.has(FAR),40.)
		for c in [FAR,Vector2i(18,3)]:cell(c,KEY_1)
		clock_until("actual five crystals victory",func():return g.sim.finished,150.)
		assert(g.sim.crystals==5 and g.sim.workers.size()==4 and not g.sim.revealed.has(Vector2i(17,10)))
		print("M01_REINFORCEMENT_COLD_VICTORY_OK one physical free arrival, no duplicate/extra fog, actual 3 then 5 crystals victory")
		quit();return
	assert(false,"required mode")
