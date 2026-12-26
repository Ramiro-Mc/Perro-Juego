extends CanvasLayer
## Interfaz: poderes de teclado con su recarga, nombre del nivel, mensajes, huesitos y avance.

## Poderes de teclado que se muestran arriba, en orden.
const KEYBOARD_POWERS := ["push", "wall", "slow"]
## Dibujos de la barra de avance.
const DOG := preload("res://art/perro_caminar_03.png")
const FLAG := preload("res://art/objetos/banderita_tela_1.png")
const FLAG_POLE := preload("res://art/objetos/banderita_palo.png")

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
	# mensajes arriba, en su madera: al medio tapaban al perrito y las teclas
	message.autowrap_mode = TextServer.AUTOWRAP_OFF
	message.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	message.grow_horizontal = Control.GROW_DIRECTION_BOTH
	message.offset_top = 72.0
	WoodSign.back_label(message, Vector4(18, 7, 18, 7))
	show_message("", 0.0)
	# nombre del nivel y huesitos, en una sola madera
	level_label.offset_left = -20.0
	level_label.offset_right = -20.0
	level_label.offset_top = 11.0
	level_label.custom_minimum_size.x = 84.0
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_label.custom_minimum_size.y = 40.0  # lugar para los huesitos
	WoodSign.back_label(level_label)
	bones_box.visibility_changed.connect(func():
		level_label.custom_minimum_size.y = 40.0 if bones_box.visible else 0.0
		level_label.size.y = 0.0)
	bones_box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	level_label.resized.connect(_place_bones)
	level_label.item_rect_changed.connect(_place_bones)
	# los poderes, sobre su madera
	powers_box.position = Vector2(16, 14)
	powers_box.draw.connect(func():
		if not _power_icons.is_empty():
			WoodSign.draw_wood(powers_box, Rect2(Vector2(-9, -7), powers_box.get_combined_minimum_size() + Vector2(18, 13))))
	rewind_overlay.visible = false
	darkness.visible = false


## Los huesitos van centrados debajo del nombre del nivel, que cambia de largo.
func _place_bones() -> void:
	bones_box.position = Vector2(level_label.position.x + (level_label.size.x - 78.0) / 2.0, level_label.position.y + 19.0)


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
			show_message("", 0.0)


## Actualiza cada ficha: cuánto le falta a la recarga.
func set_power_state(cooldowns: Dictionary, maxima: Dictionary) -> void:
	for power in _power_icons:
		_power_icons[power].set_cooldown(clampf(cooldowns.get(power, 0.0) / maxima[power], 0.0, 1.0))


func set_level_name(text: String) -> void:
	level_label.text = text


func show_message(text: String, seconds: float) -> void:
	message.text = text
	message.visible = text != ""
	message.reset_size()
	_message_timer = seconds


## Final del nivel: se va toda la interfaz, para que quede el perrito y después el menú.
func fade_out(seconds: float) -> void:
	var tween := create_tween().set_parallel()
	for item in [powers_box, level_label, bones_box, message, _progress]:
		if item:
			tween.tween_property(item, "modulate:a", 0.0, seconds)


var _tip: Label


## Texto chico arriba en el medio: enseña algo sin tapar el juego. "" = sacarlo.
func show_tip(text: String) -> void:
	if _tip == null:
		_tip = Label.new()
		_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_tip.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_tip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		_tip.offset_top = 62.0
		_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tip.add_theme_font_size_override("font_size", Tipo.BODY)
		WoodSign.back_label(_tip)
		add_child(_tip)
	_tip.text = text


const INTRO_TEXT_WIDTH := 320.0
var _intro: Control


## Cartel de madera del inicio del nivel: queda hasta que el jugador aprieta algo (lo maneja el nivel).
func show_intro(number: String, title: String, text: String) -> void:
	_intro = Control.new()
	_intro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_intro.mouse_filter = Control.MOUSE_FILTER_IGNORE  # el clic lo recibe el nivel
	add_child(_intro)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro.add_child(center)
	var panel := PanelContainer.new()
	var margins := StyleBoxEmpty.new()
	margins.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", margins)
	panel.draw.connect(func(): WoodSign.draw_wood(panel, Rect2(Vector2.ZERO, panel.size)))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)
	_intro_label(box, number, Tipo.LABEL, Tipo.ACCENT)
	_intro_label(box, title, Tipo.H1, Tipo.INK)
	_intro_label(box, text, Tipo.H3, Tipo.INK)
	var gap := Control.new()
	gap.custom_minimum_size.y = 4.0
	box.add_child(gap)
	var prompt := _intro_label(box, "Click or press any key", Tipo.LABEL, Tipo.ACCENT)
	# el mismo triángulo que sube y baja de las slides
	var arrow := Polygon2D.new()
	arrow.polygon = PackedVector2Array([Vector2(-5, -3), Vector2(5, -3), Vector2(0, 4)])
	arrow.color = Tipo.ACCENT
	prompt.add_child(arrow)
	var text_width := prompt.get_theme_font("font").get_string_size(prompt.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Tipo.LABEL).x
	arrow.position = Vector2((INTRO_TEXT_WIDTH + text_width) / 2.0 + 11.0, 7.0)
	var bounce := arrow.create_tween().set_loops()
	bounce.tween_property(arrow, "position:y", 11.0, 0.5).set_trans(Tween.TRANS_SINE)
	bounce.tween_property(arrow, "position:y", 7.0, 0.5).set_trans(Tween.TRANS_SINE)
	_intro.modulate.a = 0.0
	_intro.create_tween().tween_property(_intro, "modulate:a", 1.0, 0.2)


func _intro_label(parent: Control, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = INTRO_TEXT_WIDTH
	label.add_theme_font_size_override("font_size", font_size)
	Tipo.ink(label, color)
	parent.add_child(label)
	return label


func hide_intro() -> void:
	if _intro:
		_intro.queue_free()
		_intro = null


## Oscuridad con linterna (nivel de la ciudad). Posiciones en coordenadas de pantalla (640x360 en 16:9).
func set_darkness(active: bool, light_pos := Vector2.ZERO, dog_pos := Vector2.ZERO, amount := 0.93, light_radius := 75.0, lamps: Array = [], lamp_height := 170.0, halo_radius := 110.0, halo_light := 0.35, dog_light := 0.0) -> void:
	darkness.visible = active and amount > 0.01
	if darkness.visible:
		_place_darkness_in_world()
		var material := darkness.material as ShaderMaterial
		material.set_shader_parameter("light_pos", light_pos)
		material.set_shader_parameter("dog_pos", dog_pos)
		material.set_shader_parameter("darkness", amount)
		material.set_shader_parameter("light_radius", light_radius)
		material.set_shader_parameter("halo_radius", halo_radius)
		material.set_shader_parameter("halo_light", halo_light)
		material.set_shader_parameter("dog_light", dog_light)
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


## La oscuridad va en el mundo (no en la interfaz), justo debajo del dios: así los carteles de enseñanza se leen
## sin pasar la linterna. Las teclas de las amenazas van más abajo (KEYS_Z en god.gd): se ven solo con luz.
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


## Huesitos del nivel: [1, 2, 3] (true = agarrado, a color).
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
		_progress.size = Vector2(240, 5)
		_progress.draw.connect(func():
			var v: float = _progress.get_meta("v", 0.0)
			var full := Rect2(Vector2.ZERO, _progress.size)
			WoodSign.draw_bar(_progress, full, v, Color("e07b33"))
			# banderitas: a color las que ya pasó
			for mark in _progress.get_meta("marks", []):
				var x: float = full.size.x * float(mark[0])
				var tint := Color.WHITE if mark[1] else Color(0.75, 0.75, 0.8, 0.75)
				_progress.draw_texture_rect(FLAG_POLE, Rect2(x - 1.0, -16, 2.2, 20), false, tint)
				_progress.draw_texture_rect(FLAG, Rect2(x + 1.0, -16, 14, 9.6), false, tint)
			var dog_size := DOG.get_size() * (22.0 / DOG.get_width())
			_progress.draw_texture_rect(DOG, Rect2(Vector2(full.size.x * v - dog_size.x / 2.0, 5.0 - dog_size.y), dog_size), false))
		add_child(_progress)
	var view := get_viewport().get_visible_rect().size
	_progress.position = Vector2((view.x - _progress.size.x) / 2.0, view.y - 14.0)  # abajo al centro, en cualquier pantalla
	_progress.set_meta("v", clampf(amount, 0.0, 1.0))
	_progress.set_meta("marks", marks)
	_progress.queue_redraw()
