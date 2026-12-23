class_name MainMenu
extends CanvasLayer

@onready var primary_menu: VBoxContainer = %PrimaryMenu
@onready var dev_menu: VBoxContainer = %DevMenu
@onready var save_slot_menu: VBoxContainer = %SaveSlotMenu
@onready var new_game_button: Button = %NewGameButton
@onready var load_game_button: Button = %LoadGameButton
@onready var pause_menu: VBoxContainer = %PauseMenu

func _ready() -> void:
	update_view_state()
	BackgroundMusic.set_muffled(false)


func update_view_state() -> void:
	primary_menu.show()
	dev_menu.hide()
	save_slot_menu.hide()
	pause_menu.hide()
	if Main.get_instance().has_saved_game():
		load_game_button.show()
		load_game_button.grab_focus()
	else:
		load_game_button.hide()
		new_game_button.grab_focus()


func is_on_pause_menu() -> bool:
	return pause_menu.visible


func show_pause_menu() -> void:
	show()
	dev_menu.hide()
	primary_menu.hide()
	save_slot_menu.hide()
	pause_menu.show()
	pause_menu.get_child(1).grab_focus()
	BackgroundMusic.set_muffled(true)


func hide_pause_menu() -> void:
	hide()
	pause_menu.hide()
	BackgroundMusic.set_muffled(false)


func _on_new_game_button_pressed() -> void:
	primary_menu.hide()
	dev_menu.hide()
	save_slot_menu.show()
	save_slot_menu.get_child(0).grab_focus()
	for c in save_slot_menu.get_children():
		if c is SaveSlotButton:
			c.load_game_mode = false
			c.confirm_mode = false
			c.update_label()


func _on_load_game_button_pressed() -> void:
	primary_menu.hide()
	dev_menu.hide()
	save_slot_menu.show()
	save_slot_menu.get_child(0).grab_focus()
	for c in save_slot_menu.get_children():
		if c is SaveSlotButton:
			c.load_game_mode = true
			c.confirm_mode = false
			c.update_label()


func _on_credits_button_pressed() -> void:
	pass # Replace with function body.


func _on_hide_dev_menu_pressed() -> void:
	dev_menu.hide()
	primary_menu.show()
	new_game_button.grab_focus()


func _on_back_button_pressed() -> void:
	save_slot_menu.hide()
	primary_menu.show()
	new_game_button.grab_focus()


func _on_dev_menu_button_pressed() -> void:
	primary_menu.hide()
	dev_menu.show()
	dev_menu.get_child(1).grab_focus()


func _on_return_to_game_pressed() -> void:
	get_tree().paused = false
	hide_pause_menu()


func _on_back_to_title_pressed() -> void:
	get_tree().paused = true
	Main.get_instance().current_level_root.hide()
	dev_menu.hide()
	pause_menu.hide()
	save_slot_menu.hide()
	primary_menu.show()
	primary_menu.get_child(2).grab_focus()
	BackgroundMusic.set_muffled(false)
	BackgroundMusic.switch("title")


func _on_save_game_pressed() -> void:
	Main.get_instance().save_game(Main.data.save_slot)
	hide_pause_menu()
	get_tree().paused = false

# these functions let players use gamepad directions+A
# or spacebar and arrow keys to navigate menus
func _on_new_game_button_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		_on_new_game_button_pressed()
func _on_load_game_button_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		_on_load_game_button_pressed()
func _on_credits_button_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		_on_credits_button_pressed()
func _on_dev_menu_button_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		_on_dev_menu_button_pressed()
func _on_return_to_game_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		_on_return_to_game_pressed()
func _on_save_game_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		_on_save_game_pressed()
func _on_back_to_title_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		_on_back_to_title_pressed()
func _on_slot_1_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		print("FIXME: click slot using spacebar/gamepad")
func _on_slot_2_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		print("FIXME: click slot using spacebar/gamepad")
func _on_slot_3_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		print("FIXME: click slot using spacebar/gamepad")
func _on_back_button_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		_on_back_button_pressed()
func _on_level_1_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		print("FIXME: click level using spacebar/gamepad")
func _on_undercroft_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		print("FIXME: click level using spacebar/gamepad")
func _on_rookery_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		print("FIXME: click level using spacebar/gamepad")
func _on_courtyard_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		print("FIXME: click level using spacebar/gamepad")
func _on_hide_dev_menu_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		_on_dev_menu_button_pressed()
