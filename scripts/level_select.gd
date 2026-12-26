extends Control
## Pantalla para elegir nivel: los 4 niveles con sus huesitos, candado en los que faltan desbloquear
## y las mejores marcas. El progreso se guarda solo (también en la versión web).
## Un nivel se desbloquea al terminar el anterior.


func _ready() -> void:
	GameManager.play_music("menu")
	GameManager.play_ambience("parque")
	WoodSign.add_backdrop(self)
	var board := WoodSign.make_board(self)
	WoodSign.add_title(board, "Choose a level", Rect2(620, 44, 680, 136), 64, -1.0)
	var totals := "Difficulty: %s\nTotal bones: %d of %d" % [GameManager.DIFFICULTIES[GameManager.difficulty]["name"], GameManager.total_bones(), GameManager.LEVELS.size() * GameManager.BONES_PER_LEVEL]
	WoodSign.add_title(board, totals, Rect2(1440, 50, 420, 130), 34, 1.0)
	var back := WoodSign.new("Back to menu", Rect2(60, 60, 360, 104), 38, -1.0)
	back.pressed.connect(GameManager.go_to_menu)
	board.add_child(back)
	var first_card: WoodSign = null
	for i in GameManager.LEVELS.size():
		var card := _card(board, i)
		if first_card == null and GameManager.is_unlocked(i):
			first_card = card
	if first_card:
		first_card.grab_focus.call_deferred()


## Cartel de un nivel: la vista del lugar, el nombre, los huesitos y las mejores marcas. Se aprieta entero.
func _card(board: Control, i: int) -> WoodSign:
	var unlocked := GameManager.is_unlocked(i)
	var spot := Vector2(60 + i * 462, [262, 292, 254, 286][i])
	WoodSign.add_post(board, spot.x + 207, spot.y + 540, 1080)
	var card := WoodSign.new("", Rect2(spot, Vector2(414, 560)), 40, [-1.2, 0.9, -0.8, 1.2][i])
	card.disabled = not unlocked
	card.pressed.connect(GameManager.play_from_select.bind(i))
	board.add_child(card)
	if not unlocked:
		card.focus_mode = Control.FOCUS_NONE
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", SignButton.paper_style(SignButton.INK, 0, 0))
	frame.position = Vector2(25, 25)
	frame.size = Vector2(364, 229)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(frame)
	var view := TextureRect.new()
	view.texture = load("res://art/ui/niveles/nivel_%d.png" % (i + 1))
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.position = Vector2(30, 30)
	view.size = Vector2(354, 219)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(view)
	card.add_ink("Level %d" % (i + 1), Rect2(30, 260, 354, 40), 30)
	card.add_ink(GameManager.LEVEL_NAMES[i], Rect2(30, 298, 354, 60), 46, true)
	var bones := BoneRow.new(GameManager.bones_of(i), 3.2)
	bones.position = Vector2((414 - 78 * 3.2) / 2.0, 364)
	bones.size = Vector2(78, 20) * 3.2
	card.add_child(bones)
	var record: Dictionary = GameManager.best.get(i, {})
	var info := "Not played yet"
	if not unlocked:
		info = "Locked\nFinish level %d" % i
		view.modulate = Color(1, 1, 1, 0.3)
	elif record.has("time"):
		info = "Best time: %s\nFewest returns: %d" % [format_time(record["time"]), record["returns"]]
	card.add_ink(info, Rect2(30, 436, 354, 96), 32)
	return card


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back_to_menu"):
		GameManager.go_to_menu()


static func format_time(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]
