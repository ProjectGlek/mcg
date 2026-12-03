extends Timer
class_name MobSpawner

signal drop_picked

## Фабрика
@export var Factory : EnemyFactory
## Сцена дропа
@export var Drop : PackedScene #под выпил
## Цель к которой летят враги
@export var Target : Node2D
## Максимальное количество мобов за тик
@export var MaxMobs : int
## Минимальная продолжительность одного тика в секундах
@export var MinTick : float
## Максимальная продолжительность одного тика в секундах
@export var MaxTick : float

func _ready() -> void:
	pass

func _process(delta: float) -> void:
	pass

func _on_timeout() -> void:
	for i in range(MaxMobs):
		spawn_mob() 
	var roll := randi_range(1, 10)
	if roll == 1:
		spawn_big_mob()
	elif roll <= 5:
		spawn_small_mob()

func spawn_mob() -> void :
	var enemy_data = Factory.EnemyTypes["twoside_dummy"]
	enemy_data.frames = load("res://scripts/enemies_system/twoside_enemy/medium/twoside_dummy_skin" + str(randi_range(1, 8)) + ".tres")
	Factory.spawn(create_spawn_pos(), Target, enemy_data)

func spawn_small_mob() -> void: 
	var enemy_data = Factory.EnemyTypes["twoside_dummy_small"]
	enemy_data.frames = load("res://scripts/enemies_system/twoside_enemy/small/twoside_dummy_small_skin" + str(randi_range(1, 4)) + ".tres")
	Factory.spawn(create_spawn_pos(), Target, enemy_data)
	
func spawn_big_mob() -> void: 
	var enemy_data = Factory.EnemyTypes["twoside_dummy_big"]
	enemy_data.frames = load("res://scripts/enemies_system/twoside_enemy/big/twoside_dummy_big_skin" + str(randi_range(1, 3)) + ".tres")
	Factory.spawn(create_spawn_pos(), Target, enemy_data)

func create_spawn_pos() -> Vector2:
	var radius := get_viewport().get_visible_rect().size.length() / 2# счетаим радиус от центра как пол идагонали устроства
	var randAngle := Vector2.from_angle(randf() * TAU)# рандомны угол тау это 2п радиан
	var position = Target.global_position + randAngle * radius #и умнажаем единичный вектар по углу на радеус
	return position

func instance_died(instance) -> void:
	if randi_range(1, 3) == 1:
		var drop := Drop.instantiate()
		drop.global_position = instance.global_position
		drop.drop_picked.connect(drop_picked.emit)
		add_child(drop)
