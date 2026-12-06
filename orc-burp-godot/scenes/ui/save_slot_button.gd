class_name SaveSlotButton
extends Button

@export var slot: int = 1
@export var load_game_mode := false

var confirm_mode := false

func _ready() -> void:
	update_label()
	pressed.connect(_on_pressed)
	focus_exited.connect(_on_unfocus)


func update_label() -> void:
	var m = Main.get_instance()
	if confirm_mode:
		show()
		text = "Replace slot %d\nAre you sure?" % slot
	elif m.has_saved_game(slot):
		show()
		var data := m.get_save_data(slot)
		text = "%d: %s (%d)\n%s" % [
			slot, 
			data.get_level_display_name(),
			data.get_score(),
			data.last_save_time,
		]
	elif load_game_mode:
		hide()
	else:
		show()
		text = "Slot %d\n(empty)" % slot


func _on_pressed() -> void:
	var m = Main.get_instance()
	if m.has_saved_game(slot):
		if load_game_mode:
			m.load_game(slot)
		elif confirm_mode:
			m.start_new_game(slot)
		else:
			confirm_mode = true
			update_label()
	else:
		m.start_new_game(slot)


func _on_unfocus() -> void:
	confirm_mode = false
	update_label()
