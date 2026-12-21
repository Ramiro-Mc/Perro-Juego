extends Node
## Capturas a distintas resoluciones: menú, slides y niveles. Uso: --resolution 2560x1080 res://tests/shot_res.tscn
var _t := 0.0
var _step := 0
var _plan := [["menu", 1.0], ["slides", 2.5], ["level0", 9.0], ["level1", 14.0], ["level3", 14.0]]
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if get_parent() != get_tree().root or get_tree().current_scene == self:
		# se muda a la raíz para sobrevivir a los cambios de escena
		var copy = get_script().new()
		copy.name = "ShotRes"
		get_tree().root.add_child.call_deferred(copy)
		set_process(false)
		get_tree().change_scene_to_file.call_deferred("res://scenes/menu.tscn")
		return
func _process(d: float) -> void:
	_t += d / maxf(Engine.time_scale, 0.01)
	if _step >= _plan.size():
		get_tree().quit()
		return
	if _t >= _plan[_step][1]:
		var size := DisplayServer.window_get_size()
		get_viewport().get_texture().get_image().save_png("/tmp/shots4/res_%dx%d_%s.png" % [size.x, size.y, _plan[_step][0]])
		_step += 1
		_t = 0.0
		if _step < _plan.size():
			var nxt: String = _plan[_step][0]
			if nxt == "slides":
				GameManager.start_game()
			elif nxt.begins_with("level"):
				var bot = preload("res://tests/bot_niveles.gd").new()
				if get_tree().root.get_node_or_null("Bot") == null:
					bot.name = "Bot"
					get_tree().root.add_child(bot)
				GameManager.load_level(int(nxt.substr(5)))
