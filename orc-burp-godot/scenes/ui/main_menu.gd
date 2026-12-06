extends CanvasLayer

@onready var primary_menu: VBoxContainer = %PrimaryMenu
@onready var dev_menu: VBoxContainer = %DevMenu
@onready var save_slot_menu: VBoxContainer = %SaveSlotMenu
@onready var play_button: Button = %PlayButton

func _ready() -> void:
	primary_menu.show()
	dev_menu.hide()
	save_slot_menu.hide()
	play_button.grab_focus()


func _on_new_game_button_pressed() -> void:
	primary_menu.hide()
	dev_menu.hide()
	save_slot_menu.show()
	save_slot_menu.get_child(0).grab_focus()


func _on_credits_button_pressed() -> void:
	pass # Replace with function body.


func _on_hide_dev_menu_pressed() -> void:
	dev_menu.hide()


func _on_back_button_pressed() -> void:
	save_slot_menu.hide()
	primary_menu.show()


func _on_dev_menu_button_pressed() -> void:
	primary_menu.hide()
	dev_menu.show()
	dev_menu.get_child(1).grab_focus()
