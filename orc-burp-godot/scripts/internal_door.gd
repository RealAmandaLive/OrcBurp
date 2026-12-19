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
	t.tween_property(body, "modulate", Color.TRANSPARENT, 0.5)
	await t.finished
	body.global_position = target.global_position + target.offset
	body.modulate = Color.TRANSPARENT
	var t2: Tween = create_tween()
	t2.tween_property(body, "modulate", Color.WHITE, 0.5)
	await t2.finished
	transporting = false
