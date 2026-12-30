class_name Trap extends Area2D 

signal triggered(by_body: Node)

const SCANNED_MASK_LAYERS: int = 6 ## bitmask layers 2 and 3 (Player, Enemies)
const TRAPPABLE_META: StringName = &"trappable"
const TRAP_TIME: float = 2.5

@export var lifetime: float = 5.0

@export var sprite: Sprite2D ## for animations
@export var number_of_sprite_frames: int = 0
@export var framerate: float = 6.0

@export var offset_when_stuck_on_head: Vector2

var animation: Tween
var stuck_to_node: Node2D
var _lifetime: Tween

func _ready() -> void:
	collision_mask = SCANNED_MASK_LAYERS ## enforced
	
	_lifetime = create_tween()
	_lifetime.tween_interval(lifetime)
	_lifetime.tween_callback(queue_free)
	
	body_entered.connect(stick_to)
	area_entered.connect(stick_to)

func _process(_delta: float) -> void:
	if stuck_to_node and stuck_to_node != self:
		global_position = stuck_to_node.global_position + offset_when_stuck_on_head

func stick_to(collider: Node) -> void:
	if stuck_to_node:
		return
	if is_queued_for_deletion():
		return
	
	if collider is Player:
		## foo
		print("Trap triggered by a Player")
		trap_physics_body(collider)
	
	elif collider.get_meta(TRAPPABLE_META, false):
		## Trappable enemies
		print("Trap triggered by an Enemy")
		trap_physics_body(collider)
	
	else:
		return
	
	animate()
	_lifetime.kill()
	stuck_to_node = collider
	triggered.emit(collider)
	

func trap_physics_body(collider: CollisionObject2D) -> void:
	var original_process_mode = collider.process_mode
	if original_process_mode == Node.PROCESS_MODE_DISABLED:
		return
	
	if collider.has_method("on_trapped"):
		collider.on_trapped()
	collider.process_mode = Node.PROCESS_MODE_DISABLED

	await get_tree().create_timer(TRAP_TIME).timeout

	collider.process_mode = original_process_mode
	if collider.has_method("on_trap_released"):
		collider.on_trap_released()

	# now that the trapped node is released, animate the trap away
	stuck_to_node = self
	var t := create_tween()
	var yeet_dir := Vector2.from_angle(randf_range(-PI, 0))
	var yeet_dist := 150.0
	var num_spins := 1.0
	var anim_time := 0.7
	t.set_ease(Tween.EASE_OUT)
	t.set_trans(Tween.TRANS_QUART)
	t.tween_property(self, "position", position + yeet_dir * yeet_dist, anim_time)
	t.parallel().tween_property(sprite, "rotation", PI * 2.0 * num_spins, anim_time)
	t.parallel().tween_property(self, "modulate", Color.TRANSPARENT, anim_time)
	await t.finished
	queue_free()

func _on_trap_timeout() -> void:
	pass

func animate() -> void:
	if not sprite:
		return
	if not number_of_sprite_frames > 1:
		return
	
	stop_animation()
	animation = sprite.create_tween()
	animation.tween_property(
		sprite,
		^"frame",
		number_of_sprite_frames - 1,
		(1.0 / framerate) * number_of_sprite_frames
		).from(0)
	animation.set_loops()

func stop_animation() -> void:
	if animation:
		if animation.is_running():
			animation.kill()
