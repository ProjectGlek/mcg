class_name MobSpawner
extends Timer

signal enemy_died
signal drop_picked

## Сцена врага
@export var Enemy : PackedScene
## Сцена дропа
@export var Drop : PackedScene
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

func spawn_mob() -> void :
	var instace := Enemy.instantiate()
	var radius := get_viewport().get_visible_rect().size.length() / 2# счетаим радиус от центра как пол идагонали устроства
	var randAngle := Vector2.from_angle(randf() * TAU)# рандомны угол тау это 2п радиан
	instace.position = Target.global_position + randAngle * radius #и умнажаем единичный вектар по углу на радеус
	instace.target = get_node("../Player")
	instace.enemy_died.connect(instance_died.bind(instace))
	add_child(instace)

func instance_died(instance) -> void:
	if randi_range(1, 3) == 1:
		var drop := Drop.instantiate()
		drop.position = instance.position
		drop.drop_picked.connect(drop_picked.emit)
		add_child(drop)
	enemy_died.emit()
