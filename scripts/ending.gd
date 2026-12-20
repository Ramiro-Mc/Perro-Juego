extends Control
## Pantalla final: el perrito llegó con su familia.


func _ready() -> void:
	$Center/VBox/Stats.text = "Sustos en el camino: %d   ·   Huesitos: %d de %d" % [GameManager.deaths, GameManager.total_bones(), GameManager.LEVELS.size() * GameManager.BONES_PER_LEVEL]
	$Center/VBox/MenuButton.pressed.connect(GameManager.go_to_menu)
