class_name LoadLevelButton
extends Button

@export_file_path("*.tscn") var target_level: String

## Is this the first button to take the focus?
@export var primary_button := false

func _ready() -> void:
	pressed.connect(_on_pressed)
	if primary_button:
		grab_focus.call_deferred()
	if not target_level:
		push_error("No target level defined for %s" % name)

func _on_pressed() -> void:
	Main.get_instance().load_level(target_level)
