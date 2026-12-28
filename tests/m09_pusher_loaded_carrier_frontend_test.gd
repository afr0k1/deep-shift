extends "res://tests/m09_pusher_legacy_frontend_test.gd"
# Branch from a genuine F5: instead of guarding the courier, order the armed
# worker to lift the courier's load. A carried crystal takes both hands.
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var s=g.sim;var saved:=Save.read_slot();var a:=OS.get_cmdline_user_args()
	assert(g.current_id=="m09" and s.ice_field_pusher() and s.workers[0].tools.has("pusher") and s.crystals==2)
	listen()
	if not "cold" in a:
		assert(not s.defense_alert_active and s.workers[0].cell==Vector2i(11,12) and s.workers[1].state=="hauling" and s.workers[1].cargo=="crystal")
		await hold_click(1);var drop:Button=g.hud._miner_drop;assert(drop.is_visible_in_tree() and not drop.disabled)
		input_click(drop.get_global_rect().get_center());await process_frame;g._process(0.)
		var p:Vector2i=s.workers[1].cell
		assert(s.piles[p].crystal==1 and s.workers[1].cargo=="" and s.delivered_crystals==0)
		# Manual Drop deliberately pauses the whole pile. G resumes ordinary pickup.
		assert(s._paused_piles.has(p));key(KEY_G);await click_map(p);key(KEY_1);assert(not s._paused_piles.has(p))
		await physical_pick(0,p)
		clock_until("armed miner physically lifts abandoned load",func():return s.workers[0].state=="hauling" and s.workers[0].cargo=="crystal",8.)
		assert(not s.piles.has(p) and s.workers[0].cargo_units==["crystal"] and s.workers[0].tools.has("pusher"))
		input_click(g.hud._defense_button.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(s.defense_alert_active)
		var item:Node3D=g.world.miners[0].get_node("HandCargo");var tool:Node3D=g.world.miners[0].get_node_or_null("Suit/ArmRight/GripRight/PusherTool")
		assert(item.is_visible_in_tree() and (tool==null or not tool.is_visible_in_tree()) and shoves.is_empty())
		key(KEY_F5);assert(Save.read_slot().state.workers[0]==s.workers[0])
		print("FROZEN_ARMED_CARGO_F5_OK manual hand-off at ",p," tick ",s.elapsed_ticks," armed actor holds only crystal under alert, not the tool");quit();return
	assert(s.defense_alert_active and s.workers[0].cargo=="crystal" and s.workers[0]==saved.state.workers[0] and s.workers[0].tools.has("pusher"))
	clock_until("loaded guard physically meets carrier outcome",func():return not frightened.is_empty() or s.delivered_crystals>0,45.)
	assert(shoves.is_empty() and not s.finished and not s.recovered_vehicle)
	if not frightened.is_empty():assert(frightened.size()==1 and frightened[0][1]==0 and s.workers[0].cargo=="" and s.delivered_crystals==0 and s.monsters[0].has("ice_loose_target"))
	else:assert(s.delivered_crystals==1 and s.crystals==3 and s.workers[0].cargo=="")
	print("FROZEN_ARMED_CARGO_COLD_OK no self-escort while hands occupied; physical result tick ",s.elapsed_ticks," delivery ",s.delivered_crystals," fear ",frightened," objective untouched")
	quit()
