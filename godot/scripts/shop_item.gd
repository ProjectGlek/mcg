extends VBoxContainer
class_name ShopItem

signal skinBought(data : ShopItem)
signal skinEquiped(data : ShopItem)

@export var data : SkinData
var skin_bought : bool = false
var skin_equiped : bool = false

func _ready() -> void:
	$SkinName.text = data.name
	$PriceContainer/Price.text = str(data.price)
	$Preview.texture = data.preview


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_buy_button_pressed() -> void:
	if not skin_bought:
		skinBought.emit(self)
	elif not skin_equiped:
		skinEquiped.emit(self)

func bought() -> void:
	$BuyButton.text = "Надеть"
	$PriceContainer/Price.text = "Куплено"
	$PriceContainer/CurrencyIcon.hide()
	skin_bought = true

func equiped() -> void:
	if skin_bought:
		$BuyButton.text = "Надето"
		$BuyButton.add_theme_color_override("font_color", Color.GREEN)
		$BuyButton.add_theme_color_override("font_hover_color", Color.GREEN)
		$BuyButton.add_theme_color_override("font_pressed_color", Color.GREEN)
	
func unequiped() -> void:
	if skin_bought:
		$BuyButton.text = "Надеть"
		$BuyButton.add_theme_color_override("font_color", Color(0.875, 0.875, 0.875, 1))
		$BuyButton.add_theme_color_override("font_hover_color", Color(0.95, 0.95, 0.95, 1))
		$BuyButton.add_theme_color_override("font_pressed_color", Color.WHITE)
