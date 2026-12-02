extends Resource
class_name CostumeData

enum CostumeType { Hat, Clothe }

@export var id: String
@export var name: String
@export_multiline var description: String
@export var type: CostumeType
@export var texture : Texture
@export var texture_offset: Vector2
@export var toot_texture: Texture2D
@export var toot_gradient: GradientTexture1D
