class_name InternalDoor
extends Area2D

## Where does the door lead?
@export var target: InternalDoor
## If present, the door will not activate immediately but will wait for an interact action
@export var label: Label
## How far above the door should gut land?
@export var offset := Vector2(0.0, -32.0)

# NOTE: this variable applies to all doors on the map
static var transporting := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if not target:
		push_warning("InternalDoor %s does not have a target" % name)
	if not label:
		label = get_node_or_null("Label")
	if label:
		label.hide()


func _on_body_entered(body) -> void:
	if body.name == "Gut" and target and !transporting:
		if label:
			label.show()
		else:
			_enter_door.call_deferred(body)


func _on_body_exited(body) -> void:
	if body.name == "Gut" and label:
		label.hide()


func _input(event: InputEvent) -> void:
	if label.visible and (event.is_action_pressed("interact") or event.is_action_pressed("climb")):
		_enter_door.call_deferred(get_tree().get_first_node_in_group(Main.PLAYER_GROUP))


func _enter_door(body: Player) -> void:
	transporting = true
	var t: Tween = create_tween()
	t.tween_property(body.animated_sprite_2d, "modulate", Color.TRANSPARENT, 0.2)
	t.tween_property(body, "global_position", target.global_position + target.offset, 0.1)
	t.tween_property(body.animated_sprite_2d, "modulate", Color.WHITE, 0.2)
	await t.finished
	transporting = false
