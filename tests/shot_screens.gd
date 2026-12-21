extends Node
## Capturas de la pantalla de elegir nivel y de la pantalla final (con progreso inventado, sin guardarlo).
var _t := 0.0
var _step := 0
func _ready() -> void:
	if get_parent() != get_tree().root or get_tree().current_scene == self:
		var copy = get_script().new()
		copy.name = "ShotScreens"
		get_tree().root.add_child.call_deferred(copy)
		set_process(false)
		GameManager.completed = [0, 1]
		GameManager.bones = {0: [true, true, false], 1: [true, false, false]}
		GameManager.best = {0: {"time": 83.4, "returns": 1}, 1: {"time": 101.0, "returns": 3}}
		get_tree().change_scene_to_file.call_deferred(GameManager.LEVEL_SELECT_SCENE)
		return
func _process(d: float) -> void:
	_t += d
	if _t < 1.0:
		return
	_t = 0.0
	var size := DisplayServer.window_get_size()
	get_viewport().get_texture().get_image().save_png("/tmp/shots4/screens_%dx%d_%d.png" % [size.x, size.y, _step])
	_step += 1
	if _step == 1:
		var end := LevelEnd.new()
		get_tree().current_scene.add_child(end)
		end.setup("El parque", "Se acurrucó bajo el banco.", [true, true, true], [true, false, false], 95.2, 2, 4, {"time": true}, false)
	else:
		get_tree().quit()
