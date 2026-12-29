extends SceneTree
# Test the production Viewport touch path, real M02 and y=0 terrain anchor.
# A pair's two per-finger events are coalesced before the next frame.
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
const Save:=preload("res://game/mission_save.gd")
var g:Node
var w:Node
var orders:=0
var checks:=0
func _initialize()->void:call_deferred("_test")
func check(ok:bool,what:String)->void:
	if not ok:
		push_error("TWIST_TEST_FAILED "+what)
		quit(1)
		assert(false,what)
	checks+=1
func contact(index:int,p:Vector2,pressed:bool,canceled:=false)->void:
	var e:=InputEventScreenTouch.new()
	e.index=index;e.position=p;e.pressed=pressed;e.canceled=canceled
	root.push_input(e,true)
func drag(index:int,p:Vector2,prior:Vector2)->void:
	var e:=InputEventScreenDrag.new()
	e.index=index;e.position=p;e.relative=p-prior
	root.push_input(e,true)
func positions(mid:Vector2,span:float,heading:float)->PackedVector2Array:
	var offset:=Vector2.from_angle(heading)*(span*.5)
	return PackedVector2Array([mid-offset,mid+offset])
func start_pair(mid:Vector2,span:float,angle:float)->PackedVector2Array:
	var p:=positions(mid,span,angle)
	contact(4,p[0],true);contact(9,p[1],true)
	return p
func move_pair(prior:PackedVector2Array,mid:Vector2,span:float,angle:float)->PackedVector2Array:
	var p:=positions(mid,span,angle)
	drag(4,p[0],prior[0]);drag(9,p[1],prior[1])
	return p
func end_pair(p:PackedVector2Array)->void:
	contact(9,p[1],false);contact(4,p[0],false)
func bearing()->float:return w.orbit
func ground(p:Vector2)->Vector3:return w._touch_ground(p)
func distance_to_focus()->float:return w.cam.global_position.distance_to(w.center+w.pan)
func frame_camera()->void:
	w._frame_board(g.sim)
	w._zoom_scale(1.25)
	w.render(g.sim,0.)
func _test()->void:
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false);g.completed=Campaign.PLAYABLE.keys()
	g.menu.mission_selected.emit("m02")
	await process_frame
	w=g.world
	w.touch_modal=false
	w.tile_pressed.connect(func(_p):orders+=1)
	w.ground_command.connect(func(_p):orders+=1)
	w.miner_pressed.connect(func(_i):orders+=1)
	w.vehicle_pressed.connect(func(_i):orders+=1)
	var mid:=Vector2(650,275)
	var state:=Save.capture(g.current_id,g.sim)
	frame_camera()
	var yaw:=bearing()
	var anchor:=ground(mid)
	var optical:=distance_to_focus()
	var p:=start_pair(mid,90,0.0)
	p=move_pair(p,mid,130,0.0);await process_frame;await process_frame
	check(absf(angle_difference(yaw,bearing()))<.001,"pinch must not rotate")
	check(distance_to_focus()<optical*.75,"pinch zooms optically")
	check(w.cam.unproject_position(anchor).distance_to(mid)<.15,"pinch anchored")
	end_pair(p)
	check(orders==0,"no order after pinch")
	frame_camera()
	yaw=bearing();anchor=ground(mid);optical=distance_to_focus()
	var probe:=anchor+Vector3(1,0,0)
	var projected_angle:float=(w.cam.unproject_position(probe)-w.cam.unproject_position(anchor)).angle()
	p=start_pair(mid,105,0.0)
	p=move_pair(p,mid,105,deg_to_rad(35));await process_frame;await process_frame
	check(angle_difference(yaw,bearing())>deg_to_rad(32),"clockwise twist rotates same direction")
	var now_angle:float=(w.cam.unproject_position(probe)-w.cam.unproject_position(anchor)).angle()
	check(angle_difference(projected_angle,now_angle)>0.0,"map screen projection actually rotates clockwise")
	check(absf(distance_to_focus()-optical)<.025,"twist pure: unchanged optical scale")
	check(w.cam.unproject_position(anchor).distance_to(mid)<.15,"twist anchored")
	p=move_pair(p,mid,105,deg_to_rad(-25));await process_frame;await process_frame
	check(angle_difference(yaw,bearing())<deg_to_rad(-22),"reverse twist")
	check(w.cam.unproject_position(anchor).distance_to(mid)<.15,"reverse anchored")
	end_pair(p)
	frame_camera()
	yaw=bearing();anchor=ground(mid);optical=distance_to_focus()
	p=start_pair(mid,105,0.0)
	var moved:=mid+Vector2(35,25)
	p=move_pair(p,moved,132,deg_to_rad(27));await process_frame;await process_frame
	check(angle_difference(yaw,bearing())>deg_to_rad(24),"combined rotates")
	check(distance_to_focus()<optical*.85,"combined zooms")
	check(w.cam.unproject_position(anchor).distance_to(moved)<.2,"combined anchors moving centroid")
	contact(9,p[1],false)
	var after_yaw:=bearing();var after_zoom:float=w.zoom;var after_pan:Vector3=w.pan
	drag(4,p[0]+Vector2(30,8),p[0]);await process_frame;await process_frame
	check(is_equal_approx(after_yaw,bearing()) and is_equal_approx(after_zoom,w.zoom) and after_pan.is_equal_approx(w.pan),"one finger after pair cannot jump or order")
	contact(4,p[0]+Vector2(30,8),false)
	check(orders==0,"combined release suppresses orders")
	frame_camera()
	yaw=bearing();anchor=ground(mid);optical=distance_to_focus()
	p=start_pair(mid,100,deg_to_rad(179))
	p=move_pair(p,mid,100,deg_to_rad(-171));await process_frame;await process_frame
	check(angle_difference(yaw,bearing())>deg_to_rad(7) and angle_difference(yaw,bearing())<deg_to_rad(11),"angle wrap shortest direction")
	check(absf(distance_to_focus()-optical)<.025,"wrap preserves optical scale")
	p=move_pair(p,mid,4,0.0);await process_frame;await process_frame
	after_yaw=bearing();after_zoom=w.zoom
	p=move_pair(p,mid,100,deg_to_rad(155));await process_frame;await process_frame
	check(is_equal_approx(after_yaw,bearing()) and is_equal_approx(after_zoom,w.zoom),"tiny span rebase no jump")
	p=move_pair(p,mid,100,deg_to_rad(-25));await process_frame;await process_frame
	check(is_equal_approx(after_yaw,bearing()) and is_equal_approx(after_zoom,w.zoom),"crossed span no 180-degree snap")
	end_pair(p)
	frame_camera()
	w._rotate_orbit(angle_difference(bearing(),PI-.08))
	yaw=bearing();anchor=ground(mid)
	p=start_pair(mid,100,0.0)
	p=move_pair(p,mid,100,deg_to_rad(16));await process_frame;await process_frame
	check(bearing() < -2.8 and angle_difference(yaw,bearing())>deg_to_rad(12),"camera yaw wraps through PI without jump")
	check(w.cam.unproject_position(anchor).distance_to(mid)<.15,"camera seam anchored")
	end_pair(p)
	frame_camera()
	yaw=bearing();optical=distance_to_focus();anchor=ground(mid)
	p=start_pair(mid,100,0.0)
	p=move_pair(p,mid,100,deg_to_rad(.7));await process_frame;await process_frame
	check(is_equal_approx(yaw,bearing()),"angular noise deadzone")
	p=move_pair(p,mid+Vector2(30,15),100,deg_to_rad(.7));await process_frame;await process_frame
	check(is_equal_approx(yaw,bearing()) and absf(distance_to_focus()-optical)<.025,"two finger translation no false twist or zoom")
	check(w.cam.unproject_position(anchor).distance_to(mid+Vector2(30,15))<.2,"translate anchored")
	contact(15,mid+Vector2(12,-40),true);await process_frame
	after_yaw=bearing();after_zoom=w.zoom;after_pan=w.pan
	contact(15,mid+Vector2(12,-40),false);await process_frame
	check(is_equal_approx(after_yaw,bearing()) and is_equal_approx(after_zoom,w.zoom) and after_pan.is_equal_approx(w.pan),"third finger add/remove no jump")
	contact(9,p[1],false,true)
	drag(4,p[0]+Vector2(50,5),p[0]);await process_frame;await process_frame
	contact(4,p[0]+Vector2(50,5),false)
	check(is_equal_approx(after_yaw,bearing()) and is_equal_approx(after_zoom,w.zoom) and after_pan.is_equal_approx(w.pan),"canceled sequence cannot move")
	check(orders==0,"canceled sequence no order")
	frame_camera()
	yaw=bearing();after_zoom=w.zoom;after_pan=w.pan
	var hud:Vector2=g.hud._head.get_global_rect().get_center()
	contact(4,mid,true);contact(9,hud,true)
	drag(4,mid+Vector2(30,20),mid);drag(9,hud+Vector2(30,-20),hud);await process_frame;await process_frame
	contact(4,mid+Vector2(30,20),false);contact(9,hud+Vector2(30,-20),false)
	check(is_equal_approx(yaw,bearing()) and is_equal_approx(after_zoom,w.zoom) and after_pan.is_equal_approx(w.pan),"HUD-origin pair rejected")
	p=start_pair(mid,100,0.0)
	drag(9,hud,p[1]);await process_frame;await process_frame
	contact(9,hud,false);contact(4,p[0],false)
	check(is_equal_approx(yaw,bearing()) and is_equal_approx(after_zoom,w.zoom) and after_pan.is_equal_approx(w.pan),"pair entering HUD rejected")
	w.touch_safe_rect=Rect2(50,10,1220,690)
	contact(4,mid,true);contact(9,Vector2(5,250),true)
	drag(4,mid+Vector2(30,20),mid);drag(9,Vector2(30,270),Vector2(5,250));await process_frame
	contact(4,mid+Vector2(30,20),false);contact(9,Vector2(30,270),false)
	check(is_equal_approx(yaw,bearing()) and is_equal_approx(after_zoom,w.zoom) and after_pan.is_equal_approx(w.pan),"outside safe area pair rejected")
	frame_camera()
	yaw=bearing()
	var native_start:=positions(mid,100,0.0)
	var native_end:=positions(mid+Vector2(12,6),126,deg_to_rad(20))
	for j in 2:
		var e:=InputEventScreenTouch.new()
		e.index=j;e.pressed=true;e.position=native_start[j]
		Input.parse_input_event(e)
	Input.flush_buffered_events();await process_frame
	for j in 2:
		var e:=InputEventScreenDrag.new()
		e.index=j;e.position=native_end[j];e.relative=native_end[j]-native_start[j]
		Input.parse_input_event(e)
	Input.flush_buffered_events();await process_frame;await process_frame
	check(angle_difference(yaw,bearing())>deg_to_rad(17),"Input.parse_input_event simultaneous native GUI emulation twist")
	for j in 2:
		var e:=InputEventScreenTouch.new()
		e.index=j;e.position=native_end[j];e.pressed=false
		Input.parse_input_event(e)
	Input.flush_buffered_events();await process_frame
	check(orders==0 and Save.capture(g.current_id,g.sim)==state,"all gestures leave simulation untouched")
	frame_camera()
	p=start_pair(mid,100,0.0);p=move_pair(p,mid+Vector2(12,10),130,deg_to_rad(29));await process_frame;await process_frame;end_pair(p)
	check(g._save_current_mission(),"camera can save after combined gesture")
	var slot:=Save.read_slot()
	check(not slot.manual_focus.is_empty() and is_equal_approx(slot.manual_orbit,w.orbit) and is_equal_approx(slot.manual_zoom,w.zoom),"existing save fields contain combined camera")
	check(slot.manual_focus.at.is_equal_approx(w.center+w.pan),"camera anchor saved")
	var qa:=FileAccess.open("user://twist_qa_projection.bin",FileAccess.WRITE)
	qa.store_var({"a":w.cam.unproject_position(Vector3(5,0,4)),"b":w.cam.unproject_position(Vector3(7,0,3))});qa.close()
	print("ANDROID_TWIST_CAMERA_OK checks=",checks," final_orbit=",w.orbit," final_zoom=",w.zoom)
	quit()
