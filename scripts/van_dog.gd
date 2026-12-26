extends "res://scripts/side_runner.gd"
## Perro que suelta la camioneta de la perrera: salta desde atrás del capó y corre hacia el perrito, más rápido que ella.
## Se pone a mano en World: la posición es dónde está el perrito cuando la camioneta lo suelta (la altura no importa).
## Es un perro bravo como los demás: pesado, se saca con el Muro o tirándole algo.
## Al salir volando para atrás pasa por detrás de la camioneta: no la choca ni la frena (ver _check_crashes en van.gd).
## speed es lo más rápido que va. Si la camioneta está muy cerca sale más despacio, para que siempre dé tiempo.

## Tiempo mínimo entre que aparece y que alcanza al perrito (segundos, con el perrito caminando).
@export var min_warning := 1.9

## Aunque salga despacio, siempre le gana a la camioneta por esto (píxeles por segundo).
const FASTER_THAN_VAN := 15.0
## Desde dónde salta, medido desde la posición de la camioneta (queda tapado por ella), y con qué impulso.
const EXIT := Vector2(-15, -26)
const JUMP := -110.0
const GRAVITY := 420.0
## Distancia al perrito a la que ya lo toca.
const TOUCH := 30.0

## Con esto la camioneta sabe que es suyo y no choca con él.
var from_van := true
var _floor_y := 0.0


func _on_activate(dog: Node2D) -> void:
	super(dog)
	_floor_y = global_position.y
	var van := _van()
	if van == null:
		return  # sin camioneta, entra corriendo desde afuera de la pantalla
	get_parent().move_child(self, van.get_index())  # se dibuja detrás de ella
	global_position = van.global_position + EXIT
	var gap: float = dog.global_position.x - global_position.x - TOUCH
	var pace: float = minf(speed, dog.walk_speed + gap / min_warning)
	_velocity = Vector2(maxf(pace, dog.walk_speed + van.current_gain() + FASTER_THAN_VAN), JUMP)


func _update(delta: float) -> void:
	super(delta)
	if pushed:
		return
	_velocity.y += GRAVITY * delta
	if global_position.y >= _floor_y:
		global_position.y = _floor_y
		_velocity.y = 0.0


func _van() -> Threat:
	for threat in get_tree().get_nodes_in_group("threats"):
		if threat.side == "chase" and threat.active and not threat.retired:
			return threat
	return null
