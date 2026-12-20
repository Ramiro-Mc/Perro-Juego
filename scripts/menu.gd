extends Control
## Menú principal.

@onready var credits: Label = $Center/VBox/Credits


func _ready() -> void:
	credits.visible = false
	$Center/VBox/PlayButton.pressed.connect(GameManager.start_game)
	$Center/VBox/CreditsButton.pressed.connect(func(): credits.visible = not credits.visible)
