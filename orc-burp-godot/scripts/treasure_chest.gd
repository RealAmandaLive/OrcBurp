class_name TreasureChest extends Area2D

@export var loot_config:LootTable

@onready var _loot_spawner: LootSpawner = $LootSpawner
@onready var label: Label = $Label
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var currentlyOpen = false

		
func _enter_tree() -> void:
	# Assign in enter tree so it is valid when ready is called
	# Cannot refer to @onready variable as it is set in ready which is too late since child ready already fired
	$LootSpawner.config = loot_config


func _ready() -> void:
	label.visible = false
	if Main.data.is_item_taken(self):
		currentlyOpen = true
		_open_chest()

func _on_body_entered(_body: Node2D) -> void:
	# TODO: maybe we should check that this truly is the player
	# however this area2d has a collision mask of 2 (player only)
	if not currentlyOpen:
		label.show()


func _input(event: InputEvent) -> void:
	if label.visible and event.is_action_pressed(&"interact"):
		trigger()


func _on_body_exited(_body: Node2D) -> void:
	label.hide()


func set_sprite_scale(s: Vector2) -> void:
	sprite.scale = s

func trigger() -> void:
	if currentlyOpen: return # can only be opened once
	
	currentlyOpen = true
	
	# play a sound effect
	if $openSound: $openSound.play()
	
	_open_chest()

	# spawn stuff outside this event to prevent errors
	_loot_spawner.spawn.call_deferred(position, get_parent())
	
	Main.data.record_item_taken(self)
		
func _open_chest() -> void:
	# trigger the chest opening animation
	if $AnimatedSprite2D: $AnimatedSprite2D.play("open")
