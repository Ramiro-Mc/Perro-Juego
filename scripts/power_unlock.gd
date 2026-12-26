class_name PowerUnlock
extends CanvasLayer
## Cartel de "¡Nuevo poder!". Frena el juego hasta que el jugador hace el gesto de ese poder
## (dos toques, mantener o E): así lo aprende antes de necesitarlo. Lo agrega level.gd.

signal done

const GOD := preload("res://scripts/god.gd")

const TEXTS := {
	"push": ["Push", "Knocks light things away"],
	"wall": ["Wall", "Stops heavy things. Yellow means heavy!"],
	"slow": ["Slow", "You can slow down time on one side while your other power recharges"],
}
const PROMPTS := {
	"push": "Double tap A, W or D",
	"wall": "Hold A, W or D",
	"slow": "Aim with the mouse and press E",
}
## Tiempo mínimo en pantalla (ms), para que no se cierre con una tecla que ya venían apretando.
const MIN_MSEC := 400

var _power := ""
var _keys := DirectionKeys.new()
var _demo: Control
var _shown_at := 0


func setup(power: String) -> void:
	_power = power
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
	box.draw.connect(func(): WoodSign.draw_wood(box, Rect2(Vector2.ZERO, box.size).grow_individual(34, 16, 34, 18)))
	center.add_child(box)
	_label(box, "New power: %s!" % TEXTS[power][0], Tipo.H2, SignButton.INK_HOT)
	var icon := PowerIcon.new(power, 84.0)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.selected = true
	icon.pop()
	box.add_child(icon)
	_label(box, TEXTS[power][1], Tipo.BODY, SignButton.INK)
	# las teclas haciendo el gesto, una por lado
	_demo = Control.new()
	_demo.custom_minimum_size = Vector2(230, 42)
	_demo.draw.connect(_draw_demo)
	box.add_child(_demo)
	var prompt := _label(box, PROMPTS[power], Tipo.H3, SignButton.INK_HOT)
	var tween := prompt.create_tween().set_loops()
	tween.tween_property(prompt, "modulate:a", 0.6, 0.5)
	tween.tween_property(prompt, "modulate:a", 1.0, 0.5)
	GameManager.play_sound("tutorial")


func _label(parent: Control, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _draw_demo() -> void:
	var center := _demo.size / 2.0 + Vector2(0, -4)
	if _power == "slow":
		# el mouse va de un lado al otro y la E se aprieta
		var sway := Vector2(9.0 * sin(Time.get_ticks_msec() / 260.0), 0)
		KeyCap.draw_key(_demo, center + Vector2(-30, 0) + sway, "MOUSE", 28.0)
		GOD.draw_power_keys(_demo, center + Vector2(30, 0), _power, "", 28.0)
		return
	for i in 3:
		GOD.draw_power_keys(_demo, center + Vector2((i - 1) * 78.0, 0), _power, ["A", "W", "D"][i], 28.0)


func _process(_delta: float) -> void:
	_demo.queue_redraw()
	if _keys.update() != "" and _power == "wall":
		_close()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		return
	get_viewport().set_input_as_handled()
	if Time.get_ticks_msec() - _shown_at < MIN_MSEC:
		return
	var side := DirectionKeys.side_pressed(event)
	if side != "":
		if _keys.press(side) and _power == "push":
			_close()
	elif _power == "slow" and event.is_action_pressed("power_slow"):
		_close()


var _closed := false


func _close() -> void:
	if _closed:
		return
	_closed = true
	done.emit()
	queue_free()
