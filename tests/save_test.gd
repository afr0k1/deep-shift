extends SceneTree

const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

# Binary fixture written with the unmodified eb072b1 v1 writer (not a v2
# dictionary with some fields erased). Deflate only reduces the test size.
const V1_SIZE := 3808
const V1_SHA256 := "3fe8297c71f466a41cf2e4b527604464edfd1bc68e1287d6f65f813a3ed069a2"
const V1_FIXTURE := (
	"eJx9Vj2MHDUUntvdu4TLHdzlB4q7AlFDokiIBkHuCopIpAkSrfHOeGfNeccbe2YvmyoVEhIUCClQ0tIBIhJSRKCl24IiEj0S" +
	"HUJCokCC9zzjmTee3RnJOzv+/Pyen7/3c/funfdO33/n5skHn7z7+u1PB+k/Xz+7/eXx33/9rv548MbnDz/6+NcX7zzbffMo" +
	"iqIhjBGMCzAWwlips2gA/7eq+V0YM2lxnsmknNvBuddyYfPyexuGzXku4I17vh018+cyyafwHlQ6vPxUyHSal/NDsj4WStlq" +
	"n2vVWv+MqjHmVuxUNkZEdqK0NpXMoAcbEgxtis0SzFcOG/XIbfdgOz1YRPwZYls92KAHGxIM/2sjavs3yWwTDIfiC75D7Nhk" +
	"+6DH9k3YoAcb9mCjHmy7B9vZgIWc8Y+/+3NtzoD20TGc5qg6k+eel0VOhveBZ5hr6zlx8uDq9Vue2zk3qci7XHP8BkxHbZ5d" +
	"8vOsyGSOtrRlfGzVsacXMksb++Y8nx5XtoXcv4i40akR1oa8X4ipjJVo2XKAvtLcJKCBVQsovk9xdEyl87/q6a7RmCY6cYxn" +
	"tsV8rpbMylx09ngO7ZZKbNJR42cyS9b4085lIgyzQmStPDFy/iwy6os9GBNhzJKVNxfq2q3xqZ6Jri0Nnuj4rIu/UONzbq3I" +
	"UmFaNuH6e4UoBBwEeehjax1/jOaJz49+/nkYwmiXo2PD4zMb1VymOWEIvzce/Tv+5cajW16O1YJl4g3103yyR9fzVGzS8cQ9" +
	"vzkdV6nMWGeFLTVR+w/oGitinSUVV786RfwKxdEB5UaVb05OPM+NWAiuREL3Ri5MdMpExscAtfy+67hgijgvIDzaPvMPrZE4" +
	"kG5eNtdaMZtj6q1jaq7Phan00JyqwDbkMc0hl2EkQskFSrCqCtl2/CJ30MQzVq9s4VdCfMlSDbWMrjlwvrlXSCPYuJAK43IU" +
	"6PC4zwnUT9caPPEL1sUdxj1XCjyQsJlO0KWtXIZ4rCAEZMycn6J2Dd9z9wHESkozqQ+drFZKxDnDuLdRu3aiLC9yzapFFMNc" +
	"8aEeM20SpxM57nO4fycyre/KKSd3PuWF8pjXHcbf3EhtZL70Snwc0bND+BcWDrduj8vufFlJRxcHkBUDTnpfHVW2hJxEHc6v" +
	"DCsGdnLN+Rv2dHujXGP30+7FfE9B6zjGmGdp2COC37MM/I4K1sVReFeebxjOlAP7BBsDV/I1HDGQIuAszNdlmmsPG7wha7AH" +
	"5gS3NxhdZHnLHwRzCZHe0UvENsUhSSmoMQz25+18jvGm7y9TAdlKzLjMIN7KXPXwJ5/vJ1xiOurYBYkoLkQ3hvFc59AGGEZX" +
	"tO9yP1gT3vWFev+k0yMA8eBEIgl5izJlLbUdTqPcDDkLYNg/XYy6/PQ9Zx1zUJvD3pn2W3S+3W/9fOLnw/7I9XTcoMs731ib" +
	"Lh3C89lbpGbMQZtocRBHJu53+oC95rzO/dSHFFt33kPiK+aVBvfj6rHfBAKWL339//O0rpMN8SaYj6ndYXxS3/lYpmf0Z9gi" +
	"8hNgq52290UfzqB/hMzsvl+Bsfpi9c3qexg/rn5YPX4Z/j5dfQuf362erB7D5NPrTW2hwYLdXOhX/IYwcr0T3tGrh+6S6n6a" +
	"JdLkyyZW/gcPYnun"
)

func _initialize() -> void:
	# A failed assertion aborts only its own GDScript function. Propagate
	# that failure explicitly; never print PASS just because a helper returned.
	if not _run():
		quit(1)
		return
	print("PASS: safe mission save round-trip, hidden/revealed physical cargo, authentic v1/v2/v3 migration and live collapses and active reinforcement, deterministic resume, ferry passenger, HQ/slug state, bat flight, overwrite and corruption rejection")
	quit()

func _run() -> bool:
	var source = Sim.new()
	source.load_mission({"rows": ["B..C..M", ".W.OEL.", "......."], "goal": 1,
		"ore": 2, "crystals": 1, "staged_build": true, "collect_piles": true,
		"monster_kind": "lava", "monster_delay": 30.0, "erosion_seconds": 20.0})
	source.action_at(Vector2i(1, 0), "power_station")
	source.action_at(Vector2i(3, 0), "dig")
	source.advance(0.45)
	var path := "user://save_test.rrs"
	assert(Save.delete_slot(path) == OK and Save.read_slot(path).is_empty())
	var expected := Save.capture("m-test", source)
	assert(Save.write_slot("m-test", source, path) == OK)
	var snapshot := Save.read_slot(path)
	assert(snapshot == expected)
	var dest = Sim.new()
	assert(Save.restore(dest, snapshot))
	assert(Save.capture("m-test", dest) == expected)
	assert(dest.workers[0].state == "moving" and dest.construction_sites.has(Vector2i(1, 0)))
	assert(dest.erosion_cracks.has(Vector2i(4, 1)) and dest.monsters[0].warning < 30.0)
	var bad := snapshot.duplicate(true)
	bad.state.workers[0].path.append(Vector2i(99, 99))
	assert(not Save.restore(dest, bad))
	assert(Save.capture("m-test", dest) == expected)
	bad = snapshot.duplicate(true)
	bad.version += 1
	assert(not Save.restore(dest, bad))
	dest.advance(10.0)
	source.advance(10.0)
	assert(dest.finished and Save.capture("m-test", dest) == Save.capture("m-test", source))
	assert(Save.write_slot("m-test", dest, path) == OK and Save.read_slot(path).state.finished)
	# Simulate a process crash after moving the previous slot out of the way.
	var full_path := ProjectSettings.globalize_path(path)
	assert(DirAccess.rename_absolute(full_path, full_path + ".bak") == OK)
	assert(Save.read_slot(path).state.finished)
	assert(Save.write_slot("m-test", source, path) == OK and not FileAccess.file_exists(path + ".bak"))
	var f := FileAccess.open(path, FileAccess.READ_WRITE)
	f.seek(55)
	f.store_8(f.get_8() ^ 0xff)
	f.close()
	assert(Save.read_slot(path).is_empty())
	assert(Save.delete_slot(path) == OK)
	# Exercise physical cargo and typed grid/pile state independently of the build fixture.
	source.load_mission({"rows": ["BW.*C"], "goal": 1, "collect_piles": true})
	source.revealed[Vector2i(1, 0)] = true
	source.fog_enabled = true
	source.advance(0.8)
	assert(source.workers[0].state == "idle" and source.workers[0].cargo_units.is_empty())
	assert(source.piles[Vector2i(3,0)].crystal == 1 and source.delivered_crystals == 0)
	assert(Save.write_slot("m01", source, path) == OK)
	assert(Save.restore(dest, Save.read_slot(path)))
	dest.advance(5.0)
	assert(dest.fog_enabled and dest.workers[0].state == "idle" and dest.piles[Vector2i(3,0)].crystal == 1 and dest.delivered_crystals == 0)
	# Initialize a fresh known corridor (normal automatic dispatch).
	source.load_mission({"rows": ["BW.*C"], "goal": 1, "collect_piles": true})
	for x in [0,1,2,3]: source.revealed[Vector2i(x,0)] = true
	source.fog_enabled = true
	source.advance(0.8)
	assert(source.workers[0].state == "hauling" and source.workers[0].cargo_units == ["crystal"])
	assert(Save.write_slot("m01", source, path) == OK)
	assert(Save.restore(dest, Save.read_slot(path)))
	assert(dest.fog_enabled and dest.revealed.has(Vector2i(1, 0)) and dest.delivered_crystals == 0)
	dest.advance(5.0)
	assert(dest.finished and dest.delivered_crystals == 1)
	assert(Save.write_slot("m01", dest, path) == OK)
	assert(Save.restore(source, Save.read_slot(path)))
	source.advance(5.0)
	assert(source.finished and source.delivered_crystals == 1)
	assert(Save.delete_slot(path) == OK)
	assert(_legacy_slot(path))
	assert(_v2_slot(path))
	assert(_v3_slot(path))
	assert(_collapse_slot(path))
	assert(_reinforcement_slot(path))
	assert(_ferry_slot(path))
	assert(_slug_slot(path))
	assert(_bat_slot(path))
	assert(_legacy_fifo(path))
	return true

func _legacy_slot(path: String) -> bool:
	var bytes := Marshalls.base64_to_raw(V1_FIXTURE).decompress(V1_SIZE, FileAccess.COMPRESSION_DEFLATE)
	assert(_sha256(bytes).hex_encode() == V1_SHA256)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	var old: Dictionary = bytes_to_var(bytes.slice(40))
	assert(old.version == 1 and not old.state.has("hq_cell"))
	var migrated := Save.read_slot(path)
	assert(migrated.get("version") == Save.VERSION and migrated.mission_id == "m-test")
	assert(migrated.state.hq_cell == Vector2i(-1,-1) and not migrated.state.recovered_hq)
	assert(migrated.state.slug_drains.is_empty() and migrated.state._slug_drain_seconds == 5.0)
	assert(_assert_v123_preserved(old.state,migrated.state))
	var src = Sim.new()
	assert(Save.restore(src, old))
	assert(old.version == 1 and not old.state.has("hq_cell"))
	assert(src.workers[0].state == "moving" and src.monsters[0].state == "warning")
	var dest = Sim.new()
	assert(Save.restore(dest, migrated))
	src.advance(10.0)
	dest.advance(10.0)
	assert(dest.finished and Save.capture("m-test", dest) == Save.capture("m-test", src))
	var bad := old.duplicate(true)
	bad.state.slug_drains = {}
	_write_raw(path, bad)
	assert(Save.read_slot(path).is_empty())
	bad.state.erase("slug_drains")
	bad.state.unrecognized = true
	_write_raw(path, bad)
	assert(Save.read_slot(path).is_empty())
	bad = old.duplicate(true)
	bad.state.erase("roads")
	_write_raw(path, bad)
	assert(Save.read_slot(path).is_empty())
	bad = old.duplicate(true)
	bad.state.workers[0].rogue = 0
	_write_raw(path, bad)
	assert(Save.read_slot(path).is_empty())
	bad = old.duplicate(true)
	bad.state.monsters[0].kind = "bat"
	_write_raw(path, bad)
	assert(Save.read_slot(path).is_empty())
	bad = migrated.duplicate(true)
	bad.state.erase("hq_cell")
	_write_raw(path, bad)
	assert(Save.read_slot(path).is_empty())
	assert(Save.delete_slot(path) == OK)
	return true


func _v2_slot(path: String) -> bool:
	# Written by HEAD 8ea98c0 with the original v2 writer before the schema change.
	var bytes := FileAccess.get_file_as_bytes("res://tests/fixtures/pre_reinforcement_v2.rrs")
	assert(bytes.size() == 3912)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	var old: Dictionary = bytes_to_var(bytes.slice(40))
	assert(old.version == 2 and old.state.monsters[0].kind == "slug")
	var current := Save.read_slot(path)
	assert(current.version == Save.VERSION and current.state.reinforced_walls.is_empty())
	assert(current.state._landslide_source == Sim.NONE)
	assert(_assert_v123_preserved(old.state,current.state))
	var dest = Sim.new()
	assert(Save.restore(dest, old))
	assert(dest.monsters[0].kind == "slug")
	old.state.reinforced_walls = {}
	assert(not Save.restore(dest, old))
	assert(Save.delete_slot(path) == OK)
	return true


func _v3_slot(path: String) -> bool:
	# Written by HEAD 75a9dd3 with the unchanged v3 writer.
	var bytes := FileAccess.get_file_as_bytes("res://tests/fixtures/pre_collapse_v3.rrs")
	assert(_sha256(bytes).hex_encode() == "0074493d70cb10a28ad0af1beb7ddb41dc6ca072e61d0a04cae4e0caf1342cc3")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	var old: Dictionary = bytes_to_var(bytes.slice(40))
	var current := Save.read_slot(path)
	assert(old.version == 3 and current.version == Save.VERSION)
	assert(current.state.workers[0].state == "reinforcing" and current.state.collapse_sources.is_empty())
	assert(_assert_v123_preserved(old.state,current.state))
	var dest = Sim.new()
	assert(Save.restore(dest, old))
	dest.advance(1.0)
	assert(dest.reinforced_walls.get(Vector2i(2,0), false))
	old.state.rubble_depth = {}
	assert(not Save.restore(dest, old))
	assert(Save.delete_slot(path) == OK)
	return true


func _collapse_slot(path: String) -> bool:
	var source = Sim.new()
	var wall := Vector2i(1,1)
	var target := Vector2i(2,0)
	source.load_mission({"rows": ["BW..", ".###"], "goal": 9, "excavation_rubble": true,
		"collapse_sources": [{"source": wall, "target": target, "delay": 1.5, "interval": 1.5, "bursts": 3}]})
	source.advance(2.2)
	assert(source.rubble_depth.get(target) == 1 and source.collapse_sources[wall].warning)
	assert(Save.write_slot("m-test", source, path) == OK)
	var snapshot := Save.read_slot(path)
	var restored = Sim.new()
	assert(Save.restore(restored, snapshot))
	source.advance(3.0)
	restored.advance(3.0)
	assert(restored.rubble_depth.get(target) == 3 and restored.collapse_sources[wall].bursts == 0)
	assert(Save.capture("m-test", source) == Save.capture("m-test", restored))
	var bad := snapshot.duplicate(true)
	bad.state.rubble_depth[target] = 4
	assert(not Save.restore(restored, bad))
	bad = snapshot.duplicate(true)
	bad.state.collapse_sources[wall].target = Vector2i(99,99)
	assert(not Save.restore(restored, bad))
	assert(Save.delete_slot(path) == OK)
	return true


func _reinforcement_slot(path: String) -> bool:
	var source = Sim.new()
	var wall := Vector2i(2, 0)
	source.load_mission({"rows": ["BW#C", "...."], "goal": 1,
		"landslide_source": wall, "landslide_cell": Vector2i(2, 1)})
	source.action_at(wall, "reinforce")
	source.advance(0.55)
	assert(source.workers[0].state == "reinforcing" and source.workers[0].progress > 0.0)
	assert(Save.write_slot("m-test", source, path) == OK)
	var dest = Sim.new()
	assert(Save.restore(dest, Save.read_slot(path)))
	dest.advance(1.0)
	assert(dest.reinforced_walls.get(wall) == true)
	assert(Save.write_slot("m-test", dest, path) == OK)
	assert(Save.restore(source, Save.read_slot(path)))
	assert(source.reinforced_walls.get(wall) == true and source._landslide_source == wall)
	assert(Save.delete_slot(path) == OK)
	return true


func _ferry_slot(path: String) -> bool:
	var source = Sim.new()
	source.load_mission({"rows": ["BW.~~~#", "...~~~N", "...~~##"], "goal": 0, "ore": 14, "crystals": 5,
		"staged_build": true, "rescue_goal": 1, "water_rescue_goal": 1})
	var docks := Vector2i(2, 1)
	source.action_at(Vector2i(0, 1), "power_station")
	source.advance(8.0)
	source.action_at(Vector2i(1, 1), "teleport_pad")
	source.advance(8.0)
	source.action_at(docks, "docks")
	source.advance(25.0)
	source.action_at(docks, "vehicle_rider")
	var ticks := 0
	while not source.workers[0].ferry_passenger and ticks < 150:
		source.advance(1.0 / 30.0)
		ticks += 1
	assert(source.workers[0].ferry_passenger and source.water_rescued == 0)
	assert(Save.write_slot("m-ferry", source, path) == OK)
	var dest = Sim.new()
	assert(Save.restore(dest, Save.read_slot(path)))
	assert(dest.workers[0].ferry_passenger)
	dest.advance(5.0)
	source.advance(5.0)
	assert(dest.finished and dest.water_rescued == 1)
	assert(Save.capture("m-ferry", dest) == Save.capture("m-ferry", source))
	assert(Save.delete_slot(path) == OK)
	return true


func _slug_slot(path: String) -> bool:
	var source = Sim.new()
	var hq := Vector2i(1, 1)
	var station := Vector2i(0, 1)
	source.load_mission({"rows": ["BW..U", "....."], "goal": 1, "ore": 4,
		"crystals": 2, "hq_cell": hq, "monster_delay": 0.1, "slug_drain_seconds": 4.0})
	source.action_at(station, "power_station")
	var ticks := 0
	while source.slug_drains.is_empty() and ticks < 300:
		source.advance(1.0 / 30.0)
		ticks += 1
	assert(source.slug_drains.has(station) and not source.structures[station].powered)
	assert(source.recovered_hq)
	assert(Save.write_slot("m-slug", source, path) == OK)
	var snapshot := Save.read_slot(path)
	assert(snapshot.state.hq_cell == hq and snapshot.state.recovered_hq)
	assert(snapshot.state.monsters[0].kind == "slug" and snapshot.state.monsters[0].state == "retreating")
	var dest = Sim.new()
	assert(Save.restore(dest, snapshot))
	assert(dest.slug_drains == source.slug_drains)
	source.advance(4.0)
	dest.advance(4.0)
	assert(dest.slug_drains.is_empty() and dest.structures[station].powered)
	assert(Save.capture("m-slug", dest) == Save.capture("m-slug", source))
	var bad := snapshot.duplicate(true)
	bad.state.slug_drains[dest.base] = 0.5
	_write_raw(path, bad)
	assert(Save.read_slot(path).is_empty())
	bad = snapshot.duplicate(true)
	bad.state.slug_drains[station] = -0.5
	_write_raw(path, bad)
	assert(Save.read_slot(path).is_empty())
	bad = snapshot.duplicate(true)
	bad.state.hq_cell = Vector2i(6, 6)
	_write_raw(path, bad)
	assert(Save.read_slot(path).is_empty())
	assert(Save.delete_slot(path) == OK)
	return true


func _bat_slot(path: String) -> bool:
	var source = Sim.new()
	source.load_mission({"rows": ["BW...Y", "......"], "goal": 1, "monster_delay": 0.1})
	var ticks := 0
	while source.monsters[0].next == Sim.NONE and ticks < 150:
		source.advance(Sim.STEP)
		ticks += 1
	var bat: Dictionary = source.monsters[0]
	assert(bat.kind == "bat" and bat.state == "roaming" and bat.next != Sim.NONE)
	assert(bat.pos != Vector2(bat.cell))
	assert(Save.write_slot("m-bat", source, path) == OK)
	var snapshot := Save.read_slot(path)
	assert(snapshot.state.monsters[0] == bat)
	var dest = Sim.new()
	assert(Save.restore(dest, snapshot))
	source.advance(2.0)
	dest.advance(2.0)
	assert(Save.capture("m-bat", dest) == Save.capture("m-bat", source))
	var bad := snapshot.duplicate(true)
	bad.state.monsters[0].state = "warning"
	_write_raw(path, bad)
	assert(Save.read_slot(path).is_empty())
	bad = snapshot.duplicate(true)
	bad.state.monsters[0].next = Vector2i(1,1)
	_write_raw(path, bad)
	assert(Save.read_slot(path).is_empty())
	bad = snapshot.duplicate(true)
	var direction := Vector2(snapshot.state.monsters[0].next - snapshot.state.monsters[0].cell)
	bad.state.monsters[0].pos += direction.orthogonal() * 0.5
	_write_raw(path, bad)
	assert(Save.read_slot(path).is_empty())
	bad = snapshot.duplicate(true)
	bad.state.monsters[0].kind = "unknown"
	_write_raw(path, bad)
	assert(Save.read_slot(path).is_empty())
	assert(Save.delete_slot(path) == OK)
	return true


func _sha256(bytes: PackedByteArray) -> PackedByteArray:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(bytes)
	return hashing.finish()

# Recompute the digest so malformed-but-checksummed saves exercise validation.
func _write_raw(path: String, data: Dictionary) -> void:
	var payload := var_to_bytes(data)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer("RRMSAVE1".to_ascii_buffer())
	file.store_buffer(_sha256(payload))
	file.store_buffer(payload)
	file.close()


func _assert_v123_preserved(old:Dictionary,current:Dictionary)->bool:
	var expected:Array=old.job_order.duplicate()
	expected.insert(expected.find("dig")+1,"clear")
	assert(current.job_order==expected)
	assert(current.resource_priority=={"first":"map","crystal_enabled":true,"ore_enabled":true,"legacy_mixed_orders":true})
	for key in old:
		if key=="job_order":continue
		assert(current[key]==old[key],"migration changed %s"%key)
	return true

# A synthetic desk with the pre-split order exercises the same normalizer
# as the v1/v2/v3 bytes above, but now with two competing physical jobs.
func _legacy_fifo(path:String)->bool:
	for rubble_first in [true,false]:
		var source=Sim.new()
		var rubble:=Vector2i(2,0)
		var wall:=Vector2i(1,1)
		source.load_mission({"rows":["BW.","###"],"goal":99,
			"initial_rubble":[{"cell":rubble,"depth":1}]})
		var first:=rubble if rubble_first else wall
		var second:=wall if rubble_first else rubble
		source.action_at(first,"dig")
		source.action_at(second,"dig")
		assert(source.queued==[first,second])
		var old:=Save.capture("m-test",source)
		old.state.job_order=["build","dig","haul"]
		_write_raw(path,old)
		var migrated:=Save.read_slot(path)
		assert(migrated.state.job_order==["build","dig","clear","haul"])
		assert(migrated.state.resource_priority.legacy_mixed_orders)
		var worker=Sim.new()
		assert(Save.restore(worker,migrated))
		worker.advance(Sim.STEP)
		assert(worker.workers[0].target==first and worker.workers[0].state in ["digging","moving"])
		assert(Save.write_slot("m-test",worker,path)==OK)
		assert(Save.restore(source,Save.read_slot(path)))
		assert(source.resource_priority.legacy_mixed_orders and source.workers[0].target==first)
		worker=source
		for tick in range(3000):
			if worker.workers[0].target==second:break
			worker.advance(Sim.STEP)
		assert(worker.cells[first]=="floor" and worker.workers[0].target==second)
		for tick in range(3000):
			if worker.cells[second]=="floor":break
			worker.advance(Sim.STEP)
		assert(worker.cells[first]=="floor" and worker.cells[second]=="floor" and worker.queued.is_empty())
		assert(Save.delete_slot(path)==OK)
	return true
