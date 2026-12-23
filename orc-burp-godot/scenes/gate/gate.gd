class_name Gate
extends StaticBody2D

## the button or buttons that will open / close the door
@export var buttons: Array[TriggerButton]

## does it start open or closed?
@export var is_open: bool = false

## should the door close again when the button rearms?
@export var autoclose: bool = false

## How far and in what direction should the gate move from the starting position when open?
@export var open_offset: Vector2 = Vector2(0, -128)

## How long should the gate take to move when opening and closing?
@export var tween_seconds: float = 0.5

@onready var open_sfx: AudioStreamPlayer2D = $OpenSFX
@onready var close_sfx: AudioStreamPlayer2D = $CloseSFX

var tween: Tween
var starting_pos: Vector2

func _ready() -> void:
	for b in buttons:
		if b and b is TriggerButton:
			b.triggered.connect(_on_button_trigger)
			b.rearmed.connect(_on_button_rearm)
	starting_pos = position
	is_open = Main.data.get_gate_state(self, is_open)
	if is_open:
		position = starting_pos + open_offset

func _on_button_trigger() -> void:
	if not is_open:
		is_open = true
		open_with_camera_pan.call_deferred()

func _on_button_rearm() -> void:
	if is_open and autoclose:
		is_open = false
		close.call_deferred()

func open_with_camera_pan() -> void:
	var cam = get_viewport().get_camera_2d()
	if cam and cam is CameraManager:
		process_mode = Node.PROCESS_MODE_ALWAYS
		await cam.showcase_location(self, 1.0, open)
		process_mode = Node.PROCESS_MODE_INHERIT
	else:
		open()

func open() -> void:
	Main.data.record_gate_state(self)
	if tween and tween.is_running():
		tween.stop()
	tween = create_tween()
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.set_trans(Tween.TRANS_EXPO)
	tween.tween_property(self, "position", starting_pos + open_offset, tween_seconds)
	open_sfx.play()
	await tween.finished

func close() -> void:
	Main.data.record_gate_state(self)
	if tween and tween.is_running():
		tween.stop()
	close_sfx.play()
	tween = create_tween()
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.set_trans(Tween.TRANS_EXPO)
	tween.tween_property(self, "position", starting_pos, tween_seconds)
	await tween.finished
