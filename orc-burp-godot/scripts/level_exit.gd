class_name LevelExit
extends Area2D

signal player_entered(next_level: String)

@export_file_path("*.tscn") var target_level: String

## we generally want to use black for normal doors and white for light switches
@export var fade_color := Color.BLACK
## this needs to match the key_id from the gridlock puzzle or "any" for generic keys
@export var requires_key := ""
## adds some extra behavior for light switches (setting game state)
@export var light_switch := false
## normally when leaving a room we want to save this location as the last exit
## point, so we come back to the same place when reentering the room. but sometimes
## that's not the case (like the warp in the rookery)
@export var save_last_location := true

## If this is set or if there's a child node called "Label" the
## player will not enter automatically but will have to
## press the interact button
@export var label: Label

## Only needed for light switches
@export var animated_sprite: AnimatedSprite2D
@export var activate_sfx: AudioStreamPlayer2D

var original_text: String

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if not label:
		label = get_node_or_null("Label")
	if label:
		label.hide()
		original_text = label.text
	if not animated_sprite:
		animated_sprite = get_node_or_null("AnimatedSprite2D")
	if animated_sprite:
		animated_sprite.play(&"default")
	if not activate_sfx:
		activate_sfx = get_node_or_null("ActivateSFX")

func _can_open() -> bool:
	return (
		not requires_key 
		or Main.data.has_unlocked_door(self)
		or Main.data.has_room_key(requires_key)
		or (requires_key == "any" and Main.data.get_key_count() > 0)
	)

func _on_body_entered(body) -> void:
	if body.name == "Gut":
		if label:
			label.show()
			if _can_open():
				label.text = original_text
			else:
				label.text = "This door is locked."
		else:
			_travel_to_target()

func _input(event: InputEvent) -> void:
	if label and _can_open() and label.visible and event.is_action_pressed(&"interact"):
		_travel_to_target()

func _on_body_exited(body) -> void:
	if body.name == "Gut" and label:
		label.hide()


func _travel_to_target() -> void:
	if light_switch:
		Main.data.record_lights_turned_on()
	if requires_key:
		Main.data.remove_item_from_inventory("key", 1)
		Main.data.record_unlocked_door(self)
	if animated_sprite:
		animated_sprite.play(&"throwSwitch")
	if activate_sfx:
		activate_sfx.play()
	if save_last_location:
		Main.data.record_location(Main.get_player().global_position)
	player_entered.emit.call_deferred(target_level)
	Main.get_instance().load_level.call_deferred(target_level, false, fade_color)
