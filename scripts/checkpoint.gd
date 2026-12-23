extends Node2D
## Punto de control (banderita). Divide el nivel en secciones: cuando el perrito pasa por acá
## y no hay ninguna amenaza encima, se guarda el momento. Si después se lastima, el tiempo
## vuelve hasta el último punto de control (no al principio del nivel).
##
## ARTE: si le agregás un hijo Sprite2D, deja de dibujarse la banderita provisoria.

signal reached

const POLE := preload("res://art/objetos/banderita_palo.png")
const CLOTH := [
	preload("res://art/objetos/banderita_tela_1.png"),
	preload("res://art/objetos/banderita_tela_2.png"),
	preload("res://art/objetos/banderita_tela_3.png"),
]
const CLOTH_FPS := 6.0
## Cuánto más abajo está la tela antes de que pase el perrito.
const CLOTH_LOW := 28.0
const ART_SCALE := 0.2375

## true cuando ya lo pasó (se guarda para rebobinar).
var taken := false
var _raise := 0.0  # 0 = bandera abajo, 1 = arriba
var rewind_props: Array[String] = ["taken", "_raise"]


func _ready() -> void:
	add_to_group("checkpoints")
	add_to_group("rewindable")
	z_index = 5


func _physics_process(delta: float) -> void:
	queue_redraw()
	if taken:
		_raise = minf(1.0, _raise + delta * 2.0)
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
	# La tela ondea siempre y sube por el palo cuando el perrito pasa.
	var frame := int(Time.get_ticks_msec() / 1000.0 * CLOTH_FPS + global_position.x) % CLOTH.size()
	var drop := lerpf(CLOTH_LOW, 0.0, _raise) / ART_SCALE
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * ART_SCALE)
	draw_texture(CLOTH[frame], Vector2(9, -249 + drop), Color(0.82, 0.82, 0.86).lerp(Color.WHITE, _raise))
	draw_texture(POLE, Vector2(-16, -255))
	draw_set_transform(Vector2.ZERO)
