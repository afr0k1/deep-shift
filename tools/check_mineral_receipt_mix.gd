extends SceneTree
# Drive a real M02 dig, manual ground drop, resumed haul and Tool Store receipt.
# In a graphical run capture each actual 2D voice after its configured gain.
const Game := preload("res://game/main.tscn")
const SEAM := Vector2i(6,1)
var game
var cues: Array = []
var sink := -1
var capture: AudioEffectCapture
var out_dir := ""
func _initialize()->void: call_deferred("_test")
func _act(mode: String, cell: Vector2i)->void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)
func _until(check: Callable,n:=1800)->bool:
	for i in n:
		if check.call(): return true
		game.sim.advance(.05)
		if i%6==0: game._update_fog()
	return check.call()
func _test()->void:
	var graphical := DisplayServer.get_name()!="headless"
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty(): out_dir=args[-1]
	root.size=Vector2i(1000,620)
	game=Game.instantiate(); root.add_child(game); await process_frame
	game.set_process(false);game.completed=["m01"];game.menu.mission_selected.emit("m02")
	game._apply_graphics({"music_volume":0,"sound_volume":75})
	if game.sim.auto_collect: game.hud.priority_requested.emit("toggle_auto_collect")
	game.sim.resource_handled.connect(func(cue,cell):cues.append([cue,cell]))
	if graphical:
		game.world.focus_cell(SEAM,6.1,PI*.24)
		await physics_frame
		sink=AudioServer.bus_count
		AudioServer.add_bus();AudioServer.set_bus_name(sink,"ReceiptCapture")
		AudioServer.set_bus_send(sink,game.SFX_BUS)
		capture=AudioEffectCapture.new();capture.buffer_length=2.0
		AudioServer.add_bus_effect(sink,capture)
		# No rasterization after camera/frustum is ready; real audio mixes normally.
		RenderingServer.render_loop_enabled=false
	_act("dig",SEAM)
	assert(_until(func():return game.sim.piles.has(SEAM)))
	game.world.miner_pressed.emit(0)
	game.world.pile_command.emit(SEAM)
	assert(_until(func():return cues.size()==1))
	assert(cues[0]==["pickup_crystal",SEAM] and game.sim.delivered_crystals==0)
	if graphical: await _listen("pickup_crystal","01-pickup")
	# Let the miner leave the heap, then use the real field-drop command.
	assert(_until(func():return game.sim.workers[0].cell!=SEAM))
	game._process(0.0);assert(game.hud._miner_drop.visible);game.hud._miner_drop.pressed.emit()
	var drop:Vector2i=game.sim.workers[0].cell
	assert(cues[-1]==["deposit_crystal",drop] and game.sim.delivered_crystals==0)
	if graphical: await _listen("deposit_crystal","02-ground")
	_act("collect",drop)
	assert(_until(func():return cues.size()==3))
	assert(cues[-1]==["pickup_crystal",drop])
	# Do not replay a handling cue by saving and reopening a carrying worker.
	game.hud.save_requested.emit();game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(cues.size()==3)
	game.world.focus_cell(game.sim.base,6.1,PI*.24)
	assert(_until(func():return game.sim.delivered_crystals==1))
	assert(cues.size()==4 and cues[-1]==["store_crystal_seat",game.sim.base] and game.sim.crystals==1)
	if graphical: await _listen("store_crystal_seat","03-store")
	game.hud.save_requested.emit();game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(cues.size()==4 and game.sim.delivered_crystals==1)
	print("M02_MINERAL_RECEIPT_MIX_OK: ordered dig, pickup -> field drop -> resume -> single store seat; saves do not replay events")
	quit()
func _listen(key:String,label:String)->void:
	var clip:AudioStreamWAV=game._sound_bank.get_stream(key)
	assert(clip!=null)
	var voices:Array=game._resource_voices.filter(func(v):return v.playing and v.stream==clip)
	assert(voices.size()==1,"exactly one real receipt voice for "+key)
	var v=voices[0];var previous:String=v.bus;capture.clear_buffer()
	v.bus="ReceiptCapture"
	var frames:=PackedVector2Array()
	var started:=Time.get_ticks_msec()
	while Time.get_ticks_msec()-started<1200:
		await physics_frame
		var n:=capture.get_frames_available()
		if n>0:frames.append_array(capture.get_buffer(n))
		if Time.get_ticks_msec()-started>450 and not v.playing:break
	v.bus=previous
	var peak:=0.;var audible:=0
	var pcm:=PackedByteArray();pcm.resize(frames.size()*4)
	for i in frames.size():
		var pair:=frames[i]
		var val:=maxf(absf(pair.x),absf(pair.y));peak=maxf(peak,val)
		if val>.00005:audible+=1
		pcm.encode_s16(i*4,roundi(clampf(pair.x,-1,1)*32767));pcm.encode_s16(i*4+2,roundi(clampf(pair.y,-1,1)*32767))
	assert(peak>.0005 and peak<.5 and audible>100 and capture.get_discarded_frames()==0)
	if not out_dir.is_empty():
		var wav:=AudioStreamWAV.new();wav.stereo=true;wav.format=AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate=roundi(AudioServer.get_mix_rate());wav.data=pcm
		assert(wav.save_to_wav(out_dir.path_join(label+".wav"))==OK)
	print("RECEIPT_VOICE ",label," peak=",peak," frames=",frames.size()," audible=",audible)
