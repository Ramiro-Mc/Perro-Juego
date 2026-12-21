extends CanvasLayer
## Interfaz: poderes de teclado con su recarga, nombre del nivel, mensajes, huesitos y avance.

## Cada poder: [id, teclas, nombre corto]
const POWERS := [
	["push", ["Q"], "Empuje"],
	["wall", ["E"], "Muro"],
	["slow", ["R"], "Lento"],
	["hold", ["CLIC"], ""],
	["catch", ["CLIC"], ""],
	["bridge", ["CLIC"], ""],
	["light", ["CLIC"], ""],
	["pet", ["CLIC"], ""],
	["cover", ["CLIC"], ""],
	["cloud", ["CLIC"], ""],
]
## Poderes de teclado que se muestran arriba con su recarga.
const KEYBOARD_POWERS := ["push", "wall", "slow"]

@onready var powers_box: HBoxContainer = $Powers
@onready var level_label: Label = $LevelLabel
@onready var message: Label = $Message
@onready var rewind_overlay: Control = $RewindOverlay
@onready var darkness: ColorRect = $Darkness
var _flash_rect: ColorRect
var _bone_goals: VBoxContainer
@onready var bones_box: Control = $Bones

var _message_timer := 0.0
var _power_labels := {}


func _ready() -> void:
	message.text = ""
	rewind_overlay.visible = false
	darkness.visible = false


## Muestra en la barra de arriba solo los poderes de este nivel.
func setup_powers(unlocked: Array) -> void:
	for child in powers_box.get_children():
		child.queue_free()
	_power_labels.clear()
	for power in POWERS:
		if not power[0] in unlocked or not power[0] in KEYBOARD_POWERS:
			continue
		var box := HBoxContainer.new()
		box.add_theme_constant_override("separation", 2)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cap := KeyCap.new(power[1][0])
		cap.custom_minimum_size *= 0.7
		box.add_child(cap)
		var label := Label.new()
		label.text = power[2]
		label.add_theme_font_size_override("font_size", 10)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 3)
		box.add_child(label)
		powers_box.add_child(box)
		_power_labels[power[0]] = box
	if not _power_labels.is_empty():
		# y después la dirección
		var dirs := HBoxContainer.new()
		dirs.add_theme_constant_override("separation", 2)
		dirs.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var then := Label.new()
		then.text = "y "
		then.add_theme_font_size_override("font_size", 10)
		dirs.add_child(then)
		for key in ["A", "W", "D"]:
			var cap := KeyCap.new(key)
			cap.custom_minimum_size *= 0.7
			dirs.add_child(cap)
		powers_box.add_child(dirs)


func set_rewinding(active: bool) -> void:
	rewind_overlay.visible = active


func _process(delta: float) -> void:
	if _bone_goals:
		_bone_goals.position.x = get_viewport().get_visible_rect().size.x - 8.0 - _bone_goals.get_combined_minimum_size().x
	if _message_timer > 0.0:
		_message_timer -= delta
		if _message_timer <= 0.0:
			message.text = ""


## Pinta cada poder: blanco si está listo, gris mientras se recarga.
func set_cooldowns(cooldowns: Dictionary, maxima: Dictionary) -> void:
	for key in _power_labels:
		var ready: bool = cooldowns.get(key, 0.0) <= 0.0
		_power_labels[key].modulate = Color.WHITE if ready else Color(1, 1, 1, 0.35)


func set_level_name(text: String) -> void:
	level_label.text = text


func show_message(text: String, seconds: float) -> void:
	message.text = text
	_message_timer = seconds


## Oscuridad con linterna (nivel de la ciudad). Posiciones en coordenadas de pantalla (640x360 en 16:9).
func set_darkness(active: bool, light_pos := Vector2.ZERO, dog_pos := Vector2.ZERO, amount := 0.93, light_radius := 75.0) -> void:
	darkness.visible = active and amount > 0.01
	if darkness.visible:
		_place_darkness_in_world()
		var material := darkness.material as ShaderMaterial
		material.set_shader_parameter("light_pos", light_pos)
		material.set_shader_parameter("dog_pos", dog_pos)
		material.set_shader_parameter("darkness", amount)
		material.set_shader_parameter("light_radius", light_radius)
		# con pantallas de otra forma (ultrawide, 4:3) la vista lógica no es siempre 640x360
		material.set_shader_parameter("screen_size", get_viewport().get_visible_rect().size)


## La oscuridad va en el mundo (no en la interfaz), justo debajo del dios: así las teclas, los avisos
## y la enseñanza se ven por encima de la oscuridad, y no hay que pasar la linterna para leerlos.
func _place_darkness_in_world() -> void:
	var level := get_parent()
	if darkness.get_parent() == self and level is Node2D:
		remove_child(darkness)
		level.add_child(darkness)
		darkness.z_index = 90
		darkness.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var canvas := get_viewport().get_canvas_transform()
	var view := get_viewport().get_visible_rect().size
	darkness.position = canvas.affine_inverse() * Vector2.ZERO - Vector2(4, 4)
	darkness.size = view / canvas.get_scale() + Vector2(8, 8)


## Destello blanco del rayo (0 = nada, 1 = pantalla blanca).
func set_flash(amount: float) -> void:
	if _flash_rect == null:
		_flash_rect = ColorRect.new()
		_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_flash_rect)
		move_child(_flash_rect, darkness.get_index() + 1)
	_flash_rect.color = Color(1, 1, 1, clampf(amount, 0.0, 1.0) * 0.8)
	_flash_rect.visible = amount > 0.01


## Huesitos del nivel: [1, 2, 3] (true = agarrado).
func set_bones(earned: Array, clean_pending: bool) -> void:
	bones_box.earned = earned
	bones_box.clean_pending = clean_pending
	bones_box.queue_redraw()


## Lista de cómo se gana cada huesito, debajo de los íconos (dorado = ganado, gris = perdido en este intento).
func set_bone_goals(earned: Array) -> void:
	if _bone_goals == null:
		_bone_goals = VBoxContainer.new()
		_bone_goals.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_bone_goals)
		var new_label := Label.new()
		new_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		new_label.add_theme_font_size_override("font_size", 9)
		new_label.add_theme_color_override("font_outline_color", Color.BLACK)
		new_label.add_theme_constant_override("outline_size", 3)
		_bone_goals.add_child(new_label)
	var label: Label = _bone_goals.get_child(0)
	var count := earned.count(true)
	label.text = "Huesitos %d/3: agarralos en el aire y llevalos al perrito\nEn total: %d/12 (con los 12 hay final secreto)" % [count, maxi(GameManager.total_bones(), _total_with(earned))]
	label.add_theme_color_override("font_color", Color(1, 0.85, 0.35) if count == 3 else Color.WHITE)
	_bone_goals.reset_size()
	_bone_goals.position = Vector2(get_viewport().get_visible_rect().size.x - 8.0 - _bone_goals.get_combined_minimum_size().x, 44.0)


## Total de huesitos del juego contando los de este intento.
func _total_with(earned: Array) -> int:
	var total := 0
	for i in GameManager.LEVELS.size():
		if i == GameManager.current_level:
			total += earned.count(true)
		else:
			total += GameManager.bones_of(i).count(true)
	return total


var _progress: Control


## Barra de avance del nivel (abajo): así al rebobinar se ve cuánto se perdió.
func set_progress(amount: float, marks: Array = []) -> void:
	if _progress == null:
		_progress = Control.new()
		_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_progress.position = Vector2(220, 346)
		_progress.size = Vector2(200, 6)
		_progress.draw.connect(func():
			var v: float = _progress.get_meta("v", 0.0)
			_progress.draw_rect(Rect2(Vector2.ZERO, _progress.size), Color(0, 0, 0, 0.45))
			_progress.draw_rect(Rect2(Vector2(1, 1), Vector2((_progress.size.x - 2) * v, _progress.size.y - 2)), Color(1, 0.85, 0.35, 0.9))
			for mark in _progress.get_meta("marks", []):
				var x: float = (_progress.size.x - 2) * float(mark[0]) + 1
				_progress.draw_line(Vector2(x, -3), Vector2(x, _progress.size.y + 1), Color(1, 0.8, 0.25) if mark[1] else Color(1, 1, 1, 0.7), 2.0)
			_progress.draw_circle(Vector2(_progress.size.x - 2, 3), 4.0, Color(1, 1, 1, 0.9)))
		add_child(_progress)
	var view := get_viewport().get_visible_rect().size
	_progress.position = Vector2((view.x - _progress.size.x) / 2.0, view.y - 14.0)  # abajo al centro, en cualquier pantalla
	_progress.set_meta("v", clampf(amount, 0.0, 1.0))
	_progress.set_meta("marks", marks)
	_progress.queue_redraw()
