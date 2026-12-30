class_name KnockbackApplier extends Node

@export
var knockback_multiplier:float = 1.0

@export
var knockback_lift:float = -0.4

@export
var knockback_time:float = 1.0

@export
var return_to_position_after:bool = false
@export
var return_speed:float = 100.0

@export
var body:Node2D

@export
var use_rigid_body:bool = false

@export
var rigid_body_bounce:float = 0.7

var active:bool

var _original_position:Vector2
var _original_parent:Node
var _rigid_body:RigidBody2D
var _time_rem:float
var _force:float

var direction:float:
	get:
		return signf(_force)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_DISABLED
	assert(body)
	
func _process(delta: float) -> void:
	if not use_rigid_body:
		body.position.x += delta * _force
		body.position.y += delta * absf(_force) * knockback_lift

	_time_rem -= delta
	if _time_rem <= 0.0:
		if use_rigid_body and not _rigid_body.linear_velocity.y > 1.0:
			return
		elif return_to_position_after and !body.global_position.is_equal_approx(_original_position):
			_force = 0
			body.global_position = body.global_position.move_toward(_original_position, return_speed * delta)
		else:
			stop()
		
func start(horizontal_force:float) -> void:
	_force = horizontal_force * knockback_multiplier
	print("knockback applied: force=%.1f" % _force)
	
	active = true
	_time_rem = knockback_time
	_original_position = body.global_position
	process_mode = Node.PROCESS_MODE_PAUSABLE
	
	if use_rigid_body and !_rigid_body:
		_rigid_body = RigidBody2D.new()
		_rigid_body.tree_entered.connect(_init_rigid_body.bind(_force).call_deferred)
		_original_parent = body.get_parent()
		_original_parent.add_child(_rigid_body)

func stop() -> void:
	active = false
	_time_rem = 0.0
	if use_rigid_body: 
		_remove_rigid_body.call_deferred()
	process_mode = Node.PROCESS_MODE_DISABLED

func _init_rigid_body(force:float) -> void:
	_rigid_body.global_position = body.global_position
	body.reparent(_rigid_body)
	body.process_mode = Node.PROCESS_MODE_DISABLED

	var col_shape: CollisionShape2D = body.get_node_or_null("CollisionShape2D")
	if col_shape:
		col_shape = col_shape.duplicate()
	else:
		col_shape = CollisionShape2D.new()
		col_shape.shape = CircleShape2D.new()
	_rigid_body.add_child(col_shape)
	
	var pmat := PhysicsMaterial.new()
	pmat.bounce = rigid_body_bounce
	_rigid_body.physics_material_override = pmat

	var impulse := Vector2(force, absf(force) * knockback_lift)
	_rigid_body.apply_central_impulse(impulse)

func _remove_rigid_body() -> void:
	body.reparent(_original_parent)
	body.process_mode = Node.PROCESS_MODE_INHERIT
	body.rotation = 0
	_rigid_body.queue_free()
	_rigid_body = null
