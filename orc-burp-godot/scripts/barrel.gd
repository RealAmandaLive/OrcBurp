class_name Barrel extends StaticBody2D

# if true, just walking nearby is enough to trigger the chest/barrel/crate
# if false, then you need to toot or burp it open
@export var destroyed_if_gut_walks_near = false

@export var loot_config:LootTable
@export var always_spawn_this:PackedScene
@onready var _loot_spawner: LootSpawner = $LootSpawner
@onready var sprite: Sprite2D = $Sprite2D

var currentlyOpen = false

func _enter_tree() -> void:
	# Assign in enter tree so it is valid when ready is called
	# Cannot refer to @onready variable as it is set in ready which is too late since child ready already fired
	$LootSpawner.config = loot_config
	
func _ready() -> void:
	if Main.data.is_item_taken(self):
		hide()
		set_collision_layer_value(1, false)
		queue_free()


func set_sprite_scale(s: Vector2) -> void:
	sprite.scale = s


func trigger() -> void:
	if currentlyOpen: return # can only be opened once
	
	currentlyOpen = true
	set_collision_layer_value(1, false)
	
	# play a sound effect
	if $openSound: $openSound.play()
	
	# make chest vanish but wait around while we play the sound
	if $Sprite2D: $Sprite2D.hide()
	
	# spawn a (non loot) particle effect
	if always_spawn_this: 
		var fx = always_spawn_this.instantiate()
		fx.global_position = global_position
		get_parent().add_child.call_deferred(fx)

	# spawn stuff outside this event to prevent errors
	_loot_spawner.spawn.call_deferred(position, get_parent())
	
	Main.data.record_item_taken(self)
	
	# destroy self but wait for enough time to play the sound in full
	await get_tree().create_timer(2.0).timeout
	queue_free()
			
func _on_body_entered(body: Node2D) -> void:
	# ignore the player standing nearby and
	# do nothing if (so only burps and toots destroy)
	if not destroyed_if_gut_walks_near and not body.tooting: return
	
	# TODO: maybe we should check that this truly is the player
	# however this area2d has a collision mask of 2 (player only)
	if not currentlyOpen:
		print(body.name+ " is opening a treasure chest!")
		trigger()
