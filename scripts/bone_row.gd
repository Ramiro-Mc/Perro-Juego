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
	var art_size := ART.get_size() * (ART_WIDTH / ART.get_width()) * s
	for i in 3:
		var c := Vector2(13 + i * 26, 10) * s
		if earned[i] and fresh[i]:
			draw_circle(c, 13.0 * s, Color(GLOW, 0.3 + 0.2 * sin(Time.get_ticks_msec() / 150.0)))
		draw_texture_rect(ART, Rect2(c - art_size / 2.0, art_size), false, Color.WHITE if earned[i] else SHADOW)
