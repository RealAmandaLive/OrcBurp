class_name InternalDoor
extends Area2D

## Where does the door lead?
@export var target: InternalDoor

@export var offset := Vector2(0.0, -32.0)

# NOTE: this variable applies to all doors on the map
static var transporting := false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if not target:
		push_warning("InternalDoor %s does not have a target" % name)

func _on_body_entered(body) -> void:
	if body.name == "Gut" and target and !transporting:
		_enter_door.call_deferred(body)


func _enter_door(body: Player) -> void:
	transporting = true
	var t: Tween = create_tween()
	t.tween_property(body.animated_sprite_2d, "modulate", Color.TRANSPARENT, 0.2)
	t.tween_property(body, "global_position", target.global_position + target.offset, 0.1)
	t.tween_property(body.animated_sprite_2d, "modulate", Color.WHITE, 0.2)
	await t.finished
	transporting = false
