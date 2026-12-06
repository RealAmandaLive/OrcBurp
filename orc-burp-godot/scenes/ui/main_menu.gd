extends CanvasLayer

@onready var primary_menu: VBoxContainer = %PrimaryMenu
@onready var dev_menu: VBoxContainer = %DevMenu
@onready var save_slot_menu: VBoxContainer = %SaveSlotMenu
@onready var new_game_button: Button = %NewGameButton
@onready var load_game_button: Button = %LoadGameButton

func _ready() -> void:
	update_view_state()


func update_view_state() -> void:
	primary_menu.show()
	dev_menu.hide()
	save_slot_menu.hide()
	if Main.get_instance().has_saved_game():
		load_game_button.show()
		load_game_button.grab_focus()
	else:
		load_game_button.hide()
		new_game_button.grab_focus()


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
