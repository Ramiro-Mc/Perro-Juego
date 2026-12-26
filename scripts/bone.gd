extends Node2D
## Huesito: aparece flotando en su posición del editor cuando el perrito está a trigger_lead píxeles.
## Hay que agarrarlo con el mouse y arrastrarlo hasta el perrito antes de que desaparezca.
## Hay 3 por nivel (index 0, 1 y 2), cada uno más difícil: dura menos y se mueve más.

signal collected

const ART := preload("res://art/objetos/huesito.png")
const ART_SCALE := 0.2375

## Cuántos píxeles antes de llegar a este lugar el perrito lo hace aparecer.
@export var trigger_lead := 150.0
## x del nivel donde aparece (cuando el perrito llega ahí) y dónde, respecto del perrito.
## Salen de la posición en el editor.
var trigger_x := 1000.0
var spawn_offset := Vector2(150, -80)
## Segundos que dura antes de desaparecer.
@export var life := 3.5
## Cuál de los 3 huesitos del nivel es (0, 1 o 2).
@export var index := 0
## Hacia dónde se va moviendo mientras flota (píxeles por segundo).
@export var drift := Vector2.ZERO

enum State { WAITING, FLOATING, HELD, COLLECTED, GONE }
var rewind_props: Array[String] = ["state", "_left"]
var state := State.WAITING
var _left := 0.0
var _time := 0.0


func _ready() -> void:
	add_to_group("bones")
	add_to_group("rewindable")
	z_index = 30
	visible = false


## La llama el nivel al empezar, solo para los que están puestos en el editor. Acá la altura sí importa.
func place_from_editor(floor_y: float) -> void:
	trigger_x = position.x - trigger_lead
	spawn_offset = Vector2(trigger_lead, position.y - floor_y)
	position = Vector2.ZERO


func _physics_process(delta: float) -> void:
	_time += delta
	var dog := get_tree().get_first_node_in_group("dog")
	if dog == null:
		return
	match state:
		State.WAITING:
			if dog.global_position.x >= trigger_x and dog.is_alive():
				state = State.FLOATING
				visible = true
				global_position = dog.global_position + spawn_offset
				_left = life
				GameManager.play_sound("bone_appear")
		State.FLOATING:
			_left -= delta
			global_position += drift * delta
			global_position.y += sin(_time * 4.0) * 0.3
			if _left <= 0.0:
				state = State.GONE
				visible = false
		State.HELD:
			if global_position.distance_to(dog.global_position + Vector2(0, -25)) < 30.0:
				state = State.COLLECTED
				visible = false
				GameManager.play_sound("bone_get")
				collected.emit()
	queue_redraw()


func can_grab(world_pos: Vector2) -> bool:
	return state == State.FLOATING and world_pos.distance_to(global_position) < 34.0


func grab() -> void:
	state = State.HELD


func hold_at(world_pos: Vector2) -> void:
	global_position = world_pos


func after_rewind() -> void:
	if state == State.HELD:
		state = State.FLOATING


func release(_velocity: Vector2) -> void:
	if state == State.HELD:
		state = State.FLOATING


func _draw() -> void:
	draw_circle(Vector2.ZERO, 16.0, Color(1, 0.9, 0.5, 0.25 + 0.1 * sin(_time * 6.0)))
	draw_texture_rect(ART, Rect2(-ART.get_size() * ART_SCALE / 2.0, ART.get_size() * ART_SCALE), false)
	if state == State.FLOATING:
		draw_arc(Vector2.ZERO, 19.0, -PI / 2, -PI / 2 + TAU * (_left / life), 24, Color(1, 1, 1, 0.8), 2.0)
