extends Node2D

@export var seconds_until_deleted = 5.0

var all_children:Array[Node2D]

func _ready() -> void:
	# FIXME: doesn't work because they are ALREADY no longer children
	# this is needed because debris are un-parented for physics reasons)
	var all_children := find_children("*", "Node2D", true, false)

	await get_tree().create_timer(seconds_until_deleted).timeout
	
	for kid in all_children:queue_free() # delete the other kids
	
	queue_free() # delete self
