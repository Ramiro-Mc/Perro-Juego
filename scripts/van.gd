extends Threat
## La camioneta de la perrera persigue al perrito desde la izquierda todo el nivel.
## Si la trompa lo toca, lo atrapa. NO se puede empujar: hay que tirarle cosas.
## Tiene tramos donde acelera: se ponen a mano en el nivel (scenes/objects/van_surge.tscn).
## La frenan:
##   - algo que cae, agarrado y tirado encima de ella: es lo que más la aleja, y le corta la acelerada,
##   - una bici, skate o carrito que venga de la izquierda, empujado (hoy no hay en ningún nivel): igual que lo anterior,
##   - el Muro: la aleja un poco y no la deja pasar mientras dura,
##   - el Lento: mientras dura va a la par del perrito, sin acercarse,
##   - las piedras de granizo que no deshiciste y le caen encima: la alejan apenas.

## Cuánto más rápido que el perrito avanza (píxeles por segundo).
@export var chase_gain := 26.0
## Con el perrito asustado (quieto) avanza más despacio: tiene que dar tiempo a acariciarlo.
@export var scared_chase_speed := 32.0
## A qué distancia arranca, detrás del perrito.
@export var start_distance := 340.0
## Cuánto la hace retroceder un choque (bici o lo que cae), el Muro y una piedra de granizo.
@export var crash_distance := 170.0
@export var wall_distance := 40.0
@export var hail_distance := 10.0
## Nunca queda más lejos que esto, por más cosas que le tiren: apenas afuera de la pantalla, siempre por volver.
@export var max_distance := 370.0
## Al volver a una banderita arranca por lo menos a esta distancia, para que siempre dé tiempo.
@export var retry_distance := 300.0
## Tamaño del dibujo (1 = unos 100 x 50 px). La trompa queda siempre en el mismo lugar: crece hacia atrás y hacia arriba.
@export var art_size := 1.8

const ART := [preload("res://art/objetos/camioneta_1.png"), preload("res://art/objetos/camioneta_2.png"), preload("res://art/objetos/camioneta_3.png"), preload("res://art/objetos/camioneta_4.png")]
const ART_SCALE := 0.2375
const ART_FPS := 6.0
## Acelerando, los dibujos pasan más rápido.
const SURGE_FPS := 14.0
## Dónde están la trompa y el piso en el dibujo, y cuánto miden la camioneta de largo y de alto (en píxeles del dibujo).
const ART_NOSE := Vector2(440, 220)
const ART_BODY := Vector2(432, 215)
## La trompa va esta distancia adelante de la posición.
const NOSE := 36.0
## Lo atrapa cuando la trompa le toca la cola: a esta distancia entre la posición y el perrito.
const CATCH_DISTANCE := NOSE + 18.0

var _knockback := 0.0
var _knock_speed := 0.0
var _dizzy := 0.0
var _hit_by := {}  # lo que ya la chocó (para que no cuente dos veces)
var _bounce := 0.0
var _frame := 0.0
var _surge: Node2D = null  # el tramo donde está acelerando (null = va normal)
var _surge_done := ""  # el tramo que ya se cortó con un golpe: hasta el próximo no acelera


func _init() -> void:
	rewind_props.append_array(["_knockback", "_knock_speed", "_dizzy", "_hit_by", "_surge_done"])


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
	var body := _body()
	if active and not retired and x > body.position.x and x < body.end.x:
		knock(hail_distance)


## La camioneta tal como se ve, en el mundo.
func _body() -> Rect2:
	var size := ART_BODY * ART_SCALE * art_size
	return Rect2(global_position + Vector2(NOSE - size.x, -size.y), size)


## Chocó contra el Muro: retrocede menos que con algo que le tiran.
func wall_hit() -> void:
	knock(wall_distance)


func after_rewind() -> void:
	super()
	var dog := get_dog()
	if active and not retired and dog:
		global_position.x = minf(global_position.x, dog.global_position.x - retry_distance)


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
	_update_surge(dog)
	_frame += delta * (SURGE_FPS if _surge else ART_FPS)
	if _knockback > 0.0:
		_knockback -= delta
		global_position.x -= _knock_speed * delta
		return
	if dog.is_scared():
		global_position.x += scared_chase_speed * delta
	elif slow < 1.0 and dog.is_walking():
		global_position.x += dog.walk_speed * delta / slow  # con el Lento va a la par: no se acerca ni se aleja
	else:
		global_position.x += (dog.walk_speed + (_surge.speed if _surge else chase_gain)) * delta
	global_position.x = maxf(global_position.x, dog.global_position.x - max_distance)
	if dog.is_alive() and dog.global_position.x - global_position.x < CATCH_DISTANCE:
		dog.die()


## Acelera mientras el perrito camina por un tramo marcado, hasta que le pegan con algo.
func _update_surge(dog: Node2D) -> void:
	var before := _surge
	_surge = null
	if not dog.is_walking() or dog.is_scared():
		return  # frenado a oler no podría escaparse
	for surge in get_tree().get_nodes_in_group("van_surges"):
		if surge.contains(dog.global_position.x) and surge.name != _surge_done:
			_surge = surge
	if _surge and before == null and _knockback <= 0.0:
		GameManager.play_sound("van_engine")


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
		if flying and _body().grow(10.0).has_point(threat.visual_position()):
			_hit_by[threat.name] = true
			if _surge:
				_surge_done = _surge.name
			knock(crash_distance)
			threat.retire()


func can_be_pushed() -> bool:
	return false


func about_to_hit(dog_position: Vector2) -> bool:
	return dog_position.x - global_position.x < CATCH_DISTANCE + 14.0


func in_close_zone(dog_position: Vector2) -> bool:
	return dog_position.x - global_position.x < CATCH_DISTANCE + 41.0


## El parabrisas: ahí va lo que le tiran.
func visual_position() -> Vector2:
	var body := _body()
	return Vector2(body.end.x - body.size.x * 0.28, body.end.y - body.size.y * 0.66)


func _draw() -> void:
	draw_offscreen_arrow()
	if has_art():
		return
	var y := -absf(sin(_bounce * 12.0)) * 1.5
	draw_set_transform(Vector2(NOSE, y), 0.0, Vector2.ONE * ART_SCALE * art_size)
	draw_texture(ART[int(_frame) % ART.size()], -ART_NOSE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var body := _body()
	body.position -= global_position
	if _surge and _knockback <= 0.0:
		# acelerando: rayitas de velocidad por encima del techo y del capó
		for i in 5:
			var t := fmod(_bounce * 2.2 + i * 0.37, 1.0)
			var from := Vector2(body.end.x - body.size.x * t, body.position.y - 4.0 - fmod(i * 7.0, 17.0))
			draw_line(from, from - Vector2(26, 0), Color(1, 1, 1, 0.75 * (1.0 - t)), 2.0)
	if _dizzy > 0.0:
		# estrellitas de mareo
		for i in 3:
			var a := _bounce * 6.0 + i * TAU / 3.0
			draw_circle(Vector2(body.end.x - body.size.x * 0.4 + cos(a) * 22.0, body.position.y - 8.0 + sin(a) * 5.0), 3.0, Color(1, 0.9, 0.3))
