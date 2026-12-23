class_name BackgroundMusic
extends AudioStreamPlayer

static var singleton: BackgroundMusic


static func switch(clip_name: String) -> void:
	if not singleton:
		push_warning("No BackgroundMusic instance found!")
		return
	var playback: AudioStreamPlaybackInteractive = singleton.get_stream_playback()
	playback.switch_to_clip_by_name(clip_name)


func _init() -> void:
	singleton = self
