class_name TriggerTile
extends Node2D

const SHOW_ANIM_SECONDS = 0.45

@export var target_sprite: Sprite2D
@export var detail_texture: Texture2D
@export var scroll_title: String
@export_multiline() var description: String
@export var sprite_flash_color: Color = Color.WHITE * 2.0

@onready var interaction_label: Label = $InteractionLabel
@onready var interaction_zone: Area2D = $InteractionZone
@onready var canvas_layer: CanvasLayer = $CanvasLayer
@onready var overlay: ColorRect = %Overlay
@onready var description_label: Label = %DescriptionLabel
@onready var detail_image: TextureRect = %DetailImage
@onready var page: TextureRect = %Page
@onready var pulse_timer: Timer = $PulseTimer
@onready var popup_container: MarginContainer = $CanvasLayer/MarginContainer
@onready var scroll_title_label: Label = %ScrollTitle

var player: Player


func p(args): print_rich("[color=purple]TriggerTile : ", args)


func _ready() -> void:
	interaction_label.hide()
	canvas_layer.hide()
	#interaction_zone.body_entered.connect(_on_interaction_zone_body_entered)
	#interaction_zone.body_exited.connect(_on_interaction_zone_body_exited)
	#pulse_timer.timeout.connect(_on_pulse_timer_timeout)
		
	if not target_sprite:
		for n in get_children():
			if n is Sprite2D:
				target_sprite = n
				break
	if target_sprite:
		target_sprite.use_parent_material = true
		if not detail_texture:
			detail_texture = target_sprite.texture
	if material and material is ShaderMaterial:
		(material as ShaderMaterial).set_shader_parameter("outline_color", sprite_flash_color)
	if detail_texture:
		detail_image.texture = detail_texture
	scroll_title_label.text = scroll_title
	description_label.text = description


func _on_interaction_zone_body_entered(body: Node2D) -> void:
	if body is Player:
		player = body
		interaction_label.show()


func _on_interaction_zone_body_exited(body: Node2D) -> void:
	if body is Player:
		interaction_label.hide()


# pulse the sprite every now and then to catch the player's attention
func _on_pulse_timer_timeout() -> void:
	var t = create_tween()
	if target_sprite:
		target_sprite.modulate = sprite_flash_color
		t.tween_property(target_sprite, "modulate", Color.WHITE, 0.8)


func _input(event: InputEvent) -> void:
	if not canvas_layer.visible and (event.is_action_pressed("interact") or event.is_action_pressed("climb")) and interaction_label.visible:
		show_scroll()
	elif canvas_layer.visible and (event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("descend")):
		hide_scroll()


func show_scroll() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	
	overlay.modulate = Color.TRANSPARENT
	popup_container.position = target_sprite.get_global_transform_with_canvas().origin - target_sprite.get_rect().size / 2.0
	popup_container.size = get_viewport_rect().size
	popup_container.scale = target_sprite.get_rect().size / popup_container.size
	popup_container.modulate = Color.WHITE
	canvas_layer.show()
	popup_container.show()
	overlay.show()
	
	var target_pos := Vector2.ZERO
	target_pos.x = get_viewport_rect().size.x / 2.0 - popup_container.size.x / 2.0
	var tween := create_tween()
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.set_trans(Tween.TRANS_EXPO)
	tween.tween_property(overlay, "modulate", Color.WHITE, SHOW_ANIM_SECONDS)
	tween.parallel().tween_property(popup_container, "scale", Vector2.ONE, SHOW_ANIM_SECONDS)
	tween.parallel().tween_property(popup_container, "position", target_pos, SHOW_ANIM_SECONDS)
	await tween.finished


func hide_scroll() -> void:
	var tween := create_tween()
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.set_trans(Tween.TRANS_EXPO)
	tween.tween_property(overlay, "modulate", Color.TRANSPARENT, SHOW_ANIM_SECONDS)
	tween.parallel().tween_property(popup_container, "scale", target_sprite.get_rect().size * target_sprite.scale / get_viewport_rect().size, SHOW_ANIM_SECONDS)
	tween.parallel().tween_property(popup_container, "position", target_sprite.get_global_transform_with_canvas().origin - target_sprite.get_rect().size * target_sprite.scale / 2.0, SHOW_ANIM_SECONDS)
	tween.tween_property(popup_container, "modulate", Color.TRANSPARENT, SHOW_ANIM_SECONDS)
	await tween.finished

	get_tree().paused = false
	process_mode = Node.PROCESS_MODE_PAUSABLE
	canvas_layer.hide()
	popup_container.hide()
	overlay.hide()
