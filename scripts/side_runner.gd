extends Threat
## Amenaza que viene por la vereda desde la izquierda o la derecha.
## kind (dibujo provisorio y sonido): "bici", "skate", "carrito", "perrero" (con red), "perro_bravo",
## "guardia" (guardia de la perrera haciendo su ronda con linterna: aparece aunque tapes los reflectores).
## Solución: lo liviano (bici, skate, perrero) se saca con Empuje (AA o DD). Lo pesado (carrito, perro bravo,
## guardia) no se mueve con Empuje: hace falta el Muro (mantener A o D), y rebota contra la pared.

@export var from_right := false
@export var speed := 140.0
@export var kind := "bici"
@export var color := Color("3f7fd9")
## A qué distancia del perrito aparece (fuera de la pantalla).
@export var spawn_distance := 420.0

const HEAVY_KINDS := ["carrito", "perro_bravo", "guardia"]
const CART := preload("res://art/objetos/carrito.png")
const ART_SCALE := 0.2375
const CATCHER := [preload("res://art/objetos/perrero_1.png"), preload("res://art/objetos/perrero_2.png"), preload("res://art/objetos/perrero_3.png"), preload("res://art/objetos/perrero_4.png")]
const GUARD := [preload("res://art/objetos/guardia_1.png"), preload("res://art/objetos/guardia_2.png"), preload("res://art/objetos/guardia_3.png"), preload("res://art/objetos/guardia_4.png")]
## Cuadros por segundo al caminar.
const WALK_FPS := 6.0
## Dónde está el centro del cuerpo y el piso dentro de cada cuadro (en píxeles del dibujo).
const WALK_PIVOT := Vector2(65, 271)
const SOUNDS := {"bici": "bike_bell", "skate": "skate_roll", "carrito": "cart_rattle", "perrero": "dogcatcher", "perro_bravo": "big_bark", "guardia": "dogcatcher"}

var _velocity := Vector2.ZERO
var _spin := 0.0
var _life := 0.0
var _hits_left := 1
var _knockback := 0.0  # segundos que le quedan retrocediendo


func _init() -> void:
	rewind_props.append_array(["_velocity", "_spin", "_life", "_hits_left", "_knockback"])


func _ready() -> void:
	super()
	side = "right" if from_right else "left"
	if kind in HEAVY_KINDS:
		heavy = true


func _on_activate(dog: Node2D) -> void:
	var dir := -1.0 if from_right else 1.0
	global_position.x = dog.global_position.x - dir * spawn_distance
	global_position.y = dog.global_position.y
	_velocity = Vector2(dir * speed, 0)
	GameManager.play_sound(SOUNDS.get(kind, "bike_bell"))


func _update(delta: float) -> void:
	_life += delta
	if pushed:
		_velocity.y += 500.0 * delta
		rotation += _spin * delta
	if _knockback > 0.0:
		_knockback -= delta
		position.x -= signf(_velocity.x) * 220.0 * delta
		return
	position += _velocity * delta
	if _life > 14.0:
		retire()


func about_to_hit(dog_position: Vector2) -> bool:
	var dx := dog_position.x - global_position.x
	return absf(dx) < 48.0 and signf(dx) == signf(_velocity.x)


func push() -> void:
	if _hits_left > 1:
		_hits_left -= 1
		_knockback = 0.5
		GameManager.play_sound("big_bark")
		return
	super()


func _dangerous_now() -> bool:
	return _knockback <= 0.0


func _on_pushed() -> void:
	# Sale volando para atrás (el dios se la agarra con los humanos)
	_velocity = Vector2(-_velocity.x * 1.3, -280)
	_spin = 9.0 if _velocity.x > 0 else -9.0
	GameManager.play_sound("hand_push")


func _draw() -> void:
	if not pushed:
		draw_offscreen_arrow()
	if has_art():
		return
	var flip := -1.0 if from_right else 1.0
	var skin := Color("f1c27d")
	var wheel := Color("222222")
	match kind:
		"bici":
			draw_arc(Vector2(-14, -9), 9.0, 0, TAU, 20, wheel, 2.5)
			draw_arc(Vector2(14, -9), 9.0, 0, TAU, 20, wheel, 2.5)
			draw_line(Vector2(-14, -9), Vector2(0, -20), color, 3.0)
			draw_line(Vector2(0, -20), Vector2(14, -9), color, 3.0)
			draw_line(Vector2(0, -20), Vector2(10 * flip, -24), color, 3.0)
			draw_line(Vector2(-2, -22), Vector2(2 * flip, -40), Color("6b4b3a"), 4.0)
			draw_circle(Vector2(3 * flip, -46), 6.0, skin)
			draw_rect(Rect2(Vector2(7 * flip - 2, -50), Vector2(4, 6)), Color("333333"))  # celular
		"skate":
			draw_rect(Rect2(-14, -6, 28, 3), color)
			draw_circle(Vector2(-9, -2), 2.5, wheel)
			draw_circle(Vector2(9, -2), 2.5, wheel)
			draw_line(Vector2(-4, -6), Vector2(0, -30), Color("2b5d8a"), 4.0)
			draw_line(Vector2(4, -6), Vector2(0, -30), Color("2b5d8a"), 4.0)
			draw_line(Vector2(0, -30), Vector2(0, -46), color, 5.0)
			draw_circle(Vector2(0, -52), 6.0, skin)
		"carrito":
			var size := CART.get_size() * ART_SCALE
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(flip, 1.0))
			draw_texture_rect(CART, Rect2(-size.x / 2.0, -size.y + 1.0, size.x, size.y), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"perrero":
			_draw_walker(CATCHER, flip)
		"guardia":
			# la luz de la linterna
			var lamp := Vector2(24 * flip, -40)
			draw_colored_polygon(PackedVector2Array([lamp + Vector2(0, -4), lamp + Vector2(40 * flip, 18), lamp + Vector2(40 * flip, 36), lamp + Vector2(0, 4)]), Color(1, 1, 0.7, 0.25))
			_draw_walker(GUARD, flip)
		"perro_bravo":
			var fur := color
			draw_rect(Rect2(-22, -30, 44, 18), fur)
			draw_circle(Vector2(24 * flip, -32), 10.0, fur)
			for leg in [-16, -8, 8, 16]:
				draw_line(Vector2(leg, -12), Vector2(leg, 0), fur.darkened(0.2), 4.0)
			draw_line(Vector2(-22 * flip, -26), Vector2(-32 * flip, -38), fur, 3.0)
			draw_line(Vector2(26 * flip, -26), Vector2(34 * flip, -24), Color(1, 1, 1), 2.0)  # dientes
			draw_circle(Vector2(27 * flip, -36), 2.0, Color(1, 0.2, 0.2))
			if slow >= 1.0:
				draw_string(ThemeDB.fallback_font, Vector2(-10, -50), "GRR", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 0.3, 0.3))


## Dibuja el cuadro que toca de alguien caminando. Todos miran a la derecha: si viene del otro lado, se da vuelta.
func _draw_walker(frames: Array, flip: float) -> void:
	var art: Texture2D = frames[int(_life * WALK_FPS) % frames.size()]
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(flip * ART_SCALE, ART_SCALE))
	draw_texture(art, -WALK_PIVOT)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
