# this script runs on a tilemap during initialization
# and spawns godot scenes in place of specific tiles
# (such as barrels, coins, treasure chests, etc)

extends TileMapLayer

@export var tile_to_scene: Dictionary[Vector2i, PackedScene] = {}
@export var set_camera_limit_top := true
@export var set_camera_limit_bottom := true
@export var set_camera_limit_left := true
@export var set_camera_limit_right := true

func _ready() -> void:
	print("tile_map_inits - spawning chests and barrels")
	replace_tiles_with_scenes.call_deferred() # wait for other things to settle
	update_camera_limits.call_deferred()

func update_camera_limits() -> void:
	# every now any then, when loading a new level, the old camera is still
	# active when we hit this point. I suspect we only need to wait one frame
	# but it's close to launch so we'll be a little bit extra and wait a few
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	var cam: Camera2D = get_viewport().get_camera_2d()
	if not cam:
		return
	if set_camera_limit_bottom and cam.limit_bottom == 10000000:
		cam.limit_bottom *= -1
	if set_camera_limit_right and cam.limit_right == 10000000:
		cam.limit_right *= -1
	if set_camera_limit_top and cam.limit_top == -10000000:
		cam.limit_top *= -1
	if set_camera_limit_left and cam.limit_left == -10000000:
		cam.limit_left *= -1
	var used := get_used_rect()
	var min_coords: Vector2 = to_global(map_to_local(used.position)) - Vector2(tile_set.tile_size) * scale / 2.0
	var max_coords: Vector2 = to_global(map_to_local(used.position + used.size)) - Vector2(tile_set.tile_size) * scale / 2.0
	#prints("cam limits", cam.get_path(), used, min_coords, max_coords)
	if set_camera_limit_left:
		cam.limit_left = min(cam.limit_left, min_coords.x)
	if set_camera_limit_top:
		cam.limit_top = min(cam.limit_top, min_coords.y)
	if set_camera_limit_right:
		cam.limit_right = max(cam.limit_right, max_coords.x)
	if set_camera_limit_bottom:
		cam.limit_bottom = max(cam.limit_bottom, max_coords.y)

func replace_tiles_with_scenes() -> void:
	var target_parent := get_parent()

	for cell_coords: Vector2i in get_used_cells():
		# this is like [5,10] as in what tile TYPE it is
		var atlas_coords := get_cell_atlas_coords(cell_coords)
		#print(str(cell_coords.x)+","+str(cell_coords.y)+" contains tile "+str(atlas_coords.x)+","+str(atlas_coords.y))
		if tile_to_scene.has(atlas_coords):
			# print("this tile needs a replacement!")
			var scene: PackedScene = tile_to_scene[atlas_coords]
			erase_cell(cell_coords) # remove the placeholder tile
			
			var instance := scene.instantiate() as Node2D
			# Give the instance a stable name so that item tracking works as expected
			instance.name = _get_tile_name(scene, cell_coords)
			
			var world_pos := map_to_local(cell_coords)
			instance.global_position = to_global(world_pos)
			target_parent.add_child(instance) # add to game scene

			# some levels use a 2x scale and some only 1x. the crates
			# and barrels should match whatever the tileset uses
			if instance.has_method("set_sprite_scale"):
				instance.set_sprite_scale(scale)

static func _get_tile_name(scene:PackedScene, cell_coords:Vector2i) -> String:
	var root_node_name:String = scene.get_state().get_node_name(0)
	return "%s_%d_%d" % [root_node_name, cell_coords.x, cell_coords.y]
