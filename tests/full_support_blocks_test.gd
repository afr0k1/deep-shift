extends SceneTree
# Substitution fixture: stock is set after the legal network is established.
const Sim=preload("res://game/mine_sim.gd")
const Save=preload("res://game/mission_save.gd")
const Campaign=preload("res://missions/campaign.gd")
func _initialize():
	var s=Sim.new()
	s.load_mission(Campaign.PLAYABLE.m16)
	var plant:=Vector2i(2,8)
	var front:=Vector2i(2,7)
	var station:=Vector2i(2,6)
	s.action_at(plant,"power_station")
	s.action_at(plant,"fuel_station")
	s.advance(6.)
	assert(s.structures[plant].powered)
	s.action_at(front,"road")
	assert(s.roads[front])
	s.ore=0
	s.studs=3
	var ec:int=s.crystals
	s.action_at(station,"support_station",Vector2i.DOWN)
	assert(s.studs==0 and s.crystals==ec-3 and s.ore==0)
	assert(s.construction_sites[station].studs==3 and s.construction_sites[station].total==6)
	assert(s._is_pad_approach(front))
	var slot:=Save.capture("m16",s)
	assert(Save.restore(s,slot) and s.construction_sites[station].support_facing==Vector2i.DOWN)
	s.advance(25.)
	assert(s.structures.has(station))
	s.action_at(plant,"fuel_station")
	s.advance(5.)
	assert(s.structures[station].powered and s.structures[station].support_facing==Vector2i.DOWN)
	# Exercise power topology with an intentionally interrupted front. A road
	# beside the main tile is not a second socket.
	var alternate:=Vector2i(1,6)
	s.roads[alternate]=false
	s.roads[Vector2i(1,7)]=false
	s.roads[Vector2i(1,8)]=false
	s.roads.erase(front)
	s._update_power()
	assert(s.roads[alternate] and not s.structures[station].powered)
	s.roads[front]=false
	s._update_power()
	assert(s.structures[station].powered)
	print("FULL_SUPPORT_BLOCKS_OK 3 blocks + 3 crystals delivered, mid-build Save, rear bypass denied")
	quit()
