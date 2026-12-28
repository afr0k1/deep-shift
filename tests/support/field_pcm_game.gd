extends "res://game/main.gd"
# Used only by explicit capture scripts. No override is installed by a normal
# game or an ordinary headless run; captures do not use the game's score.
func _field_audio_output_enabled()->bool:return true
func _sync_mine_ambience()->void:pass
