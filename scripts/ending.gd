extends Control
## Pantalla final: el perrito llegó con su familia.


func _ready() -> void:
	$Center/VBox/Stats.text = "Scares along the way: %d   ·   Bones: %d of %d" % [GameManager.deaths, GameManager.total_bones(), GameManager.LEVELS.size() * GameManager.BONES_PER_LEVEL]
	$Center/VBox/MenuButton.pressed.connect(GameManager.go_to_menu)
