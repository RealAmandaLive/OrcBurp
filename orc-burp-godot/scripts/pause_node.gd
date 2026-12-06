extends Node

@onready var main_menu: MainMenu = $"../MainMenu"

func _input(event):
	if event.is_action_pressed("pause"):
		if main_menu.is_on_pause_menu():
			get_tree().paused = false
			main_menu.hide_pause_menu()
			get_viewport().set_input_as_handled()
		elif !main_menu.visible:
			get_tree().paused = true
			main_menu.show_pause_menu()
			get_viewport().set_input_as_handled()
