extends Threat
## Pozo de obra en la vereda. Si el perrito pasa sin puente, se cae.
## Solución (MOUSE): arrastrar de un borde del pozo al otro para tender una tabla.

@export var width := 56.0

var bridged := false


func _init() -> void:
	rewind_props.append_array(["bridged"])


func _ready() -> void:
	super()
	side = "mouse"
	pushable = false


func _dangerous_now() -> bool:
	return false


func set_frozen(_value: bool) -> void:
	pass  # congelar el tiempo no tapa pozos


func _update(_delta: float) -> void:
	if bridged:
		return
	var dog := get_dog()
	if dog and dog.is_alive() and absf(dog.global_position.x - global_position.x) < width / 2.0 - 6.0:
		dog.die()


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


func blocks_checkpoint(dog: Node2D) -> bool:
	return super(dog) and not bridged and global_position.x > dog.global_position.x


func in_reach(dog_position: Vector2, reach: float) -> bool:
	return not bridged and global_position.x - dog_position.x < reach * 1.6 and global_position.x > dog_position.x - width


func visual_position() -> Vector2:
	return global_position + Vector2(0, -10)


func _draw() -> void:
	var w := width
	draw_rect(Rect2(-w / 2.0, -1, w, 24), Color("1d1712"))
	draw_rect(Rect2(-w / 2.0, -1, w, 4), Color("3a2e24"))
	# conitos
	for x in [-w / 2.0 - 8.0, w / 2.0 + 8.0]:
		draw_colored_polygon(PackedVector2Array([Vector2(x - 5, 0), Vector2(x + 5, 0), Vector2(x, -14)]), Color("ff7a1a"))
		draw_line(Vector2(x - 3, -5), Vector2(x + 3, -5), Color.WHITE, 2.0)
	if bridged:
		draw_rect(Rect2(-w / 2.0 - 6, -6, w + 12, 7), Color("a0703c"))
		draw_rect(Rect2(-w / 2.0 - 6, -6, w + 12, 7), Color("5e3d1c"), false, 1.5)
