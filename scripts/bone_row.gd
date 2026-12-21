class_name BoneRow
extends Control
## Fila de 3 huesitos (dibujo provisorio): dorados los ganados, apagados los que faltan.
## "fresh" marca los que se ganaron recién (titilan un poco).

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
		var col := Color(1, 0.85, 0.35) if earned[i] else Color(1, 1, 1, 0.25)
		if fresh[i]:
			col = col.lightened(0.25 + 0.25 * sin(Time.get_ticks_msec() / 150.0))
		draw_rect(Rect2(c + Vector2(-7, -2) * s, Vector2(14, 4) * s), col)
		for p in [Vector2(-8, -3), Vector2(-8, 3), Vector2(8, -3), Vector2(8, 3)]:
			draw_circle(c + p * s, 3.0 * s, col)
