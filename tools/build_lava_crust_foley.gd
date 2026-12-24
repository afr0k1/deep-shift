extends SceneTree
# Original deterministic recipe. Bake once so first erosion never synthesizes
# 17,860 PCM samples on the gameplay thread. Run with godot --headless --script.
func _initialize():
	var sound=preload("res://game/audio/mine_sound_bank.gd").new()._foley("lava_crust_break")
	assert(sound!=null)
	var path=ProjectSettings.globalize_path("res://game/audio/field/lava_crust_break.wav")
	assert(sound.save_to_wav(path)==OK)
	print("BAKED_LAVA ",sound.data.size()," bytes; length=",sound.get_length())
	quit()
