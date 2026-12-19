# used by tiny coins and gems
# this one just gives points (gold)
# (not an inventory item)

extends Node2D

@export var gold_amount:int = 1
@export var health_amount:int = 0
@export var pickup_distance:float = 8.0
@export var magnet_delay:float = 1.0
@export var magnet_distance:float = 320.0
@export var magnet_power:float = 600.0
@export var inventory_item_id:String

var age:float = 0.0
var gut : Node2D
var myRB : RigidBody2D
var thePlayer : Node2D
var pickupSound: AudioStreamPlayer2D

var prev_vel = Vector2(0,0)
var minBounceForSound = 40

func _ready() -> void:
	# print("mini loot "+name+" spawned at "+str(int(position.x))+","+str(int(position.y)))
	myRB = $RigidBody2D
	pickupSound = get_node_or_null("pickupSound")

func maybe_bounce() -> void:
	var velDelta = myRB.linear_velocity.distance_to(prev_vel)
	if abs(velDelta)>minBounceForSound:
		# print("bounce strength = "+str(velDelta))
		if $bounceSound: 
			if not $bounceSound.playing:
				$bounceSound.play()

func _process(delta: float) -> void:

	if thePlayer == null: 
		thePlayer = get_tree().root.find_child("Gut", true, false)
	
	if not thePlayer: #this should always be true?! hmmm.....
		print("mini loot can't find the player node!")
		return # make sure player exists

	age += delta
	var dist = thePlayer.global_position.distance_to(myRB.global_position)
	# print("loot age: "+str(int(age))+" dist:"+str(int(dist)))
	
	# bounce sound if move dir changed a lot
	maybe_bounce()
	
	if age >= magnet_delay:
		if dist <= magnet_distance:
			# print("pulling loot towards the player!")
			myRB.freeze = true # turn off physics so we can move it around manually
			myRB.global_position = myRB.global_position.move_toward(thePlayer.global_position, (1.0-dist/magnet_distance)*magnet_power*delta)
			
	if dist <= pickup_distance:
		# print("mini loot picked up!")
		if gold_amount > 0: thePlayer.collect_coin(gold_amount)
		if health_amount > 0: thePlayer.collect_apple(gold_amount)
		if inventory_item_id: Main.data.add_item_to_inventory(inventory_item_id, 1)
		myRB.queue_free() 
		queue_free()
