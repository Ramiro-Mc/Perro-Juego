extends "res://scripts/side_runner.gd"
## Perro que suelta la camioneta de la perrera: ella abre la puerta, él salta por ahí y corre hacia el perrito, más rápido que ella.
## Se pone a mano en World: la posición es dónde está el perrito cuando el perro pasa por el capó (la altura no importa).
## La puerta se abre un poco antes (EARLY).
## Es un perro bravo como los demás: pesado, se saca con el Muro o tirándole algo.
## Al salir volando para atrás pasa por detrás de la camioneta: no la choca ni la frena (ver _check_crashes en van.gd).
## speed es lo más rápido que va. Si la camioneta está muy cerca sale más despacio, para que siempre dé tiempo.

## Tiempo mínimo entre que pasa por el capó y que alcanza al perrito (segundos, con el perrito caminando).
@export var min_warning := 1.9

## Aunque salga despacio, siempre le gana a la camioneta por esto (píxeles por segundo).
const FASTER_THAN_VAN := 15.0
## Desde dónde salta (adentro de la puerta), medido desde la posición de la camioneta, y con qué impulso.
const EXIT := Vector2(-103, -10)
const JUMP := -90.0
## Cuántos píxeles antes de su lugar se abre la puerta, y los segundos que eso le agrega a la corrida: compensan
## que la puerta está más atrás que el capó, para que alcance al perrito en el mismo momento que si saliera de ahí.
const EARLY := 43.0
const EXTRA_RUN := 0.66
## Lo que sobresale la cola del centro del dibujo.
const TAIL := 36.0
const GRAVITY := 420.0
## Distancia al perrito a la que ya lo toca.
const TOUCH := 30.0

## Con esto la camioneta sabe que es suyo y no choca con él.
var from_van := true
## true desde que se abre la puerta hasta que salió entero. La puerta le tapa lo que todavía está adentro.
var leaving := false
var _waiting := 0.0  # segundos que faltan para que salte: la puerta se acaba de abrir
var _floor_y := 0.0


func _init() -> void:
	super()
	rewind_props.append_array(["leaving", "_waiting"])


func place_from_editor(floor_y: float) -> void:
	trigger_lead += EARLY
	super(floor_y)


func _on_activate(dog: Node2D) -> void:
	super(dog)
	_floor_y = global_position.y
	var van := _van()
	if van == null:
		return  # sin camioneta, entra corriendo desde afuera de la pantalla
	get_parent().move_child(self, van.get_index())
	if get_index() < van.get_index():
		get_parent().move_child(self, van.get_index())  # se dibuja delante de ella
	global_position = van.global_position + EXIT
	leaving = true
	_waiting = van.DOOR_TIME


## Ya se abrió la puerta: salta.
func _jump_out(dog: Node2D, van: Threat) -> void:
	var gap: float = dog.global_position.x - global_position.x - TOUCH
	var pace: float = minf(speed, dog.walk_speed + gap / (min_warning + EXTRA_RUN))
	_velocity = Vector2(maxf(pace, dog.walk_speed + van.current_gain() + FASTER_THAN_VAN), JUMP)


func _update(delta: float) -> void:
	var van := _van()
	if leaving and van == null:
		leaving = false
	if leaving and _waiting > 0.0:
		_waiting -= delta
		global_position = van.global_position + EXIT
		if _waiting <= 0.0:
			_jump_out(get_dog(), van)
		return
	super(delta)
	if pushed:
		return
	if leaving and global_position.x - TAIL > van.door_edge():
		leaving = false
	_velocity.y += GRAVITY * delta
	if global_position.y >= _floor_y:
		global_position.y = _floor_y
		_velocity.y = 0.0


## Adentro de la camioneta todavía no se lo puede sacar.
func can_be_pushed() -> bool:
	return super() and _waiting <= 0.0


## Sale volando para atrás: pasa por detrás de la camioneta.
func _on_pushed() -> void:
	super()
	leaving = false
	var van := _van()
	if van and get_index() > van.get_index():
		get_parent().move_child(self, van.get_index())


func _draw() -> void:
	var van := _van() if leaving else null
	if van == null:
		super()
		return
	draw_offscreen_arrow()
	if not van.door_open():
		return  # todavía adentro
	# saliendo: solo se ve lo que ya pasó el borde de la puerta
	var art: Texture2D = ANGRY_DOG[int(_life * WALK_FPS) % ANGRY_DOG.size()]
	var size := art.get_size()
	var cut := clampf((van.door_edge() - global_position.x) / ART_SCALE + ANGRY_DOG_PIVOT.x, 0.0, size.x)
	if cut < size.x:
		var seen := Rect2(cut, 0, size.x - cut, size.y)
		draw_texture_rect_region(art, Rect2((seen.position - ANGRY_DOG_PIVOT) * ART_SCALE, seen.size * ART_SCALE), seen)


## Al volver a una banderita, si estaba saliendo empieza de nuevo: ella ya está lejos y abre la puerta otra vez.
func clear_for_retry(dog: Node2D) -> void:
	if not leaving:
		super(dog)
		return
	leaving = false
	active = false
	visible = false


func _van() -> Threat:
	for threat in get_tree().get_nodes_in_group("threats"):
		if threat.side == "chase" and threat.active and not threat.retired:
			return threat
	return null
