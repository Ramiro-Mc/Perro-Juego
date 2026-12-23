extends CanvasLayer
## Interfaz: poderes de teclado con su recarga, nombre del nivel, mensajes, huesitos y avance.

## Poderes de teclado que se muestran arriba, en orden.
const KEYBOARD_POWERS := ["push", "wall", "slow"]

@onready var powers_box: HBoxContainer = $Powers
@onready var level_label: Label = $LevelLabel
@onready var message: Label = $Message
@onready var rewind_overlay: Control = $RewindOverlay
@onready var darkness: ColorRect = $Darkness
var _flash_rect: ColorRect
@onready var bones_box: BoneRow = $Bones

var _message_timer := 0.0
var _power_icons := {}


func _ready() -> void:
	message.text = ""
	rewind_overlay.visible = false
	darkness.visible = false


## Muestra arriba una ficha (dibujo + cómo se aprieta) por cada poder de teclado desbloqueado.
## new_power: el que se acaba de desbloquear (da un saltito).
func setup_powers(unlocked: Array, new_power := "") -> void:
	for child in powers_box.get_children():
		child.queue_free()
	_power_icons.clear()
	for power in KEYBOARD_POWERS:
		if not power in unlocked:
			continue
		var icon := PowerIcon.new(power)
		powers_box.add_child(icon)
		_power_icons[power] = icon
		if power == new_power:
			icon.pop()


func set_rewinding(active: bool) -> void:
	rewind_overlay.visible = active


func _process(delta: float) -> void:
	if _message_timer > 0.0:
		_message_timer -= delta
		if _message_timer <= 0.0:
			message.text = ""


## Actualiza cada ficha: cuánto le falta a la recarga.
func set_power_state(cooldowns: Dictionary, maxima: Dictionary) -> void:
	for power in _power_icons:
		_power_icons[power].set_cooldown(clampf(cooldowns.get(power, 0.0) / maxima[power], 0.0, 1.0))


func set_level_name(text: String) -> void:
	level_label.text = text


func show_message(text: String, seconds: float) -> void:
	message.text = text
	_message_timer = seconds


## Final del nivel: se va toda la interfaz, para que quede el perrito y después el menú.
func fade_out(seconds: float) -> void:
	var tween := create_tween().set_parallel()
	for item in [powers_box, level_label, bones_box, message, _progress]:
		if item:
			tween.tween_property(item, "modulate:a", 0.0, seconds)


var _intro_prompt: Label


## Texto del inicio del nivel: queda hasta que el jugador aprieta algo (lo maneja el nivel).
func show_intro(text: String) -> void:
	show_message(text, INF)
	_intro_prompt = Label.new()
	_intro_prompt.text = "Apretá cualquier tecla o hacé clic para empezar"
	_intro_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_prompt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_intro_prompt.offset_top = -58.0
	_intro_prompt.offset_bottom = -38.0
	_intro_prompt.add_theme_font_size_override("font_size", 13)
	_intro_prompt.add_theme_color_override("font_color", Color(1, 0.85, 0.35))
	_intro_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	_intro_prompt.add_theme_constant_override("outline_size", 5)
	add_child(_intro_prompt)
	var tween := _intro_prompt.create_tween().set_loops()
	tween.tween_property(_intro_prompt, "modulate:a", 0.35, 0.6)
	tween.tween_property(_intro_prompt, "modulate:a", 1.0, 0.6)


func hide_intro() -> void:
	show_message("", 0.0)
	if _intro_prompt:
		_intro_prompt.queue_free()
		_intro_prompt = null


## Oscuridad con linterna (nivel de la ciudad). Posiciones en coordenadas de pantalla (640x360 en 16:9).
func set_darkness(active: bool, light_pos := Vector2.ZERO, dog_pos := Vector2.ZERO, amount := 0.93, light_radius := 75.0, lamps: Array = [], lamp_height := 170.0) -> void:
	darkness.visible = active and amount > 0.01
	if darkness.visible:
		_place_darkness_in_world()
		var material := darkness.material as ShaderMaterial
		material.set_shader_parameter("light_pos", light_pos)
		material.set_shader_parameter("dog_pos", dog_pos)
		material.set_shader_parameter("darkness", amount)
		material.set_shader_parameter("light_radius", light_radius)
		var spots := PackedVector4Array()  # el shader siempre recibe 8
		for i in 8:
			spots.append(lamps[i] if i < lamps.size() else Vector4.ZERO)
		material.set_shader_parameter("lamps", spots)
		material.set_shader_parameter("lamp_height", lamp_height)
		material.set_shader_parameter("lamp_count", mini(lamps.size(), 8))
		var background := get_tree().get_first_node_in_group("window_lights")
		if background:
			var rect: Rect2 = background.window_lights_rect()
			material.set_shader_parameter("windows", background.window_lights)
			material.set_shader_parameter("windows_rect", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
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
	# Se pasa una pantalla entera de cada lado: al rebobinar la cámara corre rápido y, si fuera justo del
	# tamaño de la pantalla, quedaría una franja sin tapar. El círculo de luz no depende de este tamaño.
	var world_view := view / canvas.get_scale()
	darkness.position = canvas.affine_inverse() * Vector2.ZERO - world_view
	darkness.size = world_view * 3.0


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


## Huesitos del nivel: [1, 2, 3] (true = agarrado, con borde dorado).
func set_bones(earned: Array) -> void:
	bones_box.earned = earned
	bones_box.queue_redraw()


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
