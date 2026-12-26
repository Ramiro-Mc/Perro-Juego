extends Control
## Menú de dificultades: Normal, Muy difícil (se abre al terminar el juego) y Límite (con los 12 huesitos).
## Elegir una vuelve al menú con esa dificultad puesta. Las terminadas llevan un huesito dorado al lado del nombre. Los datos están en GameManager.DIFFICULTIES.


func _ready() -> void:
	GameManager.play_music("menu")
	GameManager.play_ambience("menu")
	WoodSign.add_backdrop(self)
	var board := WoodSign.make_board(self)
	WoodSign.add_title(board, "Choose a difficulty", Rect2(560, 60, 800, 140), 64, -1.0)
	WoodSign.add_title(board, "Each one keeps its own progress", Rect2(620, 218, 680, 86), 34, 0.6)
	var back := WoodSign.new("Back to menu", Rect2(60, 60, 360, 104), 38, -1.0)
	back.pressed.connect(GameManager.go_to_menu)
	board.add_child(back)
	for i in GameManager.DIFFICULTIES.size():
		_card(board, i)


## Cartel de una dificultad. Se aprieta entero.
func _card(board: Control, i: int) -> void:
	var info: Dictionary = GameManager.DIFFICULTIES[i]
	var unlocked := GameManager.difficulty_unlocked(i)
	var chosen := GameManager.difficulty == i
	var spot := Vector2(120 + i * 580, [390, 420, 382][i])
	WoodSign.add_post(board, spot.x + 260, spot.y + 320, 1080)
	var card := WoodSign.new("", Rect2(spot, Vector2(520, 340)), 40, [-1.2, 0.9, -0.8][i])
	card.disabled = not unlocked
	card.pressed.connect(func():
		GameManager.set_difficulty(i)
		GameManager.go_to_menu())
	board.add_child(card)
	var finished := GameManager.difficulty_finished(i)
	# con el huesito dorado, el nombre se corre a la izquierda para que queden centrados los dos
	card.add_ink(info["name"], Rect2(-15 if finished else 30, 30, 460, 90), 62, true)
	if finished:
		var name_width := ThemeDB.fallback_font.get_string_size(info["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 62).x
		card.add_child(BoneRow.golden(Vector2(215 + name_width / 2.0 + 52, 77), 76))
	card.add_ink(info["text"] if unlocked else info["unlock"], Rect2(30, 120, 460, 110), 34)
	card.add_ink("Locked" if not unlocked else ("Selected" if chosen else "Select"), Rect2(30, 236, 460, 70), 42, true)
	if not unlocked:
		card.focus_mode = Control.FOCUS_NONE
		card.modulate = Color(0.86, 0.86, 0.88)
	if chosen:
		card.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back_to_menu"):
		GameManager.go_to_menu()
