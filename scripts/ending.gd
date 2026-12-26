extends Control
## Pantalla final: el perrito llegó con su familia.

const DOG := preload("res://art/perro_dormido_01.png")


func _ready() -> void:
	WoodSign.add_backdrop(self, "barrio", Color(1.12, 0.93, 0.72))
	var board := WoodSign.make_board(self)
	WoodSign.add_title(board, "The puppy is back with his family!", Rect2(360, 110, 1200, 170), 64, -0.8)
	var dog := TextureRect.new()
	dog.texture = DOG
	dog.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dog.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dog.position = Vector2(680, 480)
	dog.size = Vector2(560, 330)
	board.add_child(dog)
	var family := Family.new()
	family.with_house = false
	family.position = Vector2(1430, 806)
	family.scale = Vector2.ONE * 3.6
	board.add_child(family)
	var stats := "Scares along the way: %d   ·   Bones: %d of %d" % [GameManager.deaths, GameManager.total_bones(), GameManager.LEVELS.size() * GameManager.BONES_PER_LEVEL]
	WoodSign.add_title(board, stats, Rect2(480, 304, 960, 110), 42, 0.6)
	WoodSign.add_title(board, "Thanks for playing!", Rect2(670, 440, 580, 124), 50, -0.7)
	var back := WoodSign.new("Back to menu", Rect2(710, 890, 500, 124), 50, 1.0)
	back.pressed.connect(GameManager.go_to_menu)
	board.add_child(back)
	back.grab_focus.call_deferred()
