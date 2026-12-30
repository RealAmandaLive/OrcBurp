extends Area2D

@export var left_range: float = 200.0
@export var right_range: float = 0.0

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var knockback_applier: KnockbackApplier = $KnockbackApplier

const DAMAGE = 1
const SPEED = 100
var direction: float = -1.0
var anchor_pos: Vector2

func _ready() -> void:
	anchor_pos = position
	
func _process(delta: float) -> void:
	if not knockback_applier.active:
		position.x += direction * SPEED * delta
		if position.x > anchor_pos.x + right_range:
			direction = -1.0
			animated_sprite_2d.flip_h = true
		elif position.x < anchor_pos.x - left_range:
			direction = 1.0
			animated_sprite_2d.flip_h = false
	modulate.a = sin(float(Time.get_ticks_msec() / 1000.0)) * 0.1 + 0.9


func on_trapped() -> void:
	animated_sprite_2d.hide()


func on_trap_released() -> void:
	animated_sprite_2d.show()


func _on_body_entered(body: Node2D) -> void:
	if body is not Player:
		return
		
	# Immobilize first since take_damage will initiate iframes and prevent immobilization from ever triggering
	body.immobilize()
	body.take_damage(DAMAGE)

func apply_knockback(horizontal_force:float) -> void:
	knockback_applier.start(horizontal_force)
