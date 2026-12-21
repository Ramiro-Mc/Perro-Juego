extends Control
## Menú principal.

@onready var credits: Label = $Center/VBox/Credits


func _ready() -> void:
	credits.visible = false
	$Center/VBox/PlayButton.pressed.connect(GameManager.start_game)
	$Center/VBox/CreditsButton.pressed.connect(func(): credits.visible = not credits.visible)
	# Elegir nivel (con lo que ya se jugó guardado)
	var select := Button.new()
	select.name = "LevelSelectButton"
	select.text = "Elegir nivel"
	select.add_theme_font_size_override("font_size", 14)
	$Center/VBox.add_child(select)
	$Center/VBox.move_child(select, $Center/VBox/PlayButton.get_index() + 1)
	select.pressed.connect(GameManager.go_to_level_select)
	# Volumen de música y efectos
	var volume := VolumeControls.new(11)
	volume.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	$Center/VBox.add_child(volume)
	$Center/VBox.move_child(volume, $Center/VBox/CreditsButton.get_index())

