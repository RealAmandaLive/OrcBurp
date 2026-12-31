class_name GridLockPiece
extends CharacterBody2D

enum PieceDir {
	HORIZONTAL,
	VERTICAL,
}

const PIECE_SPEED = 10.0
const MAX_SPEED = 2000.0
const CONTROLLER_SPEED = 500.0
const STOP_SPEED = 5000.0
const COLLISION_LOUDEST_V2 = 200.0
const COLLISION_VOLUME_EASE = 0.5
const COLLISION_VOLUME_ATTENUATION = 1.0
const COLLISION_MAX_PARTICLES = 25.0
const DRAG_VOLUME_EASE = 0.5
const DRAG_VOLUME_ATTENUATION = 0.8


@export var has_key := false
@export var movement := PieceDir.HORIZONTAL
@export var size: Vector2 = Vector2(80, 240)

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var collision_particles: CPUParticles2D = %CollisionParticles
@onready var collision_sound: AudioStreamPlayer2D = %CollisionSound
@onready var drag_sound: AudioStreamPlayer2D = %DragSound
@onready var outline_rect: ColorRect = $OutlineRect

var grabbed := false
var last_collision := Vector2.INF
var puzzle: GridLockPuzzle

var is_focused := false

func _ready() -> void:
	collision_particles.emitting = false
	collision_particles.one_shot = true
	var p = get_parent()
	while p and not p is GridLockPuzzle:
		p = p.get_parent()
	puzzle = p
	if has_key:
		is_focused = true
	_update_focus()

func _update_focus() -> void:
	prints("updatefocus", name, outline_rect, is_focused)
	if !outline_rect:
		return
	outline_rect.offset_transform_enabled = is_focused
	if is_focused:
		for n in get_tree().get_nodes_in_group(&"gridlock_pieces"):
			if n != self:
				n.is_focused = false
				n._update_focus()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var r := collision_shape.shape.get_rect()
		if event.is_pressed():
			grabbed = r.has_point(to_local(event.position))
			drag_sound.play()
			drag_sound.volume_linear = 0.0
			if grabbed:
				is_focused = true
				_update_focus()
		else:
			grabbed = false
	if is_focused:
		var pieces := get_tree().get_nodes_in_group(&"gridlock_pieces")
		var idx := pieces.find(self)
		if idx < 0:
			return
		if event.is_action_pressed(&"gridlock_next"):
			idx = (idx + 1) % pieces.size()
			pieces[idx].is_focused = true
			pieces[idx]._update_focus()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed(&"gridlock_prev"):
			idx = (idx + pieces.size() - 1) % pieces.size()
			pieces[idx].is_focused = true
			pieces[idx]._update_focus()
			get_viewport().set_input_as_handled()

var last_move_at: int
func _physics_process(delta: float) -> void:
	if puzzle and not puzzle.active:
		return
	if velocity.length() > 0:
		last_move_at = Time.get_ticks_msec()
		if move_and_slide():
			var col := get_slide_collision(0)
			var colrect: Rect2 = collision_shape.shape.get_rect()
			var intensity := ease(clampf(get_real_velocity().length() / COLLISION_LOUDEST_V2, 0.0, 1.0), COLLISION_VOLUME_EASE)
			if collision_particles and not col.get_position().is_equal_approx(last_collision):
				collision_particles.global_position = col.get_position()
				collision_sound.global_position = col.get_position()
				if movement == PieceDir.HORIZONTAL:
					collision_particles.emission_rect_extents = Vector2(1.0, colrect.size.y / 2.0)
					collision_particles.global_position.y = global_position.y
				else:
					collision_particles.emission_rect_extents = Vector2(colrect.size.x / 2.0, 1.0)
					collision_particles.global_position.x = global_position.x
				collision_particles.amount = roundi(intensity * COLLISION_MAX_PARTICLES) + 1
				collision_particles.restart()
				collision_sound.volume_linear = intensity * COLLISION_VOLUME_ATTENUATION
				collision_sound.play()
				last_collision = col.get_position()
		else:
			last_collision = Vector2.INF
			drag_sound.volume_linear = ease(velocity.length_squared() / MAX_SPEED, DRAG_VOLUME_EASE) * DRAG_VOLUME_ATTENUATION

	if is_focused:
		if grabbed:
			velocity = (get_global_mouse_position() - global_position) * PIECE_SPEED
		else:
			velocity = Input.get_vector(&"ui_left", &"ui_right", &"ui_up", &"ui_down") * CONTROLLER_SPEED
		if movement == PieceDir.HORIZONTAL:
			velocity.y = 0
		else:
			velocity.x = 0
		if velocity.length() > MAX_SPEED:
			velocity = velocity.normalized() * MAX_SPEED
	else:
		velocity = velocity.move_toward(Vector2.ZERO, delta * STOP_SPEED)
		drag_sound.volume_linear = move_toward(drag_sound.volume_linear, 0.0, delta)
