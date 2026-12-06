class_name SaveSlotButton
extends Button

@export var slot: int = 1

func _ready() -> void:
	_update_label()
	pressed.connect(_on_pressed)


func _update_label() -> void:
	if Main.get_instance().has_saved_game(slot):
		var data := Main.get_instance().get_save_data(slot)
		text = "Slot %d - %s\n%s" % [slot, data.levelName, data.last_save_time]
	else:
		text = "Slot %d\n---" % slot


func _on_pressed() -> void:
	if Main.get_instance().has_saved_game(slot):
		Main.get_instance().load_game(slot)
	else:
		Main.get_instance().start_new_game(slot)
