extends SceneTree
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Help=preload("res://game/touch_help.gd")
var checks:=0
var g:Node
var w:Node
var orders:=0
func _initialize()->void:call_deferred("run")
func check(value:bool,desc:String)->void:
	if not value:
		push_error(desc);quit(1);return
	checks+=1
func tap(c:Control)->void:
	for down in [true,false]:
		var e=InputEventScreenTouch.new();e.position=c.get_global_rect().get_center();e.index=0;e.pressed=down
		Input.parse_input_event(e);Input.flush_buffered_events();await process_frame
func contact(p:Vector2,down:bool)->void:
	var e=InputEventScreenTouch.new();e.position=p;e.index=0;e.pressed=down;root.push_input(e,true)
func drag(a:Vector2,b:Vector2)->void:
	var e=InputEventScreenDrag.new();e.position=b;e.relative=b-a;e.index=0;root.push_input(e,true)
func run()->void:
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false);w=g.world
	var sample="ЛКМ: рамка. ПКМ: на восток."
	if not Help.enabled():
		check(Help.present(sample)==sample,"desktop wording unchanged")
		g.menu._guide();await process_frame
		check(g.menu._content.get_children().any(func(c):return c is Label and "Колесо" in c.text),"desktop guide unchanged")
		print("DESKTOP_HELP_OK checks=",checks);quit();return
	for shape in [Vector2i(1280,720),Vector2i(1600,720),Vector2i(960,540)]:
		root.size=shape;await process_frame
		var safe=Rect2(40,12,shape.x-56,shape.y-28);root.set_meta("deep_shift_test_safe_rect",safe)
		g._show_menu();g._process(0.0);await process_frame
		var b:Button
		for c in g.menu._content.get_children():
			if c is Button and c.text=="Жесты и справка":b=c
		check(is_instance_valid(b) and safe.encloses(b.get_global_rect()),"home gesture help available in safe area")
		await tap(b)
		check(g.menu._page=="guide","real touch opens help")
		for c in g.menu._content.get_children():
			if c is Label:
				check(safe.encloses(c.get_global_rect()),"guide label safe")
				check(c.get_line_count()*c.get_line_height()+maxi(0,c.get_line_count()-1)*c.get_theme_constant("line_spacing")<=c.size.y+2,"guide text does not clip: "+c.text)
		g.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		check(g.menu._page=="home" and not g._quit_dialog.visible,"Android Back returns from help instead of quit")
	root.size=Vector2i(1280,720);await process_frame;root.remove_meta("deep_shift_test_safe_rect")
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("m02");await process_frame;g._process(0.0);await process_frame
	w.tile_pressed.connect(func(_c):orders+=1);w.ground_command.connect(func(_c):orders+=1)
	var p=Vector2(650,320);var hud:Vector2=g.hud._head.get_global_rect().get_center()
	check(not w._touch_pointer_blocked(p) and w._touch_pointer_blocked(hud),"field and HUD positions verified")
	var pan:Vector3=w.pan
	contact(p,true);drag(p,hud);check(w._touch_rejected and w.pan.is_equal_approx(pan),"single pan entering HUD rejected before movement")
	drag(hud,p+Vector2(35,0));contact(p+Vector2(35,0),false)
	check(w.pan.is_equal_approx(pan) and orders==0,"return into field cannot revive cross-HUD gesture")
	contact(p,true);drag(p,p+Vector2(40,0));contact(p+Vector2(40,0),false)
	check(not w.pan.is_equal_approx(pan) and orders==0,"next fresh drag accepted")
	g._view_action("touch_group");contact(p,true);drag(p,p+Vector2(40,0));check(w._crew_box_pending,"group rectangle starts")
	drag(p+Vector2(40,0),hud);check(w._touch_rejected and not w._crew_box_pending and w.touch_mode=="tap","group crossing HUD cancels immediately")
	drag(hud,p+Vector2(60,40));contact(p+Vector2(60,40),false);check(w.crew_box_indices.is_empty() and orders==0,"group cannot select after crossing")
	w.touch_safe_rect=Rect2(40,12,1224,692);pan=w.pan;contact(p,true);drag(p,Vector2(5,320));drag(Vector2(5,320),p+Vector2(40,0));contact(p+Vector2(40,0),false)
	check(w.pan.is_equal_approx(pan) and orders==0,"single contact crossing safe area rejected")
	await tap(g.hud._touch_keys["touch_camera"]);check(g.hud.touch_camera_menu_open(),"camera menu reachable by touch")
	var popup:PopupMenu=g.hud._touch_camera_menu.get_popup();check(popup.get_item_text(3)=="Жесты и управление","camera help option visible")
	var ticks:int=g.sim.elapsed_ticks;popup.id_pressed.emit(3);popup.hide();await process_frame;g._process(0.0);await process_frame
	check(g.paused and g.pause_menu.visible and g.pause_menu.reading_brief and g.pause_menu._title.text=="ЖЕСТЫ И УПРАВЛЕНИЕ","camera help uses existing pause brief")
	check("Два пальца" in g.pause_menu._brief_text.text and "поворот" in g.pause_menu._brief_text.text and g.sim.elapsed_ticks==ticks,"gesture description and unchanged simulation")
	g.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);check(not g.pause_menu.visible and not g.paused,"Back restores pre-help pause state")
	check(Help.present(sample)=="«Группа»: рамка. «Идти»: на восток.","actual M14 instruction adapted")
	check("«Улучшить»" in g.hud._objective.text and "Нажмите 7" not in g.hud._objective.text,"actual M02 objective uses touch button")
	# Presentation matrix for actual vehicle selection card states; simulation
	# routes themselves are verified by the independent campaign regression.
	g.hud.set_scout_inspection(true,false,false)
	check("«Идти»" in g.hud._scout_status.text and "ПКМ" not in g.hud._scout_status.tooltip_text,"scout card touch action")
	g.hud.set_scout_inspection(true,false,true)
	check("«Идти»" in g.hud._scout_status.text and "экранные стрелки" in g.hud._scout_status.tooltip_text,"airborne scout card touch action")
	g.hud.set_carrier_inspection(true,false)
	check("«Идти»" in g.hud._carrier_label.text and "ПКМ" not in g.hud._carrier_label.tooltip_text,"carrier card touch action")
	g.hud.set_rapid_rider_inspection(true,true,true,false)
	check("«Идти»" in g.hud._rapid_label.text and "ПКМ" not in g.hud._rapid_mode_button.tooltip_text,"rapid rider card touch action")
	check(Help.present(Campaign.PERSONAL_RUBBLE_NOTE).contains("«Убрать»"),"personal rubble instructions adapted")
	print("ANDROID_HELP_BOUNDARY_OK checks=",checks);quit()
