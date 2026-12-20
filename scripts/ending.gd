extends Control
## Pantalla final: el perrito llegó con su familia.


func _ready() -> void:
	$Center/VBox/Stats.text = "Sustos en el camino: %d" % GameManager.deaths
	$Center/VBox/MenuButton.pressed.connect(GameManager.go_to_menu)
