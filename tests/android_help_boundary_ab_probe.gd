extends SceneTree
# Run from exact archived APK assets on the desktop headless runtime. Baseline
# is --expect-old; candidate is default. No actual device/FPS claim.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
func _initialize()->void:call_deferred("run")
func contact(p:Vector2,down:bool)->void:
	var e=InputEventScreenTouch.new();e.position=p;e.index=0;e.pressed=down;root.push_input(e,true)
func drag(a:Vector2,b:Vector2)->void:
	var e=InputEventScreenDrag.new();e.position=b;e.relative=b-a;e.index=0;root.push_input(e,true)
func run()->void:
	root.size=Vector2i(1280,720);var g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	g.menu._guide();await process_frame
	var old_guide:bool=g.menu._content.get_children().any(func(c):return c is Label and "Колесо" in c.text)
	g.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	var old_back:bool=g._quit_dialog.visible
	if old_back:g._quit_dialog.hide();g._quit_dialog.canceled.emit()
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("m02");await process_frame;g._process(0.0);await process_frame
	var w=g.world;var p=Vector2(650,320);var hud:Vector2=g.hud._head.get_global_rect().get_center()
	assert(not w._touch_pointer_blocked(p) and w._touch_pointer_blocked(hud))
	var pan:Vector3=w.pan;contact(p,true);drag(p,hud);var crossed:bool=not w.pan.is_equal_approx(pan);contact(hud,false)
	var expected_old:bool="--expect-old" in OS.get_cmdline_user_args()
	assert(old_guide==expected_old and old_back==expected_old and crossed==expected_old)
	print("BOUNDARY_AB old_guide=",old_guide," back_quit=",old_back," cross_hud_pan=",crossed);quit()
