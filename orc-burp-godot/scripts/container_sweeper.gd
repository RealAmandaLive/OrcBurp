## Sweeps the level for barrels and chests that need to be triggered from burps or toots
class_name ContainerSweeper extends Node

const MAX_RESULTS:int = 64
const TRIGGERABLE_COLLISION_MASK:int = 1 << 7 # Layer 8

var _shape_rid:RID

func _enter_tree() -> void:
	if not _shape_rid:
		_shape_rid = PhysicsServer2D.rectangle_shape_create()
	
	
func _exit_tree() -> void:
	if _shape_rid:
		PhysicsServer2D.free_rid(_shape_rid)
		
func loot_sweep(pos:Vector2, size:Vector2, direction:Vector2) -> void:
	var world := get_viewport().world_2d
	if not world:
		return
	
	var box_extent := size / 2.0
	PhysicsServer2D.shape_set_data(_shape_rid, box_extent)
	
	var space_state := world.direct_space_state
	
	# Offset since extent is centered on local origin
	var sweep_pos:Vector2 = pos + box_extent * direction
	
	var params := PhysicsShapeQueryParameters2D.new()
	params.collide_with_areas = true
	params.collide_with_bodies = false
	params.shape_rid = _shape_rid
	params.transform = Transform2D(direction.angle(), sweep_pos)
	params.collision_mask = TRIGGERABLE_COLLISION_MASK
	
	var results:Array[Dictionary]  = space_state.intersect_shape(params, MAX_RESULTS)
	var triggerables:Array[Node]
	
	for result in results:
		var triggerable:Node = _get_triggerable(result.get("collider"))
		if triggerable and triggerable not in triggerables:
			triggerables.push_back(triggerable)
	
	
	if OS.is_debug_build():
		print_debug("%s: loot_sweep found %d candidate results and %d triggerables at pos=%s; size=%s; direction=%s"
			 % [name, results.size(), triggerables.size(), pos, size, direction])
			
	for triggerable in triggerables:
		if triggerable.has_method("trigger"):
			triggerable.trigger()
	
func _get_triggerable(collider:Node) -> Node:
	var node := collider
	while node:
		if node.is_in_group("Triggerable"):
			return node
		node = node.get_parent()
	return null
