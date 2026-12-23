class_name DirectionKeys
extends RefCounted
## Distingue, para A / W / D (o las flechas), el doble toque (Empuje) de mantener apretado (Muro).
## Mide en tiempo real: la cámara lenta no cambia cuánto hay que apretar.
## Lo usan el dios (god.gd) y el cartel de poder nuevo (power_unlock.gd).

const ACTIONS := {"left": "dir_left", "right": "dir_right", "back": "dir_back"}
## Tiempo máximo (ms) entre los dos toques del Empuje.
const DOUBLE_TAP_MSEC := 350
## Cuánto hay que mantener (ms) para el Muro.
const HOLD_MSEC := 250

var _tap_side := ""  # último toque, esperando el segundo
var _tap_at := 0
var _hold_side := ""  # tecla apretada que todavía puede volverse Muro
var _hold_at := 0


## Lado de la dirección que se acaba de apretar en este evento ("" = ninguna).
static func side_pressed(event: InputEvent) -> String:
	for side in ACTIONS:
		if event.is_action_pressed(ACTIONS[side]):
			return side
	return ""


## Se apretó una dirección. Devuelve true si es el segundo toque del mismo lado.
func press(side: String) -> bool:
	var now := Time.get_ticks_msec()
	if _tap_side == side and now - _tap_at <= DOUBLE_TAP_MSEC:
		clear()  # el segundo toque ya se usó: mantenerlo no hace además un Muro
		return true
	_tap_side = side
	_tap_at = now
	_hold_side = side
	_hold_at = now
	return false


## Llamar en cada cuadro. Devuelve el lado una sola vez, cuando se mantuvo lo suficiente ("" = todavía no).
func update() -> String:
	if _hold_side == "":
		return ""
	if not Input.is_action_pressed(ACTIONS[_hold_side]):
		_hold_side = ""
		return ""
	if Time.get_ticks_msec() - _hold_at < HOLD_MSEC:
		return ""
	var side := _hold_side
	clear()
	return side


## Lado que se está manteniendo ("" = ninguno) y cuánto lleva, de 0 a 1.
func holding() -> String:
	return _hold_side


func hold_amount() -> float:
	return clampf((Time.get_ticks_msec() - _hold_at) / float(HOLD_MSEC), 0.0, 1.0) if _hold_side != "" else 0.0


func clear() -> void:
	_tap_side = ""
	_hold_side = ""
