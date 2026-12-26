extends Threat
## Amenaza que viene por la vereda desde la izquierda o la derecha.
## kind (dibujo provisorio y sonido): "bici", "skate", "carrito", "perrero" (con red), "perro_bravo",
## "guardia" (guardia de la perrera haciendo su ronda con linterna: aparece aunque tapes los reflectores).
## Solución: lo liviano (bici, skate, perrero) se saca con Empuje (AA o DD). Lo pesado (carrito, perro bravo,
## guardia) no se mueve con Empuje: hace falta el Muro (mantener A o D), y rebota contra la pared.

@export var from_right := false
@export var speed := 140.0
@export var kind := "bici"
## Sin uso: era el color de las formas provisorias. Los dibujos van con sus propios colores.
@export var color := Color("3f7fd9")
## A qué distancia del perrito aparece (fuera de la pantalla).
@export var spawn_distance := 420.0

const HEAVY_KINDS := ["carrito", "perro_bravo", "guardia"]
const CART := preload("res://art/objetos/carrito.png")
const ART_SCALE := 0.2375
## Cuánto más grande que los demás dibujos va el carrito, para que dé con el perrito.
const CART_SIZE := 1.35
const CATCHER := [preload("res://art/objetos/perrero_1.png"), preload("res://art/objetos/perrero_2.png"), preload("res://art/objetos/perrero_3.png"), preload("res://art/objetos/perrero_4.png")]
const GUARD := [preload("res://art/objetos/guardia_1.png"), preload("res://art/objetos/guardia_2.png"), preload("res://art/objetos/guardia_3.png"), preload("res://art/objetos/guardia_4.png")]
const BIKE := [preload("res://art/objetos/bici_1.png"), preload("res://art/objetos/bici_2.png"), preload("res://art/objetos/bici_3.png")]
const SKATE := [preload("res://art/objetos/patineta_1.png"), preload("res://art/objetos/patineta_2.png"), preload("res://art/objetos/patineta_3.png"), preload("res://art/objetos/patineta_4.png")]
const ANGRY_DOG := [preload("res://art/objetos/perro_bravo_1.png"), preload("res://art/objetos/perro_bravo_2.png"), preload("res://art/objetos/perro_bravo_3.png"), preload("res://art/objetos/perro_bravo_4.png"), preload("res://art/objetos/perro_bravo_5.png"), preload("res://art/objetos/perro_bravo_6.png"), preload("res://art/objetos/perro_bravo_7.png"), preload("res://art/objetos/perro_bravo_8.png")]
## Cuadros por segundo de todas las animaciones.
const WALK_FPS := 6.0
## Dónde está el centro del cuerpo y el piso dentro de cada cuadro (en píxeles del dibujo).
const WALK_PIVOT := Vector2(65, 271)
const BIKE_PIVOT := Vector2(202, 231)
const SKATE_PIVOT := Vector2(140, 59)
const ANGRY_DOG_PIVOT := Vector2(152, 190)
## Cuánto más adelante del centro llega el dibujo en lo que es más largo que lo demás (píxeles). El choque se alarga
## esto de cada lado, y aparece, se empuja y rebota esto más lejos: así da el mismo tiempo para reaccionar que lo corto.
const EXTRA_REACH := {"bici": 19.0, "skate": 14.0, "carrito": 9.0}
## Altura del centro del dibujo, para los efectos y las teclas (lo demás: la de threat.gd).
const VISUAL_HEIGHT := {"bici": 27.0, "carrito": 28.0}
const SOUNDS := {"bici": "bike_bell", "skate": "skate_roll", "carrito": "cart_rattle", "perrero": "dogcatcher", "perro_bravo": "big_bark", "guardia": "dogcatcher"}

var _velocity := Vector2.ZERO
var _spin := 0.0
var _life := 0.0
var _max_life := 14.0  # segundos hasta que se va sola
var _hits_left := 1
var _knockback := 0.0  # segundos que le quedan retrocediendo


func _init() -> void:
	rewind_props.append_array(["_velocity", "_spin", "_life", "_hits_left", "_knockback"])


func _ready() -> void:
	super()
	side = "right" if from_right else "left"
	if kind in HEAVY_KINDS:
		heavy = true
	if extra_reach() > 0.0:
		var collision: CollisionShape2D = $CollisionShape2D
		collision.shape = collision.shape.duplicate()  # la forma es la misma para todas: se agranda solo la de esta
		collision.shape.size.x += extra_reach() * 2.0


func extra_reach() -> float:
	return EXTRA_REACH.get(kind, 0.0)


func visual_position() -> Vector2:
	return global_position + Vector2(0, -VISUAL_HEIGHT.get(kind, 15.0))


## En el editor, la posición es más o menos donde se cruza con el perrito. Hasta que aparece espera escondida.
func place_from_editor(floor_y: float) -> void:
	super(floor_y)
	position = HIDDEN_PLACE


## Se frena lo que se acerca al perrito, no su velocidad suelta: si no, las de la izquierda (que lo corren) tardarían
## muchísimo más que las de la derecha.
func slow_down(pace: float, dog_speed: float) -> void:
	var dog_part := dog_speed if from_right else -dog_speed
	speed = (speed + dog_part) * pace - dog_part
	trigger_lead /= pace
	_max_life /= pace


func _on_activate(dog: Node2D) -> void:
	var dir := -1.0 if from_right else 1.0
	global_position.x = dog.global_position.x - dir * (spawn_distance + extra_reach())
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
	if _life > _max_life:
		retire()


func about_to_hit(dog_position: Vector2) -> bool:
	var dx := dog_position.x - global_position.x
	return absf(dx) < 48.0 + extra_reach() and signf(dx) == signf(_velocity.x)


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
	if kind == "skate":
		GameManager.play_sound("skate_thrown")


func _draw() -> void:
	if not pushed:
		draw_offscreen_arrow()
	if has_art():
		return
	var flip := -1.0 if from_right else 1.0
	match kind:
		"bici":
			_draw_frames(BIKE, BIKE_PIVOT, flip)
		"skate":
			_draw_frames(SKATE, SKATE_PIVOT, flip)
		"carrito":
			var size := CART.get_size() * ART_SCALE * CART_SIZE
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(flip, 1.0))
			draw_texture_rect(CART, Rect2(-size.x / 2.0, -size.y + 1.0, size.x, size.y), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"perrero":
			_draw_frames(CATCHER, WALK_PIVOT, flip)
		"guardia":
			# la luz de la linterna
			var lamp := Vector2(24 * flip, -40)
			draw_colored_polygon(PackedVector2Array([lamp + Vector2(0, -4), lamp + Vector2(40 * flip, 18), lamp + Vector2(40 * flip, 36), lamp + Vector2(0, 4)]), Color(1, 1, 0.7, 0.25))
			_draw_frames(GUARD, WALK_PIVOT, flip)
		"perro_bravo":
			_draw_frames(ANGRY_DOG, ANGRY_DOG_PIVOT, flip)
			if slow >= 1.0:
				Tipo.draw_outlined(self, Vector2(-12, -50), "GRR", Tipo.LABEL, Color(1, 0.55, 0.5))


## Dibuja el cuadro que toca de la animación, con el punto pivot en el piso. Todos miran a la derecha: si viene del otro lado, se da vuelta.
func _draw_frames(frames: Array, pivot: Vector2, flip: float) -> void:
	var art: Texture2D = frames[int(_life * WALK_FPS) % frames.size()]
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(flip * ART_SCALE, ART_SCALE))
	draw_texture(art, -pivot)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
