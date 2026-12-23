class_name GameData
extends Resource

signal health_changed(new_health: int)
signal costume_changed(new_costume: String)
@warning_ignore("unused_signal")
signal saved

const STARTING_HEALTH = 10
const MAX_HEALTH = 10

@export var playerHealth: int = STARTING_HEALTH : 
	set(v):
		playerHealth = clampi(v, 0, MAX_HEALTH)
		emit_changed()
		health_changed.emit(playerHealth)

var applesCollected: int = 0

# The key of the dictionary is the levelName
# The value is a list of item paths that have already been collected
@export var levelItems: Dictionary[String, Array] = {}
# Key=levelName, Value=has the player solved the puzzle?
@export var solvedPuzzles: Dictionary[String, bool] = {}
# Key=levelName, Value=has the player turned on the lights?
@export var turnedOnLights: Dictionary[String, bool] = {}
@export var lastLocation: Dictionary[String, Vector2] = {}
@export var unlockedDoors: Dictionary[String, bool] = {}
# true=open, false=closed
@export var gateStates: Dictionary[String, bool] = {}

@export var levelName: String
@export var save_slot: int = 1
@export var last_save_time: String

## fun stats and counters we can optionally just ignore
## todo: persist in game state / use for high scores?
@export var jumpCount: int = 0
@export var doubleJumpCount: int = 0
@export var burpCount: int = 0
@export var tootCount: int = 0
@export var drinkCount: int = 0
@export var chestCount: int = 0
@export var goldCount: int = 0
@export var gemCount: int = 0
@export var deathCount: int = 0
@export var trapCount: int = 0
@export var killCount: int = 0

@export var active_costume: String:
	set(v):
		active_costume = v
		costume_changed.emit(v)

@export var active_trap: String = "basket_trap":
	set(v):
		active_trap = v
		changed.emit()

# Inventory items and costumes data - {item_name: qty}
@export var inventory_items: Dictionary[String, int] = {}
@export var costumes_collection: Dictionary[String, int] = {}

# For keys from gridlock puzzles that lead to specific rooms
@export var room_keys: Array[String] = []

var player_is_full_health:bool:
	get:
		return playerHealth >= MAX_HEALTH
		
# use this to increment counters and things
# it will automatically emit the changed event, which will let
# the HUD know it needs to update
func inc(property: StringName, by = 1) -> void:
	var v = get(property)
	set(property, int(v) + by)
	emit_changed()


func _get_item_key(item_node: Node) -> String:
	#Slice(3) here strips off the prefix to the TileMap - e.g. when clicking "Play": /root/levelRoot/GridlockTriggerTile/<itemPath...>
	var sliced_path:NodePath = item_node.get_path().slice(3)
	if sliced_path:
		return sliced_path.get_concatenated_names()
	else:
		push_warning("GameData: Could not get sliced path for node=%s" % item_node.get_path())
		return ""

func is_item_taken(item_node: Node) -> bool:
	if not levelItems.has(levelName):
		levelItems[levelName] = []
	var item_key: String = _get_item_key(item_node)
	return levelItems[levelName].find(item_key) >= 0 if item_key else false


func record_item_taken(item_node: Node) -> void:
	if not levelItems.has(levelName):
		levelItems[levelName] = []
	var item_key: String = _get_item_key(item_node)
	if item_key and levelItems[levelName].find(item_key) < 0:
		print_debug("Record item(%s:%s) taken in level=%s" % [item_key, item_node.get_path(), levelName])
		levelItems[levelName].append(item_key)


func has_solved_puzzle() -> bool:
	return solvedPuzzles.get(levelName, false)


func record_puzzle_solved() -> void:
	solvedPuzzles[levelName] = true


func has_turned_on_lights() -> bool:
	return turnedOnLights.get(levelName, false)


func record_lights_turned_on() -> void:
	turnedOnLights[levelName] = true


func record_location(global_pos: Vector2) -> void:
	lastLocation[levelName] = global_pos


func get_last_location() -> Vector2:
	return lastLocation.get(levelName, Vector2.INF)


func has_last_location() -> bool:
	return lastLocation.has(levelName)


func _get_level_bounded_state_id(node: Node) -> String:
	return "%s:%s" % [levelName, _get_item_key(node)]

func has_unlocked_door(exitNode: LevelExit) -> bool:
	return unlockedDoors.get(_get_level_bounded_state_id(exitNode), false)


func record_unlocked_door(exitNode: LevelExit) -> void:
	unlockedDoors[_get_level_bounded_state_id(exitNode)] = true


func get_gate_state(gateNode: Gate, default_state: bool = false) -> bool:
	return gateStates.get(_get_level_bounded_state_id(gateNode), default_state)


func record_gate_state(gateNode: Gate) -> void:
	gateStates[_get_level_bounded_state_id(gateNode)] = gateNode.is_open
	emit_changed()


func get_key_count() -> int:
	return inventory_items.get("key", 0)


func has_room_key(key_id: String) -> bool:
	return room_keys.has(key_id)

func register_room_key(key_id: String) -> void:
	room_keys.append(key_id)
	emit_changed()

func add_item_to_inventory(item_name, qty) -> void:
	if inventory_items.has(item_name):
		inventory_items[item_name] += qty
	else:
		inventory_items[item_name] = qty
	emit_changed()

func remove_item_from_inventory(item_name, qty) -> void:
	if not inventory_items.has(item_name): return
	
	if inventory_items[item_name]-qty <= 0:
		inventory_items.erase(item_name)
	else:
		inventory_items[item_name] -= qty
		
	emit_changed()

func add_costume_to_collection(costume) -> void:
	costumes_collection[costume] = 1
	emit_changed()


func reset_player_health() -> void:
	playerHealth = STARTING_HEALTH


func get_score() -> int:
	return goldCount


func get_food_count() -> int:
	var n := 0
	for id in inventory_items:
		if inventory_items[id] > 0:
			var item_data: ItemData = ItemDb.get_item(id)
			if item_data.heals_hp > 0:
				n += inventory_items[id]
	return n


func get_trap_count() -> int:
	return inventory_items.get("basket_trap", 0)

const LEVEL_NAMES = {
	"level1": "Test Level 1",
	"level2": "Test Level 2",
	"level2_lights": "Test Level 2",
	"level3": "Test Level 3",
}
func get_level_display_name() -> String:
	return LEVEL_NAMES.get(
		levelName,
		levelName.replace("level_", "").replace("_lights", "").capitalize()
	)
