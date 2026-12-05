extends Area2D
@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var ray_cast_left: RayCast2D = $RayCastLeft
@onready var ray_cast_right: RayCast2D = $RayCastRight
@onready var knockback_applier: KnockbackApplier = $KnockbackApplier

const DAMAGE: int = 1
const SPEED = 100
var direction = 1.0
var tile_map_layer = TileMapLayer

var _starting_animation:StringName

func _ready() -> void:
	tile_map_layer = _find_tile_map_layer()
	#print_rich("found tile_map_layer %s" % tile_map_layer)
	# Currently run, though we could have the rat pause occasionally and switch to idle
	_starting_animation = animated_sprite_2d.animation

func _find_tile_map_layer() -> TileMapLayer:
	var parent = self.get_parent()
	if parent.name == "Enemies":
		var level = parent.get_parent()
		return level.find_child("TileMapLayer")
	return null

func _process(delta: float) -> void:
	if knockback_applier.active:
		# Make sure knocking isn't going to cause falling off (unless we want this later)
		var knock_align:float = knockback_applier.direction * direction
		if (knock_align and not ray_cast_right.is_colliding()) or \
			(not knock_align and not ray_cast_left.is_colliding()):
				knockback_applier.stop()
		return
		
	position.x += direction * SPEED * delta
	if direction > 0 and !ray_cast_right.is_colliding():
		_reverse_direction()
	elif direction < 0 and !ray_cast_left.is_colliding():
		_reverse_direction()

func _reverse_direction() -> void:
	direction *= -1
	animated_sprite_2d.flip_h = !animated_sprite_2d.flip_h

func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		body.take_damage(DAMAGE)
		animated_sprite_2d.play("attack")

func apply_knockback(horizontal_force:float) -> void:
	knockback_applier.start(horizontal_force)


func _on_animation_finished() -> void:
	# The idle and run animations loop and the finished signal not emitted there
	# So using this to detect when one-shot animations finish, currently only attacking
	print_debug("%s: Attack finished" % name)
	animated_sprite_2d.animation = _starting_animation
