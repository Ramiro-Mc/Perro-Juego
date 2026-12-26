extends CanvasLayer
## SOLO PARA PROBAR: botones abajo a la izquierda (y teclas 0 a 9) para ir directo a una banderita del nivel.
## 0 = el principio; 1, 2, 3... = las banderitas, de izquierda a derecha.
## Lo agrega level.gd y solo al correr desde Godot (F5 o F6): en el juego exportado no existe.
##
## Saltar vuelve a cargar el nivel, así que toma lo último que se guardó en el editor (Ctrl+S) sin cerrar el juego.
## El nivel queda como si el perrito hubiera llegado caminando: lo de atrás ya pasó, lo que justo estaba
## viniendo viene, y están los poderes que se desbloquean antes. Si se saltó a una banderita, terminar
## el nivel no guarda nada (ver _on_dog_asleep en level.gd).

## A qué banderita hay que ir cuando se vuelva a cargar el nivel (0 = al principio, -1 = no se saltó).
static var _target := -1
## Lo que está hasta esta distancia después de la banderita también cuenta como pasado (1 segundo caminando):
## si no, el salto dejaría al perrito justo adelante de un golpe.
const MARGIN := 45.0

var _level: Node
var _row: HBoxContainer


## La llama level.gd al empezar, cuando el nivel ya está armado.
func setup(level: Node) -> void:
	_level = level
	layer = 40  # por encima de la pausa y de los carteles
	process_mode = Node.PROCESS_MODE_ALWAYS
	var flags := _flags()
	_add_buttons(flags.size())
	var target := mini(_target, flags.size())
	_target = -1
	if target > 0:
		_place_at(flags[target - 1].position.x)


func _flags() -> Array:
	var flags := get_tree().get_nodes_in_group("checkpoints")
	flags.sort_custom(func(a, b): return a.position.x < b.position.x)
	return flags


func _add_buttons(count: int) -> void:
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 3)
	add_child(_row)
	for i in count + 1:
		var button := Button.new()
		button.text = "0 Inicio" if i == 0 else str(i)
		button.focus_mode = Control.FOCUS_NONE  # que las flechas y el espacio sigan siendo del juego
		button.add_theme_font_size_override("font_size", 9)
		for style in ["normal", "hover", "pressed"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Color(0.1, 0.1, 0.14, 0.7) if style == "normal" else Color(0.75, 0.45, 0.1, 0.95)
			box.set_corner_radius_all(3)
			box.content_margin_left = 6.0
			box.content_margin_right = 6.0
			button.add_theme_stylebox_override(style, box)
		for color in ["font_color", "font_hover_color", "font_pressed_color"]:
			button.add_theme_color_override(color, Color.WHITE)
		_row.add_child(button)
	_row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 5)


## Siempre último en el nivel: así recibe las teclas y los clics antes que el cartel de un poder nuevo, que se los queda.
func _process(_delta: float) -> void:
	if get_index() < _level.get_child_count() - 1:
		_level.move_child(self, -1)


## Los clics se miran acá y no con la señal de cada botón, por lo mismo: con el cartel abierto no les llegarían.
func _input(event: InputEvent) -> void:
	var number := -1
	if event is InputEventKey and event.pressed and not event.echo:
		number = event.physical_keycode - KEY_0
		if number < 0 or number > 9:
			number = event.physical_keycode - KEY_KP_0
		if number > 9:
			number = -1
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for button in _row.get_children():
			if button.get_global_rect().has_point(event.position):
				number = button.get_index()
	if number >= 0 and number < _row.get_child_count():
		get_viewport().set_input_as_handled()
		_jump(number)


func _jump(number: int) -> void:
	_target = number
	get_tree().paused = false  # por si estaba en pausa o con el cartel de un poder
	GameManager._reset_run()
	get_tree().reload_current_scene()


## Deja el nivel como si el perrito acabara de llegar caminando a x.
func _place_at(x: float) -> void:
	var dog = _level.dog
	var start_x: float = dog.position.x
	_level.jumped = true
	_level._waiting_intro = false
	for power in _level.unlocks:
		if _level.unlocks[power] <= x and not power in _level.god.unlocked:
			_level.god.unlocked.append(power)
	_level.hud.setup_powers(_level.god.unlocked)
	dog.setup(start_x, false)  # despierto; si se asusta puede retroceder más atrás de la banderita, como siempre

	for flag in _flags():
		if flag.position.x < x:  # la de x la toma el perrito al empezar a caminar
			flag.taken = true
			flag._raise = 1.0
	for lamp in get_tree().get_nodes_in_group("street_lamps"):
		lamp._passed = lamp.position.x <= x
	for thunder in get_tree().get_nodes_in_group("thunders"):
		thunder._fallen = thunder.position.x <= x
	for flock in get_tree().get_nodes_in_group("pigeons"):
		if flock.position.x <= x + MARGIN:
			flock._gone = true
			flock._fly = 2.0
	for light in get_tree().get_nodes_in_group("searchlights"):
		light._clock += (x - start_x) / dog.walk_speed

	var coming := []  # aparecieron antes de x, pero se cruzan con el perrito después
	for bone in get_tree().get_nodes_in_group("bones"):
		if bone.trigger_x + bone.trigger_lead <= x + MARGIN:
			bone.state = bone.State.GONE
		elif bone.trigger_x < x:
			coming.append(bone)
	for threat in get_tree().get_nodes_in_group("threats"):
		if threat.side == "chase":
			continue  # la camioneta persigue todo el nivel: arranca sola, a su distancia de siempre
		if threat.trigger_x + threat.trigger_lead > x + MARGIN:
			if threat.trigger_x < x:
				coming.append(threat)
		elif threat.has_method("try_bridge"):
			threat.bridged = true  # los pozos y los juegos de la plaza se siguen viendo atrás
		elif threat.side != "rhythm":
			threat.retire()
	_walk_up_to(x, coming)
	for threat in get_tree().get_nodes_in_group("threats"):
		if threat.side == "rhythm":
			threat.after_rewind()  # si la banderita está pegada a un juego, lo deja pasar


## Los últimos metros antes de x, de un saque: así lo que ya estaba viniendo queda a la distancia que corresponde.
func _walk_up_to(x: float, coming: Array) -> void:
	var dog = _level.dog
	var from := x
	for node in coming:
		from = minf(from, node.trigger_x)
	var step := 1.0 / Engine.physics_ticks_per_second
	dog.safe = true
	dog.position.x = from
	while dog.position.x < x:
		for node in coming:
			node._physics_process(step)
		dog.position.x = minf(x, dog.position.x + dog.walk_speed * step)
	dog.position.x = x
	dog.safe = false
