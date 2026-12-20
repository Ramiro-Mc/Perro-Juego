extends Node
## GameManager (autoload: existe siempre, en todas las escenas).
## Guarda qué nivel se está jugando, el punto de control y la cantidad de sustos.
## También registra las teclas y reproduce sonidos y música.

## Lista de niveles en orden. Para sumar un nivel, agregalo acá.
const LEVELS := [
	"res://scenes/levels/level_1.tscn",  # El parque
	"res://scenes/levels/level_2.tscn",  # La ciudad
	"res://scenes/levels/level_3.tscn",  # La perrera
	"res://scenes/levels/level_4.tscn",  # El barrio (casa)
]
const MENU_SCENE := "res://scenes/menu.tscn"
const ENDING_SCENE := "res://scenes/ending.tscn"
const SLIDES_SCENE := "res://scenes/slides.tscn"

## Orden de la partida: slides de historia y niveles. Los números de nivel son posiciones en LEVELS.
## Los textos de las slides están en scripts/story.gd.
const SEQUENCE := [
	{"slides": "intro"},
	{"level": 0},
	{"slides": "after_level_1"},
	{"level": 1},
	{"slides": "after_level_2"},
	{"level": 2},
	{"slides": "after_level_3"},
	{"level": 3},
	{"slides": "ending"},
	{"slides": "secret", "only_with_all_bones": true},
	{"scene": ENDING_SCENE},
]
## Huesitos por nivel (3 como máximo cada uno). Se guarda el mejor resultado de cada nivel.
const BONES_PER_LEVEL := 3
const AUDIO_FOLDER := "res://audio/"

var current_level := 0
var current_slides := ""
var _step := -1
## true si el nivel se está reintentando (el perrito se despierta más rápido).
var retry := false
## Cuántas veces murió el perrito en la partida (para la pantalla final).
var deaths := 0
## Controles que el jugador ya usó (no se vuelven a enseñar).
var learned := {}
## Esquema de controles elegido en el menú: "normal" (teclado + mouse), "mouse" (solo mouse con gestos)
## o "combo" (teclado con combinaciones de teclas + mouse).
var control_mode := "normal"
const CONTROL_MODES := ["normal", "mouse", "combo"]
var bones := {}  # nivel -> [en el aire, al límite, sin milagros] (lo ganado queda ganado)

var _music: AudioStreamPlayer


func _ready() -> void:
	_setup_input()
	_start_music()


func start_game() -> void:
	deaths = 0
	bones.clear()
	learned.clear()
	_step = -1
	next_step()


## Pasa a lo siguiente de SEQUENCE (slides, nivel o escena).
func next_step() -> void:
	_step += 1
	if _step >= SEQUENCE.size():
		go_to_menu()
		return
	var step: Dictionary = SEQUENCE[_step]
	if step.get("only_with_all_bones", false) and total_bones() < LEVELS.size() * BONES_PER_LEVEL:
		next_step()
		return
	if step.has("slides"):
		current_slides = step["slides"]
		get_tree().change_scene_to_file(SLIDES_SCENE)
	elif step.has("level"):
		load_level(step["level"])
	else:
		get_tree().change_scene_to_file(step["scene"])


func load_level(index: int) -> void:
	current_level = index
	retry = false
	get_tree().change_scene_to_file(LEVELS[index])


## Se llama cuando el perrito muere: el nivel vuelve a empezar desde el principio.
func restart_level() -> void:
	deaths += 1
	retry = true
	get_tree().reload_current_scene()


func level_completed() -> void:
	if _step < 0:  # se abrió el nivel directo desde el editor (F6): sigue con el próximo nivel
		if current_level + 1 < LEVELS.size():
			load_level(current_level + 1)
		else:
			go_to_menu()
		return
	next_step()


## Junta los huesitos de este intento con los que ya tenía: no hace falta sacar los 3 en la misma pasada.
func save_bones(level: int, earned: Array) -> void:
	var saved: Array = bones.get(level, [false, false, false])
	for i in saved.size():
		saved[i] = saved[i] or earned[i]
	bones[level] = saved


func bones_of(level: int) -> Array:
	return bones.get(level, [false, false, false]).duplicate()


func total_bones() -> int:
	var total := 0
	for level in bones:
		total += bones[level].count(true)
	return total


func go_to_menu() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)


## Reproduce res://audio/<nombre>.ogg (o .wav). Si el archivo no existe todavía, no hace nada.
func play_sound(sound_name: String, volume_db := 0.0) -> void:
	var stream := _load_audio(sound_name)
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _load_audio(sound_name: String) -> AudioStream:
	for extension in [".ogg", ".wav", ".mp3"]:
		var path: String = AUDIO_FOLDER + sound_name + extension
		if ResourceLoader.exists(path):
			return load(path)
	return null


func _start_music() -> void:
	var stream := _load_audio("music")
	if stream == null:
		return
	_music = AudioStreamPlayer.new()
	_music.stream = stream
	_music.volume_db = -8.0
	add_child(_music)
	_music.finished.connect(_music.play)  # loop
	_music.play()


## Teclas del juego. Se crean por código para no tener que tocar la configuración del proyecto.
func _setup_input() -> void:
	_add_key_action("hand_left", [KEY_LEFT, KEY_A])
	_add_key_action("hand_right", [KEY_RIGHT, KEY_D])
	_add_key_action("hand_back", [KEY_UP, KEY_W])
	_add_key_action("sit", [KEY_DOWN, KEY_S])
	_add_key_action("freeze_time", [KEY_SPACE])
	_add_key_action("restart", [KEY_R])
	_add_key_action("back_to_menu", [KEY_ESCAPE])


func _add_key_action(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
