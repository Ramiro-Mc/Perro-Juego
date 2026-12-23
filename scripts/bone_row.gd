class_name BoneRow
extends Control
## Fila de 3 huesitos (dibujo provisorio): con borde dorado los ganados, apagados los que faltan.
## Se usa en el juego (HUD), al elegir nivel y en la pantalla final.
## "fresh" marca los que se ganaron recién (titilan un poco).

const GOLD := Color(1, 0.78, 0.2)
const FILL := Color(1, 0.97, 0.88)
const EMPTY := Color(1, 1, 1, 0.25)

var earned := [false, false, false]
var fresh := [false, false, false]
var bone_size := 1.0


func _init(earned_bones: Array = [false, false, false], scale_factor := 1.0) -> void:
	earned = earned_bones.duplicate()
	bone_size = scale_factor
	custom_minimum_size = Vector2(78, 20) * bone_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if fresh.has(true):
		queue_redraw()


func _draw() -> void:
	var s := bone_size
	for i in 3:
		var c := Vector2(13 + i * 26, 10) * s
		if not earned[i]:
			_draw_bone(c, s, 0.0, EMPTY)
			continue
		var border := GOLD
		if fresh[i]:
			border = border.lightened(0.25 + 0.25 * sin(Time.get_ticks_msec() / 150.0))
		_draw_bone(c, s, 1.6, border)
		_draw_bone(c, s, 0.0, FILL)


## Un huesito; "grow" lo agranda parejo hacia afuera (para el borde).
func _draw_bone(c: Vector2, s: float, grow: float, col: Color) -> void:
	draw_rect(Rect2(c + Vector2(-7, -2 - grow) * s, Vector2(14, 4 + grow * 2.0) * s), col)
	for p in [Vector2(-8, -3), Vector2(-8, 3), Vector2(8, -3), Vector2(8, 3)]:
		draw_circle(c + p * s, (3.0 + grow) * s, col)
