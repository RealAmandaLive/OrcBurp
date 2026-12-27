extends Node

@onready var inventory_ui = $"../Inventory"

func _input(event):
	if event.is_action_pressed(&"inventory"):
		get_viewport().set_input_as_handled()
		if get_tree().paused:
			get_tree().paused = false
			BackgroundMusic.set_muffled(false)
			inventory_ui.hide()
			inventory_ui.process_mode = Node.PROCESS_MODE_DISABLED
		else:
			get_tree().paused = true
			BackgroundMusic.set_muffled(true)
			inventory_ui.show()
			inventory_ui.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	elif event.is_action_pressed(&"ui_cancel") and inventory_ui.visible:
		get_viewport().set_input_as_handled()
		get_tree().paused = false
		BackgroundMusic.set_muffled(false)
		inventory_ui.hide()
		inventory_ui.process_mode = Node.PROCESS_MODE_DISABLED
		
	# -----
	# for debugging inventory function only
	# -----
	
	#if event.is_action_pressed("ui_accept"):
		#if get_tree().paused:
			#for item in ItemDb.items:
				#Main.data.add_item_to_inventory(item.id, 1)
			#for costume in CostumeDb.costumes:
				#Main.data.add_costume_to_collection(costume.id)

	# ----
	# end
	# ---
