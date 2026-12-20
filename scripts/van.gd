extends Threat
## La camioneta de la perrera persigue al perrito desde la izquierda todo el nivel.
## Se acerca de a poco; si lo alcanza, lo atrapa. Con A (o ←) la mandás para atrás, pero vuelve.

## Cuánto más rápido que el perrito avanza (píxeles por segundo).
@export var chase_gain := 12.0
## A qué distancia arranca, detrás del perrito.
@export var start_distance := 300.0
## Cuánto la hace retroceder cada empujón.
@export var knockback_distance := 170.0

var _knockback := 0.0
var _bounce := 0.0


func _init() -> void:
	rewind_props.append_array(["_knockback"])


func _ready() -> void:
	super()
	side = "left"
	push_priority = -1


func _on_activate(dog: Node2D) -> void:
	global_position = Vector2(dog.global_position.x - start_distance, dog.global_position.y)
	GameManager.play_sound("van_engine")


func _dangerous_now() -> bool:
	return false


func _update(delta: float) -> void:
	_bounce += delta
	var dog := get_dog()
	if dog == null:
		return
	if _knockback > 0.0:
		_knockback -= delta
		global_position.x -= knockback_distance / 0.6 * delta
		return
	global_position.x += (dog.walk_speed + chase_gain) * delta
	if dog.is_alive() and dog.global_position.x - global_position.x < 34.0:
		dog.die()


func can_be_pushed() -> bool:
	return active and not retired and _knockback <= 0.0


func push() -> void:
	_knockback = 0.6
	GameManager.play_sound("hand_push")


func about_to_hit(dog_position: Vector2) -> bool:
	return dog_position.x - global_position.x < 48.0


func in_close_zone(dog_position: Vector2) -> bool:
	return dog_position.x - global_position.x < 60.0


func visual_position() -> Vector2:
	return global_position + Vector2(0, -25)


func _draw() -> void:
	draw_offscreen_arrow()
	if has_art():
		return
	var y := -absf(sin(_bounce * 12.0)) * 1.5
	var body := Color("e8e8e8")
	draw_rect(Rect2(-40, -44 + y, 62, 36), body)
	draw_colored_polygon(PackedVector2Array([Vector2(22, -44 + y), Vector2(36, -30 + y), Vector2(36, -8 + y), Vector2(22, -8 + y)]), body)
	draw_colored_polygon(PackedVector2Array([Vector2(24, -40 + y), Vector2(33, -30 + y), Vector2(24, -30 + y)]), Color("9fd3f0"))
	draw_rect(Rect2(-40, -30 + y, 62, 6), Color("3b6ea5"))
	draw_string(ThemeDB.fallback_font, Vector2(-36, -34 + y), "PERRERA", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("3b6ea5"))
	draw_circle(Vector2(-26, -6), 7.0, Color("222"))
	draw_circle(Vector2(22, -6), 7.0, Color("222"))
	# sirena
	var on := int(_bounce * 4.0) % 2 == 0
	draw_rect(Rect2(-8, -50 + y, 10, 6), Color(1, 0.2, 0.2) if on else Color(0.3, 0.3, 1))
