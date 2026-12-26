extends Threat
## La camioneta de la perrera persigue al perrito desde la izquierda todo el nivel.
## Se acerca de a poco; si lo alcanza, lo atrapa. NO se puede empujar: hay que usar las otras amenazas
## en su contra. La frenan (y la mandan para atrás):
##   - una bici, skate o carrito empujado que sale volando y la choca,
##   - algo que cae, agarrado y tirado encima de ella,
##   - las piedras de granizo que no deshiciste y le caen encima.

## Cuánto más rápido que el perrito avanza (píxeles por segundo).
@export var chase_gain := 14.0
## Con el perrito asustado (quieto) avanza más despacio: tiene que dar tiempo a acariciarlo.
@export var scared_chase_speed := 32.0
## A qué distancia arranca, detrás del perrito.
@export var start_distance := 340.0
## Cuánto la hace retroceder un choque (bici o lo que cae) y una piedra de granizo.
@export var crash_distance := 170.0
@export var hail_distance := 35.0

const ART := [preload("res://art/objetos/camioneta_1.png"), preload("res://art/objetos/camioneta_2.png"), preload("res://art/objetos/camioneta_3.png"), preload("res://art/objetos/camioneta_4.png")]
const ART_SCALE := 0.2375
const ART_FPS := 6.0
## Punto del dibujo que va en la posición de la camioneta, en el piso. La trompa queda 36 px adelante.
const ART_PIVOT := Vector2(284, 220)

var _knockback := 0.0
var _knock_speed := 0.0
var _dizzy := 0.0
var _hit_by := {}  # lo que ya la chocó (para que no cuente dos veces)
var _bounce := 0.0


func _init() -> void:
	rewind_props.append_array(["_knockback", "_knock_speed", "_dizzy", "_hit_by"])


func _ready() -> void:
	super()
	side = "chase"
	pushable = false
	push_priority = -1
	add_to_group("hail_targets")


## La golpea algo: retrocede `distance` píxeles en 0.6 s y queda mareada.
func knock(distance: float) -> void:
	_knockback = 0.6
	_knock_speed = distance / 0.6
	_dizzy = 1.2
	GameManager.play_sound("van_hit")


func hit_by_hail(x: float) -> void:
	if active and not retired and absf(x - global_position.x) < 45.0:
		knock(hail_distance)


func blocks_checkpoint(dog: Node2D) -> bool:
	return active and not retired and dog.global_position.x - global_position.x < 160.0


## En el editor, la posición es donde está el perrito cuando arranca. Hasta entonces espera escondida.
func place_from_editor(floor_y: float) -> void:
	super(floor_y)
	position = HIDDEN_PLACE


func _on_activate(dog: Node2D) -> void:
	global_position = Vector2(dog.global_position.x - start_distance, dog.global_position.y)
	GameManager.play_sound("van_engine")


func _dangerous_now() -> bool:
	return false


func _update(delta: float) -> void:
	_bounce += delta
	_dizzy = maxf(0.0, _dizzy - delta)
	var dog := get_dog()
	if dog == null:
		return
	_check_crashes()
	if _knockback > 0.0:
		_knockback -= delta
		global_position.x -= _knock_speed * delta
		return
	global_position.x += (scared_chase_speed if dog.is_scared() else dog.walk_speed + chase_gain) * delta
	if dog.is_alive() and dog.global_position.x - global_position.x < 34.0:
		dog.die()


## Bicis empujadas que salen volando y cosas tiradas que le pegan.
func _check_crashes() -> void:
	for threat in get_tree().get_nodes_in_group("threats"):
		if threat == self or not threat.active or threat.retired or _hit_by.has(threat.name):
			continue
		var flying := false
		if threat.has_method("can_grab"):
			flying = threat.state == threat.State.THROWN
		elif threat.get("from_right") != null and threat.pushed:
			flying = true
		if flying and absf(threat.visual_position().x - global_position.x) < 45.0:
			_hit_by[threat.name] = true
			knock(crash_distance)
			threat.retire()


func can_be_pushed() -> bool:
	return false


func about_to_hit(dog_position: Vector2) -> bool:
	return dog_position.x - global_position.x < 48.0


func in_close_zone(dog_position: Vector2) -> bool:
	return dog_position.x - global_position.x < 75.0


func visual_position() -> Vector2:
	return global_position + Vector2(0, -25)


func _draw() -> void:
	draw_offscreen_arrow()
	if has_art():
		return
	var y := -absf(sin(_bounce * 12.0)) * 1.5
	draw_set_transform(Vector2(0, y), 0.0, Vector2.ONE * ART_SCALE)
	draw_texture(ART[int(_bounce * ART_FPS) % ART.size()], -ART_PIVOT)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _dizzy > 0.0:
		# estrellitas de mareo
		for i in 3:
			var a := _bounce * 6.0 + i * TAU / 3.0
			draw_circle(Vector2(-8 + cos(a) * 16.0, -60 + sin(a) * 4.0), 2.5, Color(1, 0.9, 0.3))
