extends CanvasLayer
## Explored map and independently tracked objects. Main-view camera is not dragged by tracking.
signal focus_requested(cell: Vector2i)
signal discovery_pending_changed(pending: bool)

const DESIGN_SIZE := Vector2(194,180)
const DEFAULT_TOOLBAR_RIGHT := 63.0
const MAP_AREA := Rect2(17, 26, 160, 133)
const INK := Color("#07130f")
const LINE := Color("#7dff8d")
const Simulation=preload("res://game/mine_sim.gd")
const NONE:=Vector2i(-1,-1)
const VEHICLE_NAMES:Dictionary={"small_truck":"Малый самосвал","small_digger":"Малый бур","granite_grinder":"Granite Grinder","chrome_crusher":"Chrome Crusher","hover_scout":"Hover Scout","tunnel_scout":"Tunnel Scout","rapid_rider":"Rapid Rider","cargo_carrier":"Cargo Carrier","loader_dozer":"Loader Dozer","small_laser_cutter":"Малый резак","large_laser_cutter":"Большой резак"}
# Hidden chart surfaces intentionally use a lower-contrast palette. A mapped
# cavern is not a discovered floor and gets no contents, alerts or icons.
const CHART_COLORS:Dictionary={"cavern":Color("#477157"),"wall":Color("#69597d"),"dirt":Color("#7c637e"),"hard_rock":Color("#554568"),"solid_rock":Color("#42354f"),"crystal":Color("#537e63"),"ore":Color("#886e53")}
const TILE_NAMES:Dictionary={"floor":"Пол пещеры","base":"Штаб","dirt":"Мягкая порода","wall":"Рыхлая порода","hard_rock":"Твёрдая порода","solid_rock":"Сплошная скала","lava":"Лава","water":"Вода","crystal":"Кристальная жила","ore":"Рудная жила","rubble":"Щебень"}

class RadarSurface extends Control:
	var radar
	func _get_tooltip(at:Vector2)->String:
		return radar._map_tooltip(at) if radar!=null else ""

var panel := RadarSurface.new()
var layout := Rect2()
var sim
var _clock := 0.0
var _font := ThemeDB.fallback_font
var _discovered: Dictionary = {}
var _sweep := 0.0
var _discovery_pending := false
var _toolbar_right := DEFAULT_TOOLBAR_RIGHT
var _ui_mode := "auto"
var _touch_ui:=OS.has_feature("android") or "--touch-test" in OS.get_cmdline_user_args()

const ZOOM_LEVELS := [1.0,1.5,2.2,3.2]
var _zoom_step := 0
var _map_center := Vector2.INF
var _worker_selected := -1
var _selected_vehicle_kind:=""
var _site_selected:=NONE
var _site_kind:=""
var _site_parked:=false
var _tracking := false
var _camera_at := Vector2.INF
var _camera_dir := Vector2.UP
var _track_button:Button
var _minus_button:Button
var _plus_button:Button

func _ready() -> void:
	layer = 11
	panel.radar=self
	add_child(panel)
	panel.size = Vector2(194,222) if _touch_ui else DESIGN_SIZE
	_layout_panel()
	get_viewport().size_changed.connect(_layout_panel)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.draw.connect(_paint)
	panel.gui_input.connect(_pick)
	_minus_button=_control("−","Уменьшить масштаб радара",108,func():_zoom_by(-1))
	_plus_button=_control("+","Увеличить масштаб радара",129,func():_zoom_by(1))
	_track_button=_control("◎","Выберите шахтёра, технику или здание на карте.",150,_toggle_track)
	_update_controls()
	hide()

func _control(label:String,hint:String,x:float,action:Callable)->Button:
	var button:=Button.new()
	button.text=label
	button.tooltip_text=hint
	if _touch_ui:
		button.position=Vector2(9+59*roundi((x-108.0)/21.0),182)
		button.custom_minimum_size=Vector2(56,36)
		button.add_theme_font_size_override("font_size",20)
	else:
		button.position=Vector2(x,5)
		button.custom_minimum_size=Vector2(19,15)
		button.add_theme_font_size_override("font_size",11)
	button.focus_mode=Control.FOCUS_NONE
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("213a32")
	style.border_color=Color("53786a")
	style.set_border_width_all(1)
	for state in ["normal","disabled","hover","pressed"]:
		var fill:=style.duplicate() as StyleBoxFlat
		if state in ["hover","pressed"]:fill.bg_color=Color("41634c")
		button.add_theme_stylebox_override(state,fill)
	button.add_theme_color_override("font_color",LINE)
	button.add_theme_color_override("font_disabled_color",Color("61766b"))
	button.pressed.connect(action)
	panel.add_child(button)
	return button

func _update_controls()->void:
	if _track_button==null:return
	_minus_button.disabled=_zoom_step==0
	_plus_button.disabled=_zoom_step==ZOOM_LEVELS.size()-1
	_track_button.disabled=not _target_position().is_finite()
	_track_button.text="▦" if _tracking else "◎"
	_track_button.tooltip_text="Вернуться к обзорной карте." if _tracking else "Следить за выбранным объектом, не двигая основную камеру."

func set_camera_pose(point:Vector2,direction:Vector2)->void:
	_camera_at=point
	if direction.length_squared()>.0001:_camera_dir=direction.normalized()

func reset_view(clear_survey:=true)->void:
	_worker_selected=-1
	_selected_vehicle_kind=""
	_site_selected=NONE
	_site_kind=""
	_site_parked=false
	_tracking=false
	_map_center=Vector2.INF
	_zoom_step=0
	if clear_survey:clear_discovery()
	_update_controls()

func _worker_position(index:int)->Vector2:
	if sim==null or index<0 or index>=sim.workers.size():return Vector2.INF
	var w:Dictionary=sim.workers[index]
	# ferry_passenger belongs to the sailor, not a second roster entry. His
	# hull stays on the map; only genuinely stowed crew/vehicles are hidden.
	if w.state in ["evacuated","carrier_stowed"]:return Vector2.INF
	var pos:Vector2=w.get("pos",Vector2(w.cell))
	return pos if _visible_cell(Vector2i(pos.round())) else Vector2.INF

func _toggle_track()->void:
	if _tracking:
		_tracking=false
		_zoom_step=0
		_map_center=Vector2.INF
	elif _target_position().is_finite():
		_tracking=true
		_zoom_step=maxi(2,_zoom_step)
	_refresh_map_layout()
	_update_controls()
	panel.queue_redraw()

func _zoom_by(delta:int,anchor:=Vector2.INF)->void:
	if not _tracking and anchor.is_finite():_map_center=anchor
	elif not _tracking and not _map_center.is_finite() and _camera_at.is_finite():_map_center=_camera_at
	_zoom_step=clampi(_zoom_step+delta,0,ZOOM_LEVELS.size()-1)
	_refresh_map_layout()
	_update_controls()
	panel.queue_redraw()

func _visible_cell(cell:Vector2i)->bool:
	return sim!=null and sim.cells.has(cell) and (not sim.fog_enabled or sim.revealed.has(cell))

func _map_point(pos:Vector2)->Vector2:
	return layout.position+(pos+Vector2.ONE*.5)*(layout.size.x/float(sim.width))


func set_ui_scale(mode: String) -> void:
	_ui_mode = mode if mode in ["auto","compact","large"] else "auto"
	_layout_panel()

func set_toolbar_clearance(logical_right_x: float) -> void:
	if is_equal_approx(_toolbar_right,logical_right_x):
		return
	_toolbar_right = maxf(0.0,logical_right_x)
	_layout_panel()

var _touch_safe_rect:=Rect2()
func set_touch_safe_rect(safe:Rect2)->void:
	_touch_safe_rect=safe
	_layout_panel()

func _layout_panel() -> void:
	if not is_inside_tree(): return
	var viewport := get_viewport()
	# Keep radar density based on the usable short side, not ultrawide width.
	# Convert back to local coordinates if embedded in a stretched viewport.
	var stretch := viewport.get_final_transform().get_scale().abs()
	stretch = Vector2(maxf(stretch.x,0.01),maxf(stretch.y,0.01))
	var safe:Rect2=_touch_safe_rect if _touch_safe_rect.has_area() else viewport.get_visible_rect()
	var canvas := safe.size
	var pixels := canvas * stretch
	var preference := 0.88 if _ui_mode == "compact" else 1.15 if _ui_mode == "large" else 1.0
	var diameter := roundf(clampf(clampf(minf(pixels.x,pixels.y)*0.188,128.0,264.0)*preference,120.0,298.0))
	var factor := diameter/DESIGN_SIZE.x
	if _touch_ui:
		# Use logical viewport units, not high-DPI framebuffer pixels; large
		# mobile radar buttons sit under the map, never over map cells.
		var logical_diameter:=clampf(minf(canvas.x*.30,canvas.y*.29)*preference,172.0,282.0)
		panel.scale=Vector2.ONE*logical_diameter/DESIGN_SIZE.x
	else:panel.scale = Vector2.ONE*factor/stretch
	var vertical_margin := clampf(pixels.y*0.016,10.0,18.0)/stretch.y
	var x := _toolbar_right + 10.0/stretch.x
	# At nonstandard tiny sizes prioritize the map, never extend past the viewport.
	panel.position = Vector2(clampf(x,safe.position.x+6.0,maxf(safe.position.x+6.0,safe.end.x-panel.size.x*panel.scale.x-6.0)),safe.position.y+vertical_margin)
	panel.queue_redraw()

func render(active_sim, delta: float) -> void:
	sim = active_sim
	if (_worker_selected>=0 or _site_selected!=NONE) and not _target_position().is_finite():reset_view(false)
	_refresh_map_layout()
	if not visible:return
	_set_discovery_pending(false)
	_sweep = maxf(0.0, _sweep - maxf(delta,0.))
	if _sweep == 0.0 and not _discovered.is_empty():
		_discovered.clear()
		panel.queue_redraw()
	_clock += delta
	if _clock > 0.08:
		_clock = 0.0
		panel.queue_redraw()

func mark_discovery(cells: Array[Vector2i]) -> void:
	if cells.is_empty():return
	# Source is a single genuine breach, never a scan of all visible cells.
	# Another breach replaces this contact instead of building a replay queue.
	_discovered.clear()
	for cell in cells:
		if _visible_cell(cell):_discovered[cell] = true
	_sweep = 2.2 if not _discovered.is_empty() else 0.
	_set_discovery_pending(_sweep>0. and not visible)
	panel.queue_redraw()

func _set_discovery_pending(value:bool)->void:
	if _discovery_pending==value:return
	_discovery_pending=value
	discovery_pending_changed.emit(value)

func clear_discovery() -> void:
	_set_discovery_pending(false)
	_discovered.clear()
	_sweep = 0.0

# PC manual p43: a discovered recharge seam is a map tile of its own.
# This is not a scanner contact; before discovery only a real scan can mark it.
const KNOWN_RECHARGE_INK:=Color("#e8cd56")

func _known_recharge_box(cell:Vector2i)->Rect2:
	if not visible or sim==null or not layout.has_area() or not _visible_cell(cell) or not sim.recharge_cells.has(cell):return Rect2()
	var unit:=layout.size.x/float(sim.width)
	return Rect2(layout.position+Vector2(cell)*unit,Vector2.ONE*unit).intersection(MAP_AREA)

func _known_recharge_hint(cell:Vector2i)->String:
	if not sim is Simulation or not sim.battery_mode:return "Зарядная жила"
	# A reservation, the outward journey and charging itself are not a receipt.
	for w in sim.workers:
		if w.target!=cell:continue
		match w.state:
			"battery_pickup":return "Зарядная жила · шахтёр идёт за разряженным кристаллом"
			"recharge_deliver":return "Зарядная жила · кристалл несут к жиле"
			"recharging":return "Зарядная жила · идёт зарядка"
			"recharge_return":return "Зарядная жила · заряженный кристалл несут на склад"
	return "Зарядная жила · на складе разряженных: %d"%sim.discharged_crystals

const CUT_SEAM_INK:=Color("#e7c792")
const CUT_SEAM_FACE:=Color("#806383")

func _cuttable_seam(cell:Vector2i)->bool:
	return _visible_cell(cell) and sim.cells[cell] in ["wall","dirt"] and not sim.reinforced_walls.has(cell)

# Draw from live, powered sources, not from already surveyed cells.
# Positions are radar-local; no marks are attached to the main world.
const SWEEP_DOT_RADIUS:=0.72
func _survey_sweeps()->Array[Dictionary]:
	var rings:Array[Dictionary]=[]
	if not visible or _tracking or not (sim is Simulation) or not sim.resource_priority.has("station_survey"):return rings
	var pulse:=posmod(int(sim.elapsed_ticks),Simulation.FIELD_SURVEY_CYCLE_TICKS)
	if pulse==0:return rings
	var phase:=float(pulse)/float(Simulation.FIELD_SURVEY_CYCLE_TICKS)
	var unit:=layout.size.x/float(sim.width)
	var clip:=layout.intersection(MAP_AREA).grow(-SWEEP_DOT_RADIUS)
	if unit<=0. or not clip.has_area():return rings
	for p:Vector2i in sim.structures:
		var r:int=sim.geology_radius(p)
		if r>0 and _visible_cell(p):_append_sweep(rings,Vector2(p),r,phase,unit,clip)
	if sim.resource_priority.station_survey.has("mobile"):
		for i in sim.workers.size():
			var r:int=sim._field_survey_radius(sim.workers[i])
			if r>0:
				var pos:=_worker_position(i)
				if pos.is_finite():_append_sweep(rings,pos,r,phase,unit,clip)
	if sim.resource_priority.station_survey.get("parked",false):
		for p:Vector2i in sim.parked_vehicles:
			var r:int=sim.parked_survey_radius(p)
			if r>0:_append_sweep(rings,Vector2(p),r,phase,unit,clip)
	return rings

func _append_sweep(rings:Array[Dictionary],pos:Vector2,reach:int,phase:float,unit:float,clip:Rect2)->void:
	var radius:=float(reach)*phase*unit
	var center:=_map_point(pos)
	var dots:=PackedVector2Array()
	var count:=clampi(ceili(TAU*radius/3.5),12,84)
	for k in count:
		var dot:=center+Vector2.from_angle(TAU*float(k)/float(count))*radius
		if clip.has_point(dot):dots.append(dot)
	if not dots.is_empty():rings.append({"center":center,"radius":radius,"alpha":lerpf(.53,.16,phase),"dots":dots})

func _seam_hatch(box:Rect2)->void:
	var r:=minf(box.size.x,box.size.y)*.31
	if r<.9:return
	panel.draw_line(box.get_center()+Vector2(-r,r),box.get_center()+Vector2(r,-r),CUT_SEAM_INK,1.3,true)

func _paint() -> void:
	var shape := PackedVector2Array([Vector2(12,0),Vector2(181,0),Vector2(194,13),
		Vector2(194,163),Vector2(176,180),Vector2(13,180),Vector2(0,167),Vector2(0,13)])
	panel.draw_colored_polygon(shape, Color("#152a26"))
	shape.append(shape[0])
	panel.draw_polyline(shape, Color("#0a1210"), 5, true)
	panel.draw_polyline(shape, Color("#657168"), 2, true)
	for y in range(10, 178, 3):
		panel.draw_line(Vector2(9,y),Vector2(185,y),Color(0.54,0.64,0.55,0.045))
	panel.draw_rect(MAP_AREA.grow(6.0), Color("#263b34"))
	panel.draw_rect(MAP_AREA.grow(4.0), Color("#050a07"))
	panel.draw_rect(MAP_AREA.grow(1.0), Color("#496956"))
	panel.draw_rect(MAP_AREA, INK)
	panel.draw_string(_font, Vector2(17,16), "СЛЕЖЕНИЕ" if _tracking else "РАДАР", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, LINE)
	panel.draw_circle(Vector2(173,15), 2.4, Color("#9ff371"))
	for pin in [Vector2(9,16),Vector2(185,16),Vector2(9,166),Vector2(181,174)]:
		panel.draw_circle(pin,3.8,Color("#13201c"))
		panel.draw_circle(pin,2.4,Color("#76816c"))
		panel.draw_line(pin - Vector2(1.5,-1),pin + Vector2(1.5,-1),Color("#394239"))
	for x in range(20, 72, 6):
		panel.draw_line(Vector2(x,167),Vector2(x+2,170),Color("#425749"),2)
	if sim == null or sim.width < 1:
		return
	var unit: float = layout.size.x / float(sim.width)
	var color := {"dirt":Color("#9979b1"),"wall":Color("#744f8d"),"floor":Color("#39314e"),"base":Color("#857b8f"),
		"rubble":Color("#695a66"),"hard_rock":Color("#62516f"),"solid_rock":Color("#352a51"),
		"lava":Color("#f25c37"),"water":Color("#3481aa"),"crystal":Color("#a5ff58"),"ore":Color("#ad743f")}
	panel.draw_rect(layout.intersection(MAP_AREA),Color("#301b2b"))
	var seam_visible:=false
	var scanner_key:=false
	var cracking: Variant = sim.get("erosion_cracks")
	var drains: Variant = sim.get("slug_drains")
	var slips: Variant = sim.get("collapse_sources")
	var ceiling: Variant = sim.get("ceiling_hazards")
	var debris: Variant = sim.get("rubble_depth")
	var hq: Variant = sim.get("hq_cell")
	var recovered: bool = sim.get("recovered_hq") == true
	for p in sim.cells:
		var cell := Rect2(layout.position + Vector2(p)*unit, Vector2.ONE*unit).intersection(MAP_AREA)
		if not cell.has_area():continue
		if sim.fog_enabled and not sim.revealed.has(p):
			var hidden:=_survey_surface(p)
			if not hidden.is_empty():panel.draw_rect(cell,CHART_COLORS[hidden])
			continue
		var tint: Color = color.get(sim.cells[p],Color("#294d36"))
		if debris is Dictionary and debris.has(p):
			tint = tint.lerp(Color("#f0af72"),0.22 * float(debris[p]))
		if _discovered.has(p):
			tint = tint.lerp(Color("#bbff9a"),clampf(_sweep / 2.2,0.0,1.0) * 0.76)
		panel.draw_rect(cell, tint)
		if sim.recharge_cells.has(p):
			var known_box:=_known_recharge_box(p)
			if known_box.has_area():panel.draw_rect(known_box,KNOWN_RECHARGE_INK)
		if _cuttable_seam(p):
			_seam_hatch(cell)
			seam_visible=true
		if slips is Dictionary and slips.has(p) and slips[p].warning:
			panel.draw_rect(cell, Color("#ff9354"), false, maxf(1.0, unit * 0.26))
		if sim.structures.has(p):
			panel.draw_rect(cell.grow(-minf(.6,minf(cell.size.x,cell.size.y)*.25)),Color("#edf3dc"))
		if sim.roads.has(p):
			panel.draw_circle(cell.get_center(),maxf(0.7,unit*0.27),LINE)
		if sim.reinforced_walls.has(p):panel.draw_rect(cell,Color("#e4c96e"),false,1.)
		if cracking is Dictionary and cracking.has(p):
			panel.draw_rect(cell, Color("#714537"))
			var center := cell.get_center()
			var reach := maxf(0.7, unit * 0.34)
			var crack := PackedVector2Array([center + Vector2(-reach, -reach), center + Vector2(reach * 0.22, -reach * 0.18), center + Vector2(-reach * 0.18, reach * 0.12), center + Vector2(reach, reach)])
			panel.draw_polyline(crack, Color("#ffe096"), maxf(1.0, unit * 0.14), true)
		if drains is Dictionary and drains.has(p) and float(drains[p]) > 0:
			panel.draw_rect(cell, Color("#bd83ff"), false, maxf(1.0, unit * 0.13))
		if _active_ceiling_warning(ceiling, p):
			var center := cell.get_center()
			var reach := clampf(unit * 0.38, 2.0, 4.5)
			var caret := PackedVector2Array([center + Vector2(-reach, reach * 0.5), center + Vector2(0, -reach), center + Vector2(reach, reach * 0.5)])
			panel.draw_polyline(caret, Color("#422717"), 2.8, true)
			panel.draw_polyline(caret, Color("#ffd36a"), 1.4, true)

		if hq is Vector2i and p == hq:
			var center := cell.get_center()
			var d := maxf(2.5, unit * 0.52)
			var marker := Color("#9ff9bc") if recovered else Color("#ffe28f")
			panel.draw_rect(Rect2(center - Vector2.ONE * d, Vector2.ONE * d * 2), marker, false, 1.4)
			panel.draw_line(center + Vector2.UP * d * 0.55, center + Vector2.DOWN * d * 0.55, marker, 1.4)
			panel.draw_line(center + Vector2.LEFT * d * 0.55, center + Vector2.RIGHT * d * 0.55, marker, 1.4)

	for ring in _survey_sweeps():
		var ink:=Color(.67,.89,.82,ring.alpha)
		for dot:Vector2 in ring.dots:panel.draw_circle(dot,SWEEP_DOT_RADIUS,ink)
	# Geological scan contacts are metadata; never query hidden cells for terrain here.
	if sim is Object and sim.has_method("geology_contacts"):
		var contacts: Dictionary = sim.geology_contacts()
		for position in contacts:
			if not (position is Vector2i) or position.x < 0 or position.y < 0 or position.x >= sim.width or position.y >= sim.height:
				continue
			var kind: String = contacts[position]
			if kind not in ["ore", "crystal", "recharge"]:
				continue
			var point := layout.position + (Vector2(position) + Vector2.ONE * 0.5) * unit
			if not MAP_AREA.grow(-3.).has_point(point):continue
			var radius := clampf(unit * 0.28, 1.5, 3.2)
			_draw_contact(point, radius, kind)
		if not contacts.is_empty() and not _tracking:
			scanner_key=true
			panel.draw_rect(Rect2(15,163,164,12),Color("#152a26"))
			for legend in [[21,"crystal","Крист."],[77,"ore","Руда"],[122,"recharge","Заряд"]]:
				_draw_contact(Vector2(legend[0],169),2.3,legend[1])
				panel.draw_string(_font,Vector2(legend[0]+7,173),legend[2],HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("#caddcf"))

	# Reuse unused bezel space; never cover selection/tracking or the scanner key.
	if seam_visible and not scanner_key and not _tracking:
		panel.draw_rect(Rect2(15,162,165,14),Color("#152a26"))
		var chip:=Rect2(19,164,13,11)
		panel.draw_rect(chip,CUT_SEAM_FACE);_seam_hatch(chip)
		panel.draw_string(_font,Vector2(38,174),"Порода под бур",HORIZONTAL_ALIGNMENT_LEFT,136,15,Color("#eee9d9"))
	for i in sim.workers.size():
		var coord:=_worker_position(i)
		if not coord.is_finite():continue
		var point:=_map_point(coord)
		if not MAP_AREA.grow(-4.).has_point(point):continue
		var radius:=clampf(unit*.27,1.5,3.8)
		if i==_worker_selected:
			panel.draw_circle(point,radius+2.6,Color("#04262a"))
			panel.draw_circle(point,radius+2.,Color("#9bece2"),false,1.25,true)
		if str(sim.workers[i].get("vehicle","")).is_empty():
			panel.draw_circle(point,radius,Color("#ffe98a"))
		else:
			panel.draw_colored_polygon(PackedVector2Array([point+Vector2.UP*radius,point+Vector2.RIGHT*radius,point+Vector2.DOWN*radius,point+Vector2.LEFT*radius]),Color("#82d1f6"))
	for cell in sim.stranded:
		var point:=_map_point(Vector2(cell))
		if _visible_cell(cell) and MAP_AREA.grow(-3.).has_point(point):
			panel.draw_circle(point,clampf(unit*.26,1.35,3.2),Color("#ff6658"))
	for cell in sim.parked_vehicles:
		var point:=_map_point(Vector2(cell))
		if _visible_cell(cell) and MAP_AREA.grow(-4.).has_point(point):
			var d:=clampf(unit*.29,2.1,4.0)
			panel.draw_rect(Rect2(point-Vector2.ONE*d,Vector2.ONE*d*2.), Color("#82d1f6"),false,1.35)
	if _site_selected!=NONE and _target_position().is_finite():
		var marker:=_map_point(Vector2(_site_selected))
		if MAP_AREA.grow(-5.).has_point(marker):
			var radius:=clampf(unit*.50,3.8,8.0)
			panel.draw_circle(marker,radius,Color("#67e6da"),false,1.55,true)
	if _camera_at.is_finite():
		var point:=_map_point(_camera_at)
		if MAP_AREA.grow(-8.).has_point(point):
			var side:=Vector2(-_camera_dir.y,_camera_dir.x)
			var arrow:=PackedVector2Array([point+_camera_dir*7.,point-_camera_dir*4.+side*3.4,point-_camera_dir*4.-side*3.4])
			panel.draw_colored_polygon(arrow,Color("#c1f8f6"))

	var monsters: Variant = sim.get("monsters")
	if monsters is Array:
		for monster in monsters:
			if not (monster is Dictionary) or monster.get("state") == "gone":
				continue
			var cell: Variant = monster.get("cell")
			if not (cell is Vector2i) or (sim.fog_enabled and not sim.revealed.has(cell)):
				continue
			var center := layout.position + (Vector2(cell) + Vector2.ONE * 0.5) * unit
			if not MAP_AREA.grow(-6.).has_point(center):continue
			var d := clampf(unit * 0.4,2.2,5.4)
			var points := PackedVector2Array([center + Vector2.UP * d, center + Vector2.RIGHT * d, center + Vector2.DOWN * d, center + Vector2.LEFT * d, center + Vector2.UP * d])
			var kind: String = monster.get("kind", "rock")
			if kind == "ice":
				panel.draw_rect(Rect2(center - Vector2.ONE * d * 0.75, Vector2.ONE * d * 1.5), Color("#93dcff"), false, 1.3)
				panel.draw_line(center - Vector2.ONE * d * 0.52, center + Vector2.ONE * d * 0.52, Color("#d0efff"), 1.0, true)
				panel.draw_line(center + Vector2(-1, 1) * d * 0.52, center + Vector2(1, -1) * d * 0.52, Color("#d0efff"), 1.0, true)
			elif kind == "bat":
				var wings := PackedVector2Array([center + Vector2(-d,-d*0.4), center + Vector2(-d*0.5,-d*0.3), center + Vector2(-d*0.18,d*0.2), center + Vector2(0,-d*0.1), center + Vector2(d*0.18,d*0.2), center + Vector2(d*0.5,-d*0.3), center + Vector2(d,-d*0.4)])
				panel.draw_polyline(wings, Color("#bfb7dc"), 1.15, true)
			elif kind == "slug":
				var body := PackedVector2Array([center + Vector2(-d, 0), center + Vector2(-d * 0.4, -d * 0.56), center + Vector2(d * 0.5, -d * 0.56), center + Vector2(d, 0), center + Vector2(d * 0.5, d * 0.56), center + Vector2(-d * 0.4, d * 0.56), center + Vector2(-d, 0)])
				panel.draw_polyline(body, Color("#c2f47a"), 1.35, true)
				panel.draw_circle(center + Vector2.RIGHT * d * 0.42, 0.85, Color("#eaffb4"))
			elif kind == "lava":
				var triangle := PackedVector2Array([center + Vector2.UP * d, center + Vector2(d, d * 0.8), center + Vector2(-d, d * 0.8), center + Vector2.UP * d])
				panel.draw_polyline(triangle, Color("#ff8a40"), 1.4, true)
				if monster.get("state") == "roaming":
					panel.draw_circle(center + Vector2.DOWN * d * 0.27, maxf(0.7, unit * 0.14), Color("#ffe090"))
			else:
				panel.draw_polyline(points, Color("#fa8be9"), 1.4, true)
			if monster.get("state") == "roaming" and kind == "rock":
				panel.draw_circle(center, maxf(0.7, unit * 0.14), Color("#ffdafa"))

	if _tracking:
		panel.draw_rect(Rect2(15,162,165,14),Color("#152a26"))
		panel.draw_string(_font,Vector2(19,173),_target_title(),HORIZONTAL_ALIGNMENT_LEFT,155,11,LINE)

func _target_position()->Vector2:
	if _worker_selected>=0:
		var pos:=_worker_position(_worker_selected)
		if pos.is_finite() and not _selected_vehicle_kind.is_empty() and sim.workers[_worker_selected].get("vehicle","")!=_selected_vehicle_kind:return Vector2.INF
		return pos
	if _site_selected==NONE or not _visible_cell(_site_selected):return Vector2.INF
	var records:Dictionary=sim.parked_vehicles if _site_parked else sim.structures
	return Vector2(_site_selected) if records.get(_site_selected,{}).get("kind","")==_site_kind else Vector2.INF

func _vehicle_label(kind:String)->String:
	return str(VEHICLE_NAMES.get(kind,"Техника"))

func _building_label(kind:String)->String:
	return "Склад инструментов" if kind=="tool_store" else str(Simulation.BUILDINGS.get(kind,"Здание"))

func _worker_label(index:int)->String:
	var vehicle:String=sim.workers[index].get("vehicle","")
	if vehicle=="rapid_rider" and sim.workers[index].get("ferry_passenger",false):return _vehicle_label(vehicle)+" · пассажир"
	return _vehicle_label(vehicle) if not vehicle.is_empty() else "Шахтёр %d"%(index+1)

func _target_title()->String:
	if _worker_selected>=0:return _worker_label(_worker_selected)
	if _site_parked:return _vehicle_label(_site_kind)
	return _building_label(_site_kind)

func _hit_worker(point:Vector2,unit:float)->int:
	var closest:=-1
	var distance:=minf(4.5,maxf(2.,unit*.45))
	for i in sim.workers.size():
		var world_pos:=_worker_position(i)
		if not world_pos.is_finite():continue
		var candidate:=_map_point(world_pos)
		if MAP_AREA.has_point(candidate) and candidate.distance_to(point)<distance:
			distance=candidate.distance_to(point)
			closest=i
	return closest

func _survey_surface(cell:Vector2i)->String:
	return sim.surveyed_terrain(cell) if sim is Object and sim.has_method("surveyed_terrain") else ""

func _map_tooltip(point:Vector2)->String:
	if sim==null or not visible or not MAP_AREA.has_point(point) or not layout.has_point(point):return ""
	var unit:=layout.size.x/float(sim.width)
	if unit<=0.:return ""
	var cell:=Vector2i(((point-layout.position)/unit).floor())
	if not _visible_cell(cell):
		var sample:=_survey_surface(cell)
		return "" if sample.is_empty() else ("По сканеру: скрытая полость" if sample=="cavern" else "По сканеру: "+str(TILE_NAMES.get(sample,"")).to_lower())
	var worker:=_hit_worker(point,unit)
	if worker>=0:return _worker_label(worker)
	if sim.parked_vehicles.has(cell):
		return _vehicle_label(sim.parked_vehicles[cell].kind)+(" · стоянка · сканер работает" if sim is Simulation and sim.parked_survey_radius(cell)>0 else " · стоянка")
	if sim.structures.has(cell):
		var b:Dictionary=sim.structures[cell]
		return _building_label(b.kind)+(" · в сети" if b.powered else " · без питания")
	if sim.recharge_cells.has(cell):return _known_recharge_hint(cell)
	if sim.roads.has(cell):return "Энергопуть"+(" · в сети" if sim.roads[cell] else " · без питания")
	var title:String=str(TILE_NAMES.get(sim.cells[cell],""))
	if _cuttable_seam(cell):return title+" · можно бурить (1)"
	return title+(" · укреплена" if sim.reinforced_walls.has(cell) else "")

func _active_ceiling_warning(hazards: Variant, tile: Vector2i) -> bool:
	if not (hazards is Dictionary) or (sim.fog_enabled and not sim.revealed.has(tile)):
		return false
	var hazard: Variant = hazards.get(tile)
	return hazard is Dictionary and hazard.get("warning", false) == true and hazard.get("done", false) == false


func _draw_contact(point: Vector2, radius: float, kind: String) -> void:
	panel.draw_circle(point, radius+1.15, Color("#102027"))
	match kind:
		"crystal":
			panel.draw_colored_polygon(PackedVector2Array([point+Vector2.UP*radius,
				point+Vector2.RIGHT*radius,point+Vector2.DOWN*radius,point+Vector2.LEFT*radius]),Color("#72ffb7"))
		"ore":
			panel.draw_rect(Rect2(point-Vector2.ONE*radius*.7,Vector2.ONE*radius*1.4),Color("#ffcf76"))
		"recharge":
			panel.draw_circle(point, radius, Color("#d0a6ff"), false, 1.0, true)

func _refresh_map_layout() -> void:
	if sim == null or sim.width < 1 or sim.height < 1:
		layout=Rect2()
		return
	var unit:=minf(MAP_AREA.size.x/sim.width, MAP_AREA.size.y/sim.height)*float(ZOOM_LEVELS[_zoom_step])
	var map_size:=Vector2(sim.width,sim.height)*unit
	var center:=Vector2(sim.width-1,sim.height-1)*.5
	if _tracking:center=_target_position()
	elif _zoom_step>0 and _map_center.is_finite():center=_map_center
	var offset:=MAP_AREA.get_center()-(center+Vector2.ONE*.5)*unit
	if not _tracking:
		for axis in 2:
			if map_size[axis]>MAP_AREA.size[axis]:
				offset[axis]=clampf(offset[axis],MAP_AREA.end[axis]-map_size[axis],MAP_AREA.position[axis])
			else:offset[axis]=MAP_AREA.get_center()[axis]-map_size[axis]*.5
	layout=Rect2(offset,map_size)

func _pick(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed) or sim==null or not MAP_AREA.has_point(event.position):return
	var unit:=layout.size.x/float(sim.width)
	if unit<=0.:return
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		_zoom_by(1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1,(event.position-layout.position)/unit-Vector2.ONE*.5)
		panel.accept_event()
		return
	if event.button_index!=MOUSE_BUTTON_LEFT or not layout.has_point(event.position):return
	var cell:=Vector2i(((event.position-layout.position)/unit).floor())
	if not _visible_cell(cell):
		panel.accept_event()
		return
	var nearest:=_hit_worker(event.position,unit)
	if nearest>=0 or sim.parked_vehicles.has(cell) or sim.structures.has(cell):
		_worker_selected=nearest
		_selected_vehicle_kind=str(sim.workers[nearest].get("vehicle","")) if nearest>=0 else ""
		_site_selected=NONE if nearest>=0 else cell
		_site_parked=nearest<0 and sim.parked_vehicles.has(cell)
		_site_kind="" if nearest>=0 else str((sim.parked_vehicles if _site_parked else sim.structures)[cell].kind)
		_refresh_map_layout()
		_update_controls()
		panel.queue_redraw()
	focus_requested.emit(cell)
	panel.accept_event()
