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
## Слайдер настроек
@export var SettingsSlider: HSlider
## Текст настроек
@export var SettingsText: Label
## Слайдер волны
@export var WaveSlider: HSlider
## Текст волны
@export var WaveSliderText: Label


##Waves settings
@onready var WaveInfo := $WaveUI/WaveUIContainer/WaveInfo
@onready var WaveBar := $WaveUI/WaveUIContainer/WaveBar

var wave_multiplyer : float = 1
var wave_capacity = 100
var wave_killed = 0
var spawned = 0
var wave_number = 1

func _on_game_started() -> void:
	start_wave(1)
	update_wave_UI()

func start_wave(wave_number : int) -> void :
	self.wave_number = wave_number
	spawned = 0
	wave_killed = 0
	wave_capacity = ( 60 + wave_number * 25 ) * wave_multiplyer
	wait_time = clamp(1.1 - wave_number / 10.0, 0.1, 1)
	var wave_color := Color.WHITE if wait_time >= 0.8 else (Color.YELLOW if wait_time >= 0.5 else Color.RED)
	WaveInfo.add_theme_color_override("font_color", wave_color)

func update_wave_UI() -> void : 
	WaveInfo.text = "Волна: " + str(wave_number)
	WaveBar.max_value = wave_capacity
	WaveBar.value = wave_killed
	
func add_wave_kills(killed : int) -> void : 
	wave_killed += killed
	if wave_killed >= wave_capacity :
		start_wave(wave_number + 1)
	update_wave_UI()
		
func can_be_spawned() -> bool : 
	return spawned < wave_capacity
##

func _ready() -> void:
	start_wave(1)

func _process(delta: float) -> void:
	pass

func _on_timeout() -> void:
	var i : int = 0
	while i < MaxMobs:
		i += 1
		if can_be_spawned() : 	
			spawn_mob() 
		var roll := randi_range(1, 10)
		if roll == 1:
			if can_be_spawned() : 		
				i += 1
				spawn_big_mob() 
		elif roll <= 5:
			if can_be_spawned() : 	
				i += 1
				spawn_small_mob() 


@export var score: Label

func spawn_mob() -> void :
	var enemy_data = Factory.EnemyTypes["twoside_dummy"]
	enemy_data.frames = load("res://scripts/enemies_system/twoside_enemy/medium/twoside_dummy_skin" + str(randi_range(1, 8)) + ".tres")
	Factory.spawn(create_spawn_pos(), Target, enemy_data)
	spawned += 1
	score.text = str(spawned)


func spawn_small_mob() -> void: 
	var enemy_data = Factory.EnemyTypes["twoside_dummy_small"]
	enemy_data.frames = load("res://scripts/enemies_system/twoside_enemy/small/twoside_dummy_small_skin" + str(randi_range(1, 4)) + ".tres")
	Factory.spawn(create_spawn_pos(), Target, enemy_data)
	spawned += 1
	
func spawn_big_mob() -> void: 
	var enemy_data = Factory.EnemyTypes["twoside_dummy_big"]
	enemy_data.frames = load("res://scripts/enemies_system/twoside_enemy/big/twoside_dummy_big_skin" + str(randi_range(1, 3)) + ".tres")
	Factory.spawn(create_spawn_pos(), Target, enemy_data)
	spawned += 1

func create_spawn_pos() -> Vector2:
	var radius := get_viewport().get_visible_rect().size.length() / 2# счетаим радиус от центра как пол идагонали устроства
	var randAngle := Vector2.from_angle(randf() * TAU)# рандомны угол тау это 2п радиан
	var position = Target.global_position + (randAngle * radius) / get_viewport().get_camera_2d().zoom  #и умнажаем единичный вектар по углу на радеус
	return position

func instance_died(instance) -> void:
	add_wave_kills(1)
	if randi_range(1, 3) == 1:
		var drop := Drop.instantiate()
		drop.global_position = instance.global_position
		drop.drop_picked.connect(drop_picked.emit)
		add_child(drop)


func _on_plus_button_pressed() -> void:
	SettingsSlider.value = SettingsSlider.value + 1
	MaxMobs = 2 + int(SettingsSlider.value)
	SettingsText.text = "+" + str(int(SettingsSlider.value)) + " врагов"

func _on_minus_button_pressed() -> void:
	SettingsSlider.value = SettingsSlider.value - 1
	MaxMobs = 2 + SettingsSlider.value
	SettingsText.text = "+" + str(int(SettingsSlider.value)) + " врагов"

func _on_slider_value_changed(value: float) -> void:
	MaxMobs = 2 + int(value)
	SettingsText.text = "+" + str(int(value)) + " врагов"

func _on_wave_slider_value_changed(value: float) -> void:
	wave_multiplyer = value
	WaveSliderText.text = str(value) + " x"
	wave_capacity = ( 60 + wave_number * 25 ) * wave_multiplyer
	update_wave_UI()

func _on_wave_plus_button_pressed() -> void:
	WaveSlider.value += WaveSlider.step
	wave_multiplyer = WaveSlider.value
	WaveSliderText.text = str(WaveSlider.value) + " x"
	wave_capacity = ( 60 + wave_number * 25 ) * wave_multiplyer
	update_wave_UI()

func _on_wave_minus_button_pressed() -> void:
	WaveSlider.value -= WaveSlider.step
	wave_multiplyer = WaveSlider.value
	WaveSliderText.text = str(WaveSlider.value) + " x"
	wave_capacity = ( 60 + wave_number * 25 ) * wave_multiplyer
	update_wave_UI()

func _on_enemy_spawn_checkbox_toggled(toggled_on: bool) -> void:
	paused = toggled_on
