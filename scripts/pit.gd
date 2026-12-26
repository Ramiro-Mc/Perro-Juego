extends Threat
## Pozo de obra en la vereda. Si el perrito pasa sin puente, se cae.
## Solución (MOUSE): arrastrar de un borde del pozo al otro para tender una tabla.

@export var width := 56.0

const HOLE := preload("res://art/objetos/pozo.png")
const CONE := preload("res://art/objetos/conito.png")
const PLANK := preload("res://art/objetos/tabla.png")
const ART_SCALE := 0.2375

var bridged := false


func _init() -> void:
	rewind_props.append_array(["bridged"])


func _ready() -> void:
	super()
	side = "mouse"
	pushable = false


func _dangerous_now() -> bool:
	return false


func _update(_delta: float) -> void:
	if bridged:
		return
	var dog := get_dog()
	if dog and dog.is_alive() and absf(dog.global_position.x - global_position.x) < width / 2.0 - 6.0:
		dog.fall_into(global_position + Vector2(0, HOLE.get_height() * ART_SCALE * 0.5 - 2.0))


func left_edge() -> Vector2:
	return global_position + Vector2(-width / 2.0, -2)


func right_edge() -> Vector2:
	return global_position + Vector2(width / 2.0, -2)


## Lo llama el dios cuando el jugador traza una línea. Devuelve true si alcanza de borde a borde.
func try_bridge(from: Vector2, to: Vector2) -> bool:
	if bridged:
		return false
	var a := minf(from.x, to.x)
	var b := maxf(from.x, to.x)
	var ground := global_position.y
	if a <= left_edge().x + 10.0 and b >= right_edge().x - 10.0 and absf(from.y - ground) < 45.0 and absf(to.y - ground) < 45.0:
		bridged = true
		GameManager.play_sound("bridge")
		queue_redraw()
		return true
	return false


func about_to_hit(dog_position: Vector2) -> bool:
	return not bridged and dog_position.x > left_edge().x - 40.0 and dog_position.x < left_edge().x


## Un pozo no se puede ir: si está pegado a la banderita, al volver ya tiene la tabla puesta.
func clear_for_retry(dog: Node2D) -> void:
	var ahead := global_position.x - dog.global_position.x
	if active and not bridged and ahead > 0.0 and ahead < 100.0:
		bridged = true


func in_reach(dog_position: Vector2, reach: float) -> bool:
	return not bridged and global_position.x - dog_position.x < reach * 1.1 and global_position.x > dog_position.x - width


func visual_position() -> Vector2:
	return global_position + Vector2(0, -10)


func _draw() -> void:
	var w := width
	draw_texture_rect(HOLE, Rect2(-w / 2.0 - 1.0, -2.0, w + 2.0, HOLE.get_height() * ART_SCALE), false)
	var cone := CONE.get_size() * ART_SCALE
	for x in [-w / 2.0 - 8.0, w / 2.0 + 8.0]:
		draw_texture_rect(CONE, Rect2(x - cone.x / 2.0, -cone.y + 1.0, cone.x, cone.y), false)
	if bridged:
		draw_texture_rect(PLANK, Rect2(-w / 2.0 - 7.0, -7.0, w + 14.0, PLANK.get_height() * ART_SCALE), false)
