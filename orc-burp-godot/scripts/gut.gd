class_name Player
extends CharacterBody2D

signal died

enum PlayerStates{IDLE, WALKING, JUMPING, CLIMBING, ON_LADDER, DOUBLEJUMPING, TOOTING, BURPING, DAMAGE_IFRAMES}

const SPEED = 300.0
const JUMP_VELOCITY = -650.0
const CLIMBING_SPEED = -400
const DESCENDING_SPEED = 400
const DAMAGE_IFRAMES_SEC = 1.0
const TOOT_IFRAMES_SEC = 1.0
const ACCEL_FACTOR = 15.0
const DECEL_FACTOR = 4.0
const DECEL_SCALE_FACTOR = 2.0
const TOOT_IMPULSE = 2000.0
const TOOT_WHITE_BOOST = 4.0

const LEFT_OFFSET = Vector2(-3, 0)
const RIGHT_OFFSET = Vector2(1, 0)
const COSTUME_FRAME_OFFSETS = {
	"idle:1": Vector2(0, 1),
	"idle:3": Vector2(0, 1),
	"idle:5": Vector2(0, 1),
	"climbing:1": Vector2(0, 1),
	"hitFront:1": Vector2(0, 1),
	"hitRunning:1": Vector2(0, 1),
	"hitRunning:3": Vector2(0, 1),
	"running:1": Vector2(0, 1),
}

const BURP_CLOUD = preload("uid://pk1n1jjrqdji")
var exploding_barrel_scene = preload("res://assets/Particles/exploding_barrel.tscn")

@export var speed_boost := 200

@export var _burp_loot_reach:Vector2 = Vector2(100.0, 10.0)
@export var _toot_loot_reach:Vector2 = Vector2(100.0,10.0)

var active_costume: CostumeData = null
var player_state = PlayerStates.IDLE: set = _set_state
var alive: bool = true
var can_move: bool = true
var can_climb: bool = false
var climbing: bool = false
var was_on_floor_last_frame = false # to detect landings
var can_throw_traps: bool = true
var can_double_jump: bool = true
var can_toot: bool = true
var can_burp: bool = true
var can_take_damage: bool = true
var remaining_iframe_time: float = 0.0

var last_walk_dir: float = 1.0
var current_speed_boost: float = 0.0

var immobilized:bool:
	get:
		return not _immobilization_timer.is_stopped()
		
@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var landingFX: CPUParticles2D = $LandingFX
@onready var landingSound: AudioStreamPlayer2D = $LandingSound
@onready var jumpingSound: AudioStreamPlayer2D = $JumpingSound
@onready var walkingSound: AudioStreamPlayer2D = $WalkingSound
@onready var tootSounds: AudioStreamPlayer2D = $TootSounds
@onready var burpSounds: AudioStreamPlayer2D = $BurpSounds
@onready var eatAppleSound: AudioStreamPlayer2D = $EatAppleSound
@onready var costume_sprite: Sprite2D = $CostumeSprite
@onready var coinSound: AudioStreamPlayer2D = $coinSound
@onready var toot_particles: CPUParticles2D = $TootParticles
@onready var damageSound: AudioStreamPlayer2D = $DamageSound
@onready var climbingSound: AudioStreamPlayer2D = $ClimbingSound
@onready var stairs_ground_detector: RayCast2D = %StairsGroundDetector
@onready var stairs_detector: RayCast2D = %StairsDetector

@onready var _immobilization_timer: Timer = %ImmobilizationTimer
@onready var _container_sweeper: ContainerSweeper = %LootContainerSweeper


func p(args): print_rich("[bgcolor=green][color=black]Player : ", args)


func _ready() -> void:
	%TootTimer.timeout.connect(_on_toot_timer_timeout)
	%BurpTimer.timeout.connect(_on_burp_timer_timeout)
	animated_sprite_2d.animation_finished.connect(_on_animation_finished)
	Main.data.costume_changed.connect(_on_costume_changed)
	_on_costume_changed(Main.data.active_costume)
	toot_particles.emitting = false


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_released(&"throw") and can_throw_traps:
		throw_trap()

func _physics_process(delta: float) -> void:
	if !alive:
		return
	
	if stairs_detector.is_colliding() and stairs_ground_detector.is_colliding() and not Input.is_action_pressed("climb"):
		set_collision_mask_value(6 , false)
	else:
		set_collision_mask_value(6 , true)
	
	var is_on_floor_now := is_on_floor()
	
	_process_input(delta, is_on_floor_now)


	## STATE DETERMINATION
	if (
		player_state == PlayerStates.TOOTING 
		or player_state == PlayerStates.BURPING 
		or player_state == PlayerStates.DAMAGE_IFRAMES
	):
		pass
	elif velocity == Vector2.ZERO:
		player_state = PlayerStates.IDLE
	elif velocity.x != 0 and velocity.y == 0:
		player_state = PlayerStates.WALKING
	elif velocity.y != 0 and not climbing: 
		player_state = PlayerStates.JUMPING
	elif velocity.y != 0 and climbing:
		player_state = PlayerStates.CLIMBING
	elif velocity.y != 0 and can_double_jump: 
		player_state = PlayerStates.DOUBLEJUMPING

	## FOOTSTEPS
	if player_state == PlayerStates.WALKING and is_on_floor_now:
		if not walkingSound.playing: # don't play too often
			walkingSound.play() # uses random pitch variation

	## LADDER FOOTSTEPS
	if player_state == PlayerStates.CLIMBING:
		if not climbingSound.playing:
			climbingSound.play()
			
	## GRAVITY
	if not can_climb and player_state != PlayerStates.TOOTING:
		velocity += get_gravity() * delta
	elif can_climb and not climbing:
		velocity.y = 0
		player_state = PlayerStates.ON_LADDER

	move_and_slide()
	
	was_on_floor_last_frame = is_on_floor_now

func _process_input(delta:float, is_on_floor_now:bool) -> void:
	if immobilized:
		return
		
	## DIRECTION
	var direction := Input.get_axis("left", "right")
	if direction:
		velocity.x = move_toward(velocity.x, direction * (SPEED + current_speed_boost), SPEED * ACCEL_FACTOR * delta)
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED * DECEL_FACTOR * delta * remap(absf(velocity.x), 0.0, 300.0, 1.0, DECEL_SCALE_FACTOR))

	if signf(direction) == 1.0:
		animated_sprite_2d.flip_h = false
		last_walk_dir = 1.0
		stairs_detector.target_position.x = absf(stairs_detector.target_position.x)
		stairs_ground_detector.target_position.x = -absf(stairs_detector.target_position.x)
	elif signf(direction) == -1.0:
		animated_sprite_2d.flip_h = true
		last_walk_dir = -1.0
		stairs_detector.target_position.x = -absf(stairs_detector.target_position.x)
		stairs_ground_detector.target_position.x = absf(stairs_detector.target_position.x)
		
	## JUMPING
	if Input.is_action_just_pressed("jump") and is_on_floor_now:
		if Input.is_action_pressed("descend") and _is_on_one_way_floor():
			# drop us down below the tile we're standing on if it's one-way and they're pressing down
			# this lets us drop through stairs or one-way platforms
			position.y += 32
		else:
			Main.data.inc("jumpCount")
			jumpingSound.play()
			velocity.y = JUMP_VELOCITY
	
	## DOUBLE JUMP
	if Input.is_action_just_pressed("jump") and not is_on_floor_now and can_double_jump and not climbing:
		Main.data.inc("doubleJumpCount")
		jumpingSound.play()
		velocity.y = JUMP_VELOCITY
		can_double_jump = false
		player_state = PlayerStates.DOUBLEJUMPING
		landingFX.restart()
		
	## LANDING
	if not was_on_floor_last_frame and is_on_floor_now:
		landingSound.play()
		landingFX.restart()
		can_double_jump = true

	## CLIMBING
	if Input.is_action_pressed("climb") and can_climb:
		velocity.y = CLIMBING_SPEED
		climbing = true
	if Input.is_action_pressed("descend") and can_climb:
		velocity.y = DESCENDING_SPEED
		climbing = true
	if Input.is_action_just_released("climb"):
		climbing = false
	if Input.is_action_just_released("descend"):
		climbing = false
		
	## TOOTS
	if Input.is_action_just_pressed("toot") and can_toot:
		toot()

	## BURPS
	if Input.is_action_just_pressed("burp") and can_burp:
		burp(last_walk_dir)

func _process(delta: float) -> void:
	if can_take_damage:
		modulate = Color.WHITE
	else:
		#modulate.a = 0.4
		#modulate.a = inverse_lerp(-1.0, 1.0, sin(remaining_iframe_time * IFRAMES_FLASH_SPEED))
		#modulate.a = ease(inverse_lerp(-1.0, 1.0, sin(remaining_iframe_time * IFRAMES_FLASH_SPEED)), -5.0) * 0.5
		#modulate.a = 0.0 if sin(remaining_iframe_time * IFRAMES_FLASH_SPEED) < 0.0 else 0.5
		modulate.r = move_toward(modulate.r, 1.0, delta * TOOT_WHITE_BOOST)
		modulate.g = move_toward(modulate.g, 1.0, delta * TOOT_WHITE_BOOST)
		modulate.b = move_toward(modulate.b, 1.0, delta * TOOT_WHITE_BOOST)
		modulate.a = move_toward(modulate.a, 1.0, delta * 0.5)
		remaining_iframe_time -= delta
		if remaining_iframe_time < 0.0:
			stop_iframes()
		
	if active_costume:
		if (
			animated_sprite_2d.animation == "climbing" or
			animated_sprite_2d.animation == "onLadder"
		):
			costume_sprite.frame = 2
		elif (
			animated_sprite_2d.animation == "hitFront" or
			animated_sprite_2d.animation == "jumpFront" or
			animated_sprite_2d.animation == "idle"
		):
			costume_sprite.frame = 0
		else:
			costume_sprite.frame = 1
		var frame_key: String = animated_sprite_2d.animation + ":" + str(animated_sprite_2d.frame)
		var frame_offset: Vector2 = COSTUME_FRAME_OFFSETS.get(frame_key, Vector2.ZERO)
		costume_sprite.offset = active_costume.texture_offset + frame_offset
		costume_sprite.flip_h = animated_sprite_2d.flip_h
		if costume_sprite.frame == 1:
			if costume_sprite.flip_h:
				costume_sprite.offset += LEFT_OFFSET
			else:
				costume_sprite.offset += RIGHT_OFFSET


## Some tiles have the "one way collision" bit set on their collision polygon (e.g. stairs)
## This finds the specific tile we're standing on, and returns true if that bit is set
func _is_on_one_way_floor() -> bool:
	if not is_on_floor():
		return false
	var last_collision := get_last_slide_collision()
	if not last_collision:
		return false
	if last_collision.get_collider() is not TileMapLayer:
		return false
	var body: TileMapLayer = last_collision.get_collider()
	var map_coords: Vector2i = body.local_to_map(body.to_local(last_collision.get_position()))
	var tile_data: TileData = body.get_cell_tile_data(map_coords)
	if not tile_data or tile_data.get_collision_polygons_count(1) == 0:
		return false
	return tile_data.is_collision_polygon_one_way(1, 0)


func _set_state(state: PlayerStates) -> void:
	player_state = state
	#p(state)
	match player_state:
		PlayerStates.DAMAGE_IFRAMES:
			animated_sprite_2d.play("hitRunning")
		PlayerStates.TOOTING:
			animated_sprite_2d.play("tooting")
		PlayerStates.BURPING:
			animated_sprite_2d.play("burping")
		PlayerStates.IDLE: 
			#animated_sprite_2d.animation = "idle"
			animated_sprite_2d.play("idle")
			can_throw_traps = true
		PlayerStates.WALKING:
			animated_sprite_2d.play("running")
			can_throw_traps = true
		PlayerStates.JUMPING:
			if velocity.x > 1 or velocity.x < -1:
				animated_sprite_2d.play("jumpRunning")
			else:
				animated_sprite_2d.play("jumpFront")
			can_throw_traps = true
		PlayerStates.CLIMBING:
			animated_sprite_2d.play("climbing")
			can_throw_traps = false
		PlayerStates.DOUBLEJUMPING:
			if velocity.x > 1 or velocity.x < -1:
				animated_sprite_2d.play("jumpRunning")
			else:
				animated_sprite_2d.play("jumpFront")
				can_throw_traps = true
		PlayerStates.ON_LADDER:
			animated_sprite_2d.play('onLadder')
			can_throw_traps = false

# called by hazardous_area2d swinging chains etc
func get_bumped(amountVector) -> void:
	p("player got bumped")
	velocity += amountVector

func take_damage(amount: int) -> void:
	if not alive or not can_take_damage: return
	
	Main.data.playerHealth -= amount
	VFX.shake(VFX.SHORT, VFX.TREMOR)
	VFX.flash(VFX.SHORT, VFX.TREMOR, VFX.Flash.LIGHT)
	VFX.slomo(VFX.SHORT, VFX.TREMOR)
	damageSound.play()

	p("took %d damage, new health is %d." % [amount, Main.data.playerHealth])
	if Main.data.playerHealth == 0:
		die()
	else:
		can_take_damage = false
		remaining_iframe_time = DAMAGE_IFRAMES_SEC
		modulate = Color.REBECCA_PURPLE
		modulate.a = 0.5
		player_state = PlayerStates.DAMAGE_IFRAMES

func stop_iframes() -> void:
	can_take_damage = true
	remaining_iframe_time = 0.0
	if player_state == PlayerStates.DAMAGE_IFRAMES:
		player_state = PlayerStates.IDLE

func collect_apple(health_increased: int) -> void:
	Main.data.playerHealth += health_increased
	Main.data.inc("applesCollected")
	p("collected an apple for %d health; new current health is %d." % [health_increased, Main.data.playerHealth])
	eatAppleSound.play()

func collect_coin(gold_amount:int = 1) -> void:
	Main.data.inc("goldCount",gold_amount)
	coinSound.play()

func throw_trap() -> void:
	const THROW_IMPULSE_VELOCITY: float = 768.0 ## pixels per second
	const THROWN_COLLISION_RADIUS: float = 16.0 ## pixels; we could also just get this from the sprite...
	
	if Main.data.get_trap_count() <= 0:
		p("No traps to throw")
		return

	var node_to_parent_trap: Node = Main.get_instance().current_level_root
	
	## Make a physics object to throw in that direction, which will carry the trap.
	var trap_physics := RigidBody2D.new()
	var collider := CollisionShape2D.new();  var shape := CircleShape2D.new()
	collider.shape = shape;  shape.radius = THROWN_COLLISION_RADIUS
	trap_physics.add_child(collider)
	
	## Don't roll around
	trap_physics.lock_rotation = true
	
	## Set the collision mask to only collide with the walls and floor.
	## -- See "res://assets/ tile_set.tres "
	trap_physics.set_collision_mask_value(1, false)
	trap_physics.set_collision_mask_value(5, true)
	
	trap_physics.set_collision_layer_value(1, false)
	
	## Contact monitoring to stop the physics upon landing.
	trap_physics.contact_monitor = true
	trap_physics.max_contacts_reported = 2
	
	## Make the Trap object itself which has the logic for hurting enemies or the player.
	#var trap := Trap.new()
	# TODO: cache these
	var trap_item: ItemData = ItemDb.get_item(Main.data.active_trap)
	var trap = load(trap_item.trap_scene).instantiate()
	Main.data.remove_item_from_inventory(Main.data.active_trap, 1)
	trap_physics.add_child(trap)
	
	## Lambda function to remove physics behavior but retain the Trap node.
	var reparent_trap: Callable = func():
		trap.reparent(node_to_parent_trap)
		if is_instance_valid(trap_physics):
			trap_physics.queue_free()
		print("Reparented trap")
	
	## When the trap is triggered, remove the physics behavior.
	trap.triggered.connect(reparent_trap.unbind(1), CONNECT_DEFERRED)
	
	## When the physics object has collision with ground/wall,
	## preserve the Trap itself by reparenting it, and remove physics behavior.
	trap_physics.body_entered.connect(reparent_trap.unbind(1), CONNECT_DEFERRED)
	
	
	var throw_direction: float = 1.0 ## HACK TESTING
	var starting_position: Vector2 = Vector2(THROWN_COLLISION_RADIUS * throw_direction * 2.5, 0.0) ## HACK TESTING
	var impulse: Vector2 = Vector2(THROW_IMPULSE_VELOCITY * throw_direction, 0.0).rotated(-PI/4) ## HACK TESTING
	
	trap_physics.global_position = self.global_position + starting_position
	node_to_parent_trap.add_child(trap_physics)
	trap_physics.apply_central_impulse(impulse)
	Main.data.inc("trapCount")


## Return a target within a bounding box using the current facing direction.
## If no target is found, returns [Vector2.ZERO].
func find_throw_target(_distance: float) -> Vector2:
	#var current_facing_direction: float = signf(velocity.x)
	
	return Vector2.ZERO


func die() -> void:
	if not alive: return
	Main.data.inc("deathCount")
	AudioManager.play_death_sound("fall")
	animated_sprite_2d.animation = "hitFront"
	alive = false
	died.emit()
	p("died.")


func enable_climbing() -> void:
	can_climb = true

func disable_climbing() -> void:
	can_climb = false
	climbing = false


func toot() -> void:
	## todo: spawn particles, check hitboxes, etc maybe in their own scene we instantiate
	## for now this just plays a random toot sound from a pool
	can_toot = false
	%TootTimer.start()
	Main.data.inc("tootCount")
	player_state = PlayerStates.TOOTING
	velocity.y = 0.0
	VFX.slomo(VFX.SHORT, VFX.TREMOR)
		
	await get_tree().create_timer(0.3).timeout
	can_take_damage = false
	remaining_iframe_time = TOOT_IFRAMES_SEC
	modulate = Color(TOOT_WHITE_BOOST, TOOT_WHITE_BOOST, TOOT_WHITE_BOOST)
	VFX.shake(VFX.LONG, VFX.TREMOR)
	current_speed_boost = speed_boost
	velocity.x = TOOT_IMPULSE * last_walk_dir
	tootSounds.play()
	if Main.data.active_costume:
		var costume: CostumeData = CostumeDb.get_costume(Main.data.active_costume)
		if costume.toot_texture:
			toot_particles.texture = costume.toot_texture
		if costume.toot_gradient:
			toot_particles.color_initial_ramp = costume.toot_gradient.gradient
	toot_particles.emitting = true
	
	_container_sweeper.loot_sweep(global_position, _toot_loot_reach, Vector2(-last_walk_dir, 0.0))

func immobilize() -> void:
	# Don't refresh timer if already immobilized
	# Don't trigger immobilization during iframes
	if not can_take_damage or not _immobilization_timer.is_stopped():
		return
	
	velocity = Vector2.ZERO	
	_immobilization_timer.start()
	
func _on_toot_timer_timeout() -> void:
	can_toot = true
	can_take_damage = true
	current_speed_boost = 0.0
	modulate = Color.WHITE

# not super happy with this code - might be able to simplify
func burp_hit_check(direction: float) -> void:
	var tiles = get_node_or_null("/root/main/levelRoot/TileMapLayer")
	if !tiles: tiles = get_node_or_null("/root/levelRoot/TileMapLayer")
	if !tiles:
		print("error - no tilemap found by burp!")
		return
	var checkHere = Vector2(global_position.x+(direction * 40),global_position.y)
	var mapXY = tiles.local_to_map(tiles.to_local(checkHere))
	var id: int = tiles.get_cell_source_id(mapXY)
	var tileXY = tiles.get_cell_atlas_coords(mapXY)
	if id == -1:
		print("burp hit nothing at mapXY "+str(mapXY.x)+","+str(mapXY.y))
	else:
		print("burp hit tile "+str(tileXY.x)+","+str(tileXY.y)+ " at mapXY "+str(mapXY.x)+","+str(mapXY.y))
		if tileXY.x==7 and tileXY.y==6: # BARREL!
			print("burp hit a barrel!!!")
			tiles.set_cell(mapXY,-1) # clear tile
			var explosion = exploding_barrel_scene.instantiate()
			explosion.position = tiles.to_global(tiles.to_local(mapXY))
			add_child(explosion)
	
func burp(direction: float) -> void:
	can_burp = false
	%BurpTimer.start()
	VFX.shake(VFX.MID, VFX.QUAKE)
	player_state = PlayerStates.BURPING
	Main.data.inc("burpCount")
	await get_tree().create_timer(0.2).timeout
	burpSounds.play()
	var burp_instance = BURP_CLOUD.instantiate()
	burp_instance.global_position = global_position + Vector2(0, -10)
	add_sibling(burp_instance)
	if signf(direction) >= 0.0:
		burp_instance.rotation = PI
		burp_instance.direction = 1.0
		
	_container_sweeper.loot_sweep(global_position, _burp_loot_reach, Vector2(last_walk_dir, 0.0))
	
	burp_hit_check(direction)

func _on_burp_timer_timeout() -> void:
	can_burp = true


func _on_animation_finished() -> void:
	if player_state == PlayerStates.TOOTING or player_state == PlayerStates.BURPING:
		player_state = PlayerStates.IDLE


func _on_costume_changed(costume_id: String) -> void:
	p("changing costume to " + costume_id)
	if costume_id == "":
		active_costume = null
		costume_sprite.hide()
	else:
		active_costume = CostumeDb.get_costume(costume_id)
		costume_sprite.show()
		costume_sprite.texture = active_costume.texture
		costume_sprite.offset = active_costume.texture_offset
