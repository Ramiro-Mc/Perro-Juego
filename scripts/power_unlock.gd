class_name PowerUnlock
extends CanvasLayer
## Cartel de "¡Nuevo poder!". Frena el juego hasta que el jugador aprieta la tecla de ese poder:
## así aprende a elegirlo y ya le queda activo. Lo agrega level.gd.

signal done

const TEXTS := {
	"push": ["Empuje", "Saca lo liviano. Lado: A / W / D"],
	"wall": ["Muro", "Frena lo pesado"],
	"slow": ["Lento", "Aguantá a uno mientras se recarga el Muro"],
}
## Tiempo mínimo en pantalla (ms), para que no se cierre con una tecla que ya venían apretando.
const MIN_MSEC := 400

var _action := ""
var _shown_at := 0


func setup(power: String, key: String, action: String) -> void:
	_action = action
	_shown_at = Time.get_ticks_msec()
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	center.add_child(box)
	_label(box, "¡Nuevo poder: %s!" % TEXTS[power][0], 24, Color(1, 0.85, 0.35))
	var icon := PowerIcon.new(power, key, 84.0)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.selected = true
	icon.pop()
	box.add_child(icon)
	_label(box, TEXTS[power][1], 14, Color.WHITE)
	var prompt := _label(box, "Apretá %s" % key, 16, Color(1, 0.85, 0.35))
	var tween := prompt.create_tween().set_loops()
	tween.tween_property(prompt, "modulate:a", 0.35, 0.5)
	tween.tween_property(prompt, "modulate:a", 1.0, 0.5)
	GameManager.play_sound("tutorial")


func _label(parent: Control, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 5)
	parent.add_child(label)
	return label


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed(_action) and not event.is_echo() and Time.get_ticks_msec() - _shown_at >= MIN_MSEC:
		done.emit()
		queue_free()
