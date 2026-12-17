class_name GridLockPuzzle
extends Node2D

signal completed

# how often will we even try to make a sound when the key bounces around
const KEY_BOUNCE_SOUND_THROTTLE_MS = 100
# the value of velocity squared that yields full volume
const KEY_BOUNCE_LOUDEST_V2 = 10_000.0
# the easing function applied to the volume (see https://byteatatime.dev/posts/easings/)
const KEY_BOUNCE_VOLUME_EASE = 0.8
# applied to the key volume at the very end to control max volume 
const KEY_BOUNCE_ATTENUATION = 0.7

var active := true

@onready var win_sound: AudioStreamPlayer2D = $Winning/WinSound
@onready var animation_player: AnimationPlayer = $Winning/AnimationPlayer
@onready var background: TextureRect = $Background
@onready var label_bottom: Label = $"Winning/Label Bottom"
@onready var collision_sound: AudioStreamPlayer2D = %CollisionSound
@onready var key_bounce_sound: AudioStreamPlayer2D = %KeyBounceSound
@onready var bouncing_key: RigidBody2D = $Key
@onready var drag_sound: AudioStreamPlayer2D = %DragSound


func disable() -> void:
	active = false
	process_mode = Node.PROCESS_MODE_DISABLED


func enable() -> void:
	for n in get_tree().get_nodes_in_group("gridlock_pieces"):
		n.velocity = Vector2.ZERO
	active = true
	set_deferred("process_mode", Node.PROCESS_MODE_PAUSABLE)


func get_ideal_size() -> Vector2:
	return background.custom_minimum_size


func _on_puzzle_complete(piece: Node2D) -> void:
	if piece is GridLockPiece and piece.has_key:
		active = false
		win_sound.play()
		drag_sound.stop()
		animation_player.play("win")
		var t = create_tween()
		t.tween_property(piece, "position", piece.position + Vector2(200.0, 0.0), 1.0)
		await animation_player.animation_finished
		completed.emit.call_deferred()


# make a sound when the key bounces around
var last_bounce_at: int
func _on_key_body_entered(_body) -> void:
	if Time.get_ticks_msec() > last_bounce_at + KEY_BOUNCE_SOUND_THROTTLE_MS:
		last_bounce_at = Time.get_ticks_msec()
		var intensity := ease(clampf(bouncing_key.linear_velocity.length_squared() / KEY_BOUNCE_LOUDEST_V2, 0.0, 1.0), KEY_BOUNCE_VOLUME_EASE)
		key_bounce_sound.volume_linear = intensity * KEY_BOUNCE_ATTENUATION
		key_bounce_sound.play()
		
