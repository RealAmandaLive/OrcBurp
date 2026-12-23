class_name Main extends Node2D

const PLAYER_GROUP: StringName = &"Player"

static var instance: Main
static func get_instance() -> Main:
	assert(instance)
	return instance

static func get_player() -> Player:
	return get_instance().current_level_root.get_tree().get_first_node_in_group(PLAYER_GROUP)

static var data: GameData = GameData.new()

@export_file_path("*.tscn") var first_level: String

var current_level_path: String
var current_level_root: Node = null
var is_changing_level: bool = false

@onready var hud: HUD = %HUD
@onready var main_menu: CanvasLayer = $MainMenu

func p(args): print_rich("[bgcolor=white][color=black]Main : ", args)

func _enter_tree() -> void:
	assert(not instance)
	instance = self

func _exit_tree() -> void:
	assert(instance == self)
	instance = null


func _ready() -> void:
	#setup level
	hud.force_screen_faded()
	current_level_root = get_node("levelRoot")
	get_tree().paused = true
	## NOTE we are loading the level twice here--levelRoot is a scene in Main with the level
	## then we run load level which discards it and loads it again.
	#await load_level(first_level, true)
	main_menu.show()

#--------------
# Save/load game
#--------------

const NUM_SLOTS = 3
const SAVE_FILE_PATH = "user://saved_game_%d.tres"


func has_saved_game(slot: int = 0) -> bool:
	if slot == 0:
		for i in range(NUM_SLOTS):
			if has_saved_game(i + 1):
				return true
		return false
	return ResourceLoader.exists(SAVE_FILE_PATH % slot)


func get_save_data(slot: int = 1) -> GameData:
	return ResourceLoader.load(SAVE_FILE_PATH % slot)


# I can't believe godot doesn't have this built-in. I must be missing something
const MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
func get_formatted_datetime(dt_dict: Dictionary = {}) -> String:
	# year, month, day, weekday, hour, minute, and second
	var now = Time.get_datetime_dict_from_system() if dt_dict.is_empty() else dt_dict.duplicate()
	now["month"] = MONTHS[now["month"] - 1]
	now["apm"] = "pm" if now["hour"] > 12 else "am"
	now["hour"] = wrapi(now["hour"], 1, 13)
	now["minute"] = "%02d" % now["minute"]
	now["second"] = "%02d" % now["second"]
	return "{day} {month}, {year} {hour}:{minute}:{second}{apm}".format(now)


func save_game(slot: int = 1) -> void:
	p("Saving game %d" % slot)
	data.last_save_time = get_formatted_datetime()
	ResourceSaver.save(data, SAVE_FILE_PATH % slot)
	data.saved.emit()


func load_game(slot: int = 1) -> void:
	var new_data: GameData = ResourceLoader.load(SAVE_FILE_PATH % slot)
	# TODO: this isn't really safe if we start nesting levels, which someone will probably do eventually
	var level_file: String = "res://scenes/%s.tscn" % [new_data.levelName]
	_preserve_data_signals(new_data, data)
	data = new_data
	await load_level(level_file, true)
	data.changed.emit()
	data.health_changed.emit(data.playerHealth)
	data.costume_changed.emit(data.active_costume)


func _preserve_data_signals(new_data: GameData, old_data: GameData) -> void:
	for c in old_data.changed.get_connections():
		new_data.changed.connect(c["callable"])
	for c in old_data.health_changed.get_connections():
		new_data.health_changed.connect(c["callable"])
	for c in old_data.costume_changed.get_connections():
		new_data.costume_changed.connect(c["callable"])
	for c in old_data.saved.get_connections():
		new_data.saved.connect(c["callable"])


func _input(event: InputEvent) -> void:
	if event.is_pressed() and !event.is_echo() and event is InputEventKey and event.keycode == KEY_1:
		save_game()
	if event.is_pressed() and !event.is_echo() and event is InputEventKey and event.keycode == KEY_2:
		p("Loading game")
		load_game()

#--------
# LEVEL MANAGE
#-------------

func start_new_game(slot: int) -> void:
	var new_data = GameData.new()
	new_data.save_slot = slot
	_preserve_data_signals(new_data, data)
	data = new_data
	get_tree().paused = false
	await load_level(first_level, true)
	data.changed.emit()
	data.health_changed.emit(data.playerHealth)


## Loads a level and fires a signal when finished.
func load_level(level_path: String, first_load: bool = false, fade_color: Color = Color.BLACK) -> void:
	if is_changing_level:
		push_error("Load Level called while already changing levels.")
		return

	p("changing level...")
	is_changing_level = true
	set_player_frozen(true) ## freeze current scene Gut
	get_tree().paused = false
	main_menu.hide()

	#fadeout
	if not first_load:
		hud.set_fade_color(fade_color)
		await hud.fade_to(1.0).finished
	
	if current_level_root:
		p("freeing %s" % current_level_root)
		current_level_root.queue_free()
	
	await get_tree().process_frame ## Wait for the objects to be freed
	
	#changes level
	#assert(FileAccess.file_exists(level_path), "Not a valid file path to load.")
	current_level_path = level_path
	Main.data.levelName = level_path.get_file().get_basename()
	current_level_root = load(level_path).instantiate()
	p("loaded %s (%s)" % [level_path, Main.data.levelName])
	
	add_child(current_level_root)
	current_level_root.name = "levelRoot"
	_setup_level(current_level_root)

	var light_switch: LevelExit = _find_light_switch()
	if light_switch and Main.data.has_turned_on_lights():
		is_changing_level = false
		await hud.tween_fade_color(light_switch.fade_color).finished
		await load_level(light_switch.target_level, true, light_switch.fade_color)
		# we don't want to fade out again because the load_level call already did it
		return
		
	## Freeze our new scene's Gut
	## I'm leaving this commented out because I'm not sure it's desired. I think
	## it's good when leaving the scene but it feels sticky when entering one.
	## It also causes a bug with the camera waiting for the fade to end before
	## clicking into position in the new scene.
	#set_player_frozen(true) 
	
	#fade in
	await hud.fade_to(0.0).finished
	
	is_changing_level = false
	set_player_frozen(false)
	if not first_load:
		save_game(data.save_slot)


func _find_light_switch() -> LevelExit:
	for node in current_level_root.get_children():
		if node is LevelExit and node.light_switch:
			return node
	return null

func _setup_level(level_root: Node) -> void:
	p("setting up level...")

	var temp_hud: Node = level_root.get_node_or_null("tempHUD")
	if temp_hud:
		temp_hud.queue_free()

	if level_root.has_meta("music"):
		BackgroundMusic.switch(level_root.get_meta("music"))
	else:
		BackgroundMusic.switch("action")

	#connect apples
	var apples = level_root.get_node_or_null("Apples")
	if apples: 
		for apple in apples.get_children():
			#apple.collected.connect(increase_applesCollected) ## moved signal to Player (health)
			pass
			
	#connect enemies
	var enemies = level_root.get_node_or_null("Enemies")
	if enemies: 
		for enemy in enemies.get_children():
			#enemy.gut_died.connect(_on_gut_died) ## moved signal to Player (health)
			pass
	
	# connect gut
	var players = get_tree().get_nodes_in_group(PLAYER_GROUP)
	if players:
		for node in players:
			if node is Player:
				node.died.connect(_on_gut_died)
				if Main.data.has_last_location():
					node.global_position = Main.data.get_last_location()
	
	p("level setup done.")

func set_player_frozen(toot: bool) -> void:
	for n: Node in get_tree().get_nodes_in_group(PLAYER_GROUP):
		n.process_mode = Node.PROCESS_MODE_DISABLED if toot else Node.PROCESS_MODE_INHERIT

# ---------
# SIGNAL HANDLERS
# ---------
func _on_gut_died():
	if is_changing_level:
		push_warning("Gut died while level changing. Check if this is intended behavior")
		
	await load_level(current_level_path, false)
	data.reset_player_health()
