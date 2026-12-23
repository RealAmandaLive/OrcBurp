class_name BackgroundMusic
extends AudioStreamPlayer

static var singleton: BackgroundMusic


static func switch(clip_name: String) -> void:
	if not singleton:
		push_warning("No BackgroundMusic instance found!")
		return
	var playback: AudioStreamPlaybackInteractive = singleton.get_stream_playback()
	playback.switch_to_clip_by_name(clip_name)


static func set_muffled(on: bool) -> void:
	var music_bus := AudioServer.get_bus_index("Music")
	# this assumes that the filter is in the second slot 
	AudioServer.set_bus_effect_enabled(music_bus, 1, on)


func _init() -> void:
	singleton = self
