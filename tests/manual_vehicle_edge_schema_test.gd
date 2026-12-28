extends SceneTree
# Native F5 captures are read only. Negative variants are detached parser
# probes, never restored to a live campaign or counted as gameplay.
const Save=preload("res://game/mission_save.gd")
const Sim=preload("res://game/mine_sim.gd")
const DRY=["small_digger","granite_grinder","small_truck","hover_scout","loader_dozer","chrome_crusher","small_laser_cutter","large_laser_cutter"]
func _initialize():call_deferred("go")
func ok(slot:Dictionary)->bool:return not Save._prepare(slot).is_empty()
func go():
	var a:=OS.get_cmdline_user_args()
	var slot:=Save.read_slot();assert(not slot.is_empty() and ok(slot))
	var q:Dictionary=slot.state;var restored:=Sim.new()
	assert(Save.restore(restored,slot) and restored.workers==q.workers and restored.elapsed_ticks==q.elapsed_ticks and restored.revealed==q.revealed and restored.piles==q.piles and restored.crystals==q.crystals and restored.ore==q.ore)
	var n:int=q.workers.find_custom(func(w):return (w.vehicle in DRY or w.vehicle=="tunnel_scout") and w.state=="direct_move" and not w.path.is_empty() and w.pos!=Vector2(w.cell))
	if "other" in a:
		print("MANUAL_VEHICLE_EDGE_SCHEMA_OK ordinary history ",slot.mission_id," tick=",q.elapsed_ticks," exact restore");quit();return
	assert(n>=0)
	var w:Dictionary=q.workers[n];var flight:bool=w.vehicle=="tunnel_scout";var anchor:Vector2i=w.cell
	var ahead:=Sim.partial_edge_neighbor(anchor,w.pos)
	assert(ahead!=Sim.NONE)
	var reverse:bool=w.path.front()==anchor
	if "reverse" in a:assert(reverse)
	if "forward" in a:assert(not reverse and w.path.front()==ahead)
	if "flight" in a:assert(flight)
	if "dry" in a:assert(not flight)
	if "water" in a:assert(q.cells[ahead]=="water" or q.cells[anchor]=="water")
	if "lava" in a:assert(q.cells[ahead]=="lava" or q.cells[anchor]=="lava")
	var checked:=0
	# Older forward slots keep their exact route and also serve as a
	# detached legitimate geometric reverse to test compatibility.
	var basis:=slot.duplicate(true)
	if not reverse:
		basis.state.workers[n].path=[anchor];basis.state.workers[n].target=anchor
		assert(ok(basis),"valid detached reverse from physical forward edge")
	for flaw in ["center","diagonal","whole_cell","beyond","nan","duplicate","endpoint","hidden_anchor","hidden_ahead","noncardinal_tail","wrong_terrain","wrong_anchor_terrain"]:
		if flaw in ["hidden_anchor","hidden_ahead"] and not q.fog_enabled:continue
		var x:=basis.duplicate(true);var v:Dictionary=x.state.workers[n]
		match flaw:
			"center":v.pos=Vector2(anchor)
			"diagonal":v.pos=Vector2(anchor)+Vector2(.25,.25)
			"whole_cell":v.pos=Vector2(ahead)
			"beyond":v.pos=Vector2(anchor)+1.2*Vector2(ahead-anchor)
			"nan":v.pos=Vector2(NAN,0.)
			"duplicate":v.path=[anchor,anchor];v.target=anchor
			"endpoint":v.path=[anchor];v.target=ahead
			"hidden_anchor":x.state.revealed.erase(anchor)
			"hidden_ahead":x.state.revealed.erase(ahead)
			"noncardinal_tail":
				var far:Vector2i=x.state.cells.keys().filter(func(c):return c!=anchor and (c-anchor).length_squared()>1 and (not q.fog_enabled or q.revealed.has(c)) and q.cells[c] in (["floor","base","rubble","water","lava"] if flight else ["floor","base","rubble"]))[0]
				v.path=[anchor,far];v.target=far
			"wrong_terrain":x.state.cells[ahead]="wall" if flight else "water"
			"wrong_anchor_terrain":x.state.cells[anchor]="wall" if flight else "lava"
		assert(not ok(x),flaw);checked+=1
	print("MANUAL_VEHICLE_EDGE_SCHEMA_OK actual ",slot.mission_id," ",w.vehicle," tick=",q.elapsed_ticks," pos=",w.pos," anchor=",anchor," ahead=",ahead," reverse=",reverse," terrain=",q.cells[anchor],"/",q.cells[ahead]," negatives=",checked);quit()
