extends SceneTree
# UI preview should not flood the whole electrical graph for static frames; the command is authoritative.
class Probe extends "res://game/mine_sim.gd":
	var scans:=0
	func can_reclaim_training_road(cell:Vector2i)->bool:
		scans+=1
		return super.can_reclaim_training_road(cell)
func _initialize():
	var s=Probe.new()
	s.load_mission(preload("res://missions/campaign.gd").mission("t03"))
	var road:=Vector2i(3,3);var pad:=Vector2i(4,3)
	s.action_at(s.base,"upgrade");s.action_at(road,"road")
	for i in 2000:
		if s.roads.has(road):break
		s.advance(.05)
	assert(s.roads.has(road))
	for i in 300:assert(s.preview_training_road_reclaim(road))
	assert(s.scans==1)
	s.action_at(pad,"teleport_pad");assert(s.construction_sites.has(pad))
	for i in 300:assert(not s.preview_training_road_reclaim(road))
	assert(s.scans==2)
	# Same plan click cancels it; now the connection is redundant again.
	s.action_at(pad,"teleport_pad");assert(not s.construction_sites.has(pad) and s.preview_training_road_reclaim(road) and s.scans==3)
	s.action_at(pad,"teleport_pad")
	for i in 3000:
		if s.structures.has(pad):break
		s.advance(.05)
	assert(s.structures.has(pad) and not s.preview_training_road_reclaim(road) and s.scans==4)
	# Even if a display preview exists a click checks the real live network again.
	assert(not s.reclaim_training_road(road) and s.scans==5 and s.roads.has(road))
	s.load_mission(preload("res://missions/campaign.gd").mission("t03"))
	assert(not s.preview_training_road_reclaim(road))
	print("RECLAIM_PREVIEW_OK 300 unchanged frames => 1 graph walk; actual foundation, cancel, finish and click independently rechecked; no saved field.")
	quit()
