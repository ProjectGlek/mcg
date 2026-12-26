extends Node

signal game_started
signal game_over

var score : int = 0
@export var drops : int = 0
var skins : Array[ShopItem]
var leveling_active := true

@onready var score_lable : Label = $GUI/Score
@onready var exp_bar : ProgressBar = $GUI/ExpContainer/ExpBar
@onready var player = $Player
@onready var camera = $Player/Camera2D
@onready var zoomSlider: HSlider = $PauseMenu/SettingsScroll/SettingsContainer/ZoomSettings/Slider


func _ready() -> void:
	$LoseMenu/StoreGrid/DefaultSkin.bought()
	$LoseMenu/StoreGrid/DefaultSkin.equiped()
	skins.append($LoseMenu/StoreGrid/DefaultSkin)
	exp_bar.value = 0
	change_drop(0)
	get_viewport().size_changed.connect(_update_camera_zoom)
	_update_camera_zoom()
	game_started.emit()
	
func _update_camera_zoom() -> void:
	var size := get_viewport().get_visible_rect().size
	var short_side := minf(size.x, size.y)
	if short_side <= 0.0:
		return
	var aspect := maxf(size.x, size.y) / short_side
	var weight := clampf(inverse_lerp(4.0 / 3.0, 21.0 / 9.0, aspect), 0.0, 1.0)
	var target_zoom := lerpf(0.73, 1.0, weight)

	zoomSlider.set_value_no_signal(target_zoom)
	_on_zoom_slider_value_changed(zoomSlider.value)

func _process(delta: float) -> void:
	pass
	

func _on_menu_button_pressed() -> void:
	get_tree().paused = true
	$GUI.hide()
	$PauseMenu.show()
	$LoseMenu.hide()


func _on_unpause_pressed() -> void:
	$GUI/PipaloLiteSafeArea/Control/PipaloLiteJoystick.release_all()	
	get_tree().paused = false
	$GUI.show()
	$PauseMenu.hide()
	$LoseMenu.hide()

func add_score(amount: int) -> void:
	score += amount
	score_lable.text = "СЧЁТ: " + str(score)
	
func _on_score_timer_timeout() -> void:
	add_score(1)


func _on_enemy_died(instance) -> void:
	add_score(3)
	add_exp(3)
	

func add_exp(amout : int) -> void:
	if leveling_active :
		player.gain_exp(amout)
		exp_bar.value = player.get_level_progress()

func _on_player_player_died() -> void:
	$Player.hide()
	$LoseMenu.show()
	$PauseMenu.hide()
	$GUI.hide()
	#get_tree().paused = true
	$MobSpawner.stop()
	$EventManager.stop()
	$Player.alive = false
	$GUI/PipaloLiteSafeArea/Control/PipaloLiteJoystick.release_all()
	$LoseMenu/FinalScore.text = "ИТОГОВЫЙ СЧЁТ: " + str(score)
	get_tree().call_group("Enemies", "queue_free")
	get_tree().call_group("Drops", "queue_free")
	game_over.emit()


func _on_restart_pressed() -> void:
	$Player.position = Vector2()
	$Player.show()
	$Player.hp_bar.value = $Player.hp_bar.max_value
	$GUI.show()
	$LoseMenu.hide()
	$PauseMenu.hide()
	score = 0
	score_lable.text = "СЧЁТ: " + str(score)
	$Player.alive = true
	$Player.hp_bar.hide()
	#get_tree().paused = false
	#reset_joystick_actions()
	game_started.emit()
	$MobSpawner.start()
	$EventManager.start()

func _on_mob_drop_picked() -> void:
	change_drop(1)


func _on_skin_bought(item : ShopItem) -> void:
	if drops >= item.data.price:
		change_drop(-item.data.price)
		item.bought()
		skins.append(item)
	
func change_drop(amount : int) -> void: 
	drops += amount
	$GUI/HBoxContainer/Drops.text = str(drops)
	$LoseMenu/HBoxContainer/Drops.text = str(drops)

func _on_skin_equiped(item: ShopItem) -> void:
	$Player.set_skin(item.data.id)
	item.equiped()
	for skin in skins:
		if skin.data.id != item.data.id:
			skin.unequiped()

func _on_player_new_level(level: int) -> void:
	get_tree().paused = true
	$GUI/ExpContainer/Lvl.text = "Lvl. " + str(level)
	var aviable_skills : Array[Skill] = player.aviable_skills
	aviable_skills.shuffle()
	$LvlUpMenu/SkillsContainer/Skill1.init(aviable_skills[0])
	$LvlUpMenu/SkillsContainer/Skill2.init(aviable_skills[1])
	$LvlUpMenu/SkillsContainer/Skill3.init(aviable_skills[2])
	$GUI.hide()
	$LvlUpMenu.show()


func _on_skill_applied(name: String, value: float) -> void:
	player.apply_skill(name, value)
	$GUI.show()
	$LvlUpMenu.hide()
	$GUI/PipaloLiteSafeArea/Control/PipaloLiteJoystick.release_all()	
	get_tree().paused = false

func _on_zoom_slider_value_changed(value: float) -> void:
	camera.zoom = Vector2(value, value)
	$PauseMenu/SettingsScroll/SettingsContainer/ZoomSettings/Value.text = str(value) + " x"

func _on_zoom_plus_button_pressed() -> void:
	zoomSlider.value += zoomSlider.step
	$PauseMenu/SettingsScroll/SettingsContainer/ZoomSettings/Value.text = str(zoomSlider.value) + " x"
	
func _on_zoom_minus_button_pressed() -> void:
	zoomSlider.value -= zoomSlider.step
	$PauseMenu/SettingsScroll/SettingsContainer/ZoomSettings/Value.text = str(zoomSlider.value) + " x"

func _on_leveling_checkbox_toggled(toggled_on: bool) -> void:
	leveling_active = !toggled_on
