extends Resource
class_name EnemyTypeData

@export_group("Globals")
@export var enemy_script : Script
@export var name : String
@export var baseScene : PackedScene
@export var frames : SpriteFrames
@export_group("Hitbox")
@export var hitbox : Shape2D
@export var hitbox_position : Vector2 = Vector2(0, 0)
@export_group("Behavior")
@export var behavior_script : Script
@export var speed = 200
@export var health = 2
