extends Sprite2D

@export var spin_speed = 45

func _process(delta: float) -> void:
	rotation_degrees += spin_speed * delta
