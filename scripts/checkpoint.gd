extends Node2D
## Punto de control (banderita). Divide el nivel en secciones: cuando el perrito pasa por acá
## y no hay ninguna amenaza encima, se guarda el momento. Si después se lastima, el tiempo
## vuelve hasta el último punto de control (no al principio del nivel).
##
## ARTE: si le agregás un hijo Sprite2D, deja de dibujarse la banderita provisoria.

signal reached

## true cuando ya lo pasó (se guarda para rebobinar).
var taken := false
var _raise := 0.0  # 0 = bandera abajo, 1 = arriba
var rewind_props: Array[String] = ["taken", "_raise"]


func _ready() -> void:
	add_to_group("checkpoints")
	add_to_group("rewindable")
	z_index = 5


func _physics_process(delta: float) -> void:
	if taken:
		_raise = minf(1.0, _raise + delta * 2.0)
		queue_redraw()
		return
	var dog := get_tree().get_first_node_in_group("dog")
	if dog == null or not dog.is_walking() or dog.global_position.x < global_position.x:
		return
	if _calm(dog):
		taken = true
		GameManager.play_sound("checkpoint")
		reached.emit()


## Solo guarda si en ese momento no hay nada a punto de lastimarlo (si no, espera un toque más).
func _calm(dog: Node2D) -> bool:
	for threat in get_tree().get_nodes_in_group("threats"):
		if threat.blocks_checkpoint(dog):
			return false
	for zone in get_tree().get_nodes_in_group("hail_zones"):
		if zone.is_raining():
			return false
	for light in get_tree().get_nodes_in_group("searchlights"):
		if light.threatening() and light.time_to_hit(dog.global_position.x, dog.current_speed()) < 1.5:
			return false
	return true


func _draw() -> void:
	for child in get_children():
		if child is Sprite2D:
			return
	draw_line(Vector2(0, 0), Vector2(0, -46), Color("6b4b2a"), 3.0)
	var top := lerpf(-14.0, -46.0, _raise)
	var col := Color(1, 0.8, 0.25) if taken else Color(0.85, 0.85, 0.85)
	draw_colored_polygon(PackedVector2Array([Vector2(1, top), Vector2(20, top + 6), Vector2(1, top + 12)]), col)
	# huellita
	draw_circle(Vector2(8, top + 6), 2.2, Color(0.4, 0.25, 0.15))
