extends Node
@export var mode := "perfect"
@export var level := -1
## Esquema de controles: "normal", "mouse" o "combo" (también se puede pasar con la variable de entorno CONTROL).
@export var control_mode := "normal"
func _ready() -> void:
	var env := OS.get_environment("CONTROL")
	GameManager.control_mode = env if env in GameManager.CONTROL_MODES else control_mode
	var bot = preload("res://tests/bot_niveles.gd").new()
	bot.mode = mode
	get_tree().root.add_child.call_deferred(bot)
	if level < 0:
		GameManager.start_game.call_deferred()
	else:
		GameManager.load_level.call_deferred(level)
