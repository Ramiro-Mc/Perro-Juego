extends Node
@export var mode := "perfect"
@export var level := -1
func _ready() -> void:
	var bot = preload("res://tests/bot_niveles.gd").new()
	bot.mode = mode
	get_tree().root.add_child.call_deferred(bot)
	if level < 0:
		GameManager.start_game.call_deferred()
	else:
		GameManager.load_level.call_deferred(level)
