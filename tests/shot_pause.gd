extends Node
## Captura de la pausa y del menú con el volumen.
var _t := 0.0
var _step := 0
func _ready() -> void:
	if get_parent() != get_tree().root or get_tree().current_scene == self:
		var copy = get_script().new()
		copy.name = "ShotPause"
		get_tree().root.add_child.call_deferred(copy)
		set_process(false)
		get_tree().change_scene_to_file.call_deferred(GameManager.MENU_SCENE)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
func _process(d: float) -> void:
	_t += d
	if _t < 1.5:
		return
	_t = 0.0
	get_viewport().get_texture().get_image().save_png("/tmp/shots4/pause_%d.png" % _step)
	_step += 1
	if _step == 1:
		GameManager.load_level(0)
	elif _step == 2:
		var ev := InputEventAction.new()
		ev.action = "back_to_menu"
		ev.pressed = true
		Input.parse_input_event(ev)
	elif _step == 3:
		print("pausado=", get_tree().paused)
		var ev := InputEventAction.new()
		ev.action = "back_to_menu"
		ev.pressed = true
		Input.parse_input_event(ev)
	else:
		print("pausado=", get_tree().paused)
		get_tree().quit()
