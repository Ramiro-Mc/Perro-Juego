extends Node
func _ready() -> void:
	var bot = preload("res://tests/bot_niveles.gd").new()
	get_tree().root.add_child.call_deferred(bot)
	for i in 4:
		GameManager.bones[i] = [true, true, true]
	GameManager._step = 7
	GameManager.next_step.call_deferred()
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.timeout.connect(func(): print("slides=", GameManager.current_slides, " escena=", get_tree().current_scene.name if get_tree().current_scene else "-"))
	get_tree().root.add_child.call_deferred(t)
