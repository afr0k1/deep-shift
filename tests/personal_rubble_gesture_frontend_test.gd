extends "res://tests/support/screen_player.gd"
const DEBRIS:=Vector2i(6,7)
const DRY:=Vector2i(4,8)
func mouse(p:Vector2,down:bool,ctrl:=false,shift:=false):
	var e:=InputEventMouseButton.new()
	e.position=p;e.global_position=p;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;e.ctrl_pressed=ctrl;e.shift_pressed=shift;root.push_input(e,true)
func order(p:Vector2,ctrl:=false,shift:=false):
	mouse(p,true,ctrl,shift);mouse(p,false,ctrl,shift)
func seen(c:Vector2i)->Vector2:
	g.world.focus_cell(c,8.,-.7);g.world.render(g.sim,0.)
	var p:=screen_cell(c);assert(p.is_finite() and not g.world._is_crew_pointer_blocked(p));return p
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false);await launch_row(4,true);g.set_process(false);g._process(0.)
	var s=g.sim;assert(g.current_id=="m05" and s.resource_priority.get("personal_rubble_order",false))
	clock_until("natural ceiling falls and leaves real debris",func():return s.cells[DEBRIS]=="rubble",25.)
	var i:=0;var w:Dictionary=s.workers[i];assert(w.state=="idle" and not w.tools.has("shovel"))
	g.world.focus_cell(w.cell,8.,-.7);g.world.render(s,0.);assert(click_worker_pixel(i));g._process(0.);await process_frame
	assert(g._selected_miner==i and g.world._personal_rubble_selection())
	assert(g.hud._miner_label.tooltip_text.contains("Ctrl+ПКМ") and g.hud._miner_buttons["shovel"][0].tooltip_text.contains("Ctrl+ПКМ"))
	var debris:=seen(DEBRIS)
	var motion:=InputEventMouseMotion.new();motion.position=debris;root.push_input(motion,true);g._process(0.)
	assert(g.world._field_tip.is_visible_in_tree() and g.world._field_tip.text.contains("Ctrl+ПКМ"))
	var personal:Array=[];var ground:Array=[];var pickup:Array=[]
	g.world.rubble_command.connect(func(p):personal.append(p))
	g.world.ground_command.connect(func(p):ground.append(p))
	g.world.pile_command.connect(func(p):pickup.append(p))
	var tick:int=s.elapsed_ticks;var original:=w.duplicate(true);var layer:int=s.rubble_depth[DEBRIS]
	# Shift wins over Ctrl and remains the original pickup command, not
	# a personal clearing order or a movement order.
	order(debris,true,true)
	assert(pickup==[DEBRIS] and personal.is_empty() and ground.is_empty() and w==original)
	key(KEY_SPACE);assert(g.paused and s.elapsed_ticks==tick)
	order(debris,true)
	assert(g.paused and personal.is_empty() and ground.is_empty() and w==original)
	key(KEY_SPACE);assert(not g.paused)
	# On genuine non-rubble terrain, the explicit Ctrl gesture is refused,
	# never downgraded into an ordinary movement request.
	var dry:=seen(DRY);order(dry,true)
	assert(personal==[DRY] and ground.is_empty() and w==original and not s.queued.has(DRY))
	# A modified drag still orbits; it does not trigger a clear or a walk.
	debris=seen(DEBRIS);var angle:float=g.world.orbit
	mouse(debris,true,true)
	var drag_motion:=InputEventMouseMotion.new();drag_motion.position=debris+Vector2(45,0);drag_motion.relative=Vector2(45,0);drag_motion.button_mask=MOUSE_BUTTON_MASK_RIGHT;drag_motion.ctrl_pressed=true
	root.push_input(drag_motion,true);mouse(drag_motion.position,false,true)
	assert(not is_equal_approx(g.world.orbit,angle) and personal==[DRY] and ground.is_empty() and w==original)
	# The unmodified original RMB still physically walks onto a rubble cell.
	debris=seen(DEBRIS);order(debris)
	assert(ground==[DEBRIS] and personal==[DRY] and pickup==[DEBRIS] and w.state=="direct_move" and w.target==DEBRIS and not w.has("personal_rubble_target"))
	clock_until("ordinary commanded walk reaches actual rubble",func():return w.cell==DEBRIS and w.state=="idle",45.)
	assert(s.cells[DEBRIS]=="rubble" and s.rubble_depth[DEBRIS]==layer and not s.queued.has(DEBRIS) and not w.tools.has("shovel"))
	print("PERSONAL_RUBBLE_GESTURE_OK actual M05 HUD/hover, Shift precedence, paused refusal, non-rubble rejection, Ctrl drag orbit, unmodified RMB walks on debris without clearing");quit()
