extends Node
var times: Array[float] = []
var prefix := "s"
var t := 0.0
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
func _process(d: float) -> void:
	t += d / maxf(Engine.time_scale, 0.01)
	if not times.is_empty() and t >= times[0]:
		get_viewport().get_texture().get_image().save_png("/tmp/shots4/%s_%05.1f.png" % [prefix, times[0]])
		times.pop_front()
