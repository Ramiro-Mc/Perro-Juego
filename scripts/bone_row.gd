class_name BoneRow
extends Control
## Fila de 3 huesitos, con el mismo dibujo que los del nivel: a color los ganados, en sombra los que faltan.
## Se usa en el juego (HUD), al elegir nivel y en la pantalla final.
## "fresh" marca los que se ganaron recién (titilan un poco).

const ART := preload("res://art/objetos/huesito.png")
const ART_WIDTH := 24.0
## Apaga el dibujo a un gris que se distingue en el cielo y también de noche.
const SHADOW := Color(0.42, 0.55, 0.95, 0.8)
const GLOW := Color(1, 0.9, 0.5)
## Tiñe el dibujo de dorado: el premio de cada dificultad terminada.
const GOLD := Color(1.0, 0.76, 0.2)

var earned := [false, false, false]
var fresh := [false, false, false]
var bone_size := 1.0
var _pop := [1.0, 1.0, 1.0]  # tamaño de cada huesito mientras salta al llenarse


func _init(earned_bones: Array = [false, false, false], scale_factor := 1.0) -> void:
	earned = earned_bones.duplicate()
	bone_size = scale_factor
	custom_minimum_size = Vector2(78, 20) * bone_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## El huesito dorado de una dificultad terminada, suelto, centrado en center.
static func golden(center: Vector2, width: float) -> TextureRect:
	var bone := TextureRect.new()
	bone.texture = ART
	bone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bone.size = ART.get_size() * (width / ART.get_width())
	bone.position = center - bone.size / 2.0
	bone.modulate = GOLD
	bone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bone


## Llena un huesito con un saltito.
func fill(i: int) -> void:
	earned[i] = true
	_set_pop(0.5, i)
	var tween := create_tween()
	tween.tween_method(_set_pop.bind(i), 0.5, 1.35, 0.1)
	tween.tween_method(_set_pop.bind(i), 1.35, 1.0, 0.12)


func _set_pop(value: float, i: int) -> void:
	_pop[i] = value
	queue_redraw()


func _process(_delta: float) -> void:
	if fresh.has(true):
		queue_redraw()


func _draw() -> void:
	var s := bone_size
	var art_size := ART.get_size() * (ART_WIDTH / ART.get_width()) * s
	for i in 3:
		var c := Vector2(13 + i * 26, 10) * s
		if earned[i] and fresh[i]:
			draw_circle(c, 13.0 * s, Color(GLOW, 0.3 + 0.2 * sin(Time.get_ticks_msec() / 150.0)))
		var drawn: Vector2 = art_size * _pop[i]
		draw_texture_rect(ART, Rect2(c - drawn / 2.0, drawn), false, Color.WHITE if earned[i] else SHADOW)
