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
## Nombres para la pantalla de elegir nivel (los mismos que level_name de cada escena).
const LEVEL_NAMES := ["The Park", "The City", "The Dog Pound", "The Neighborhood"]
## Dificultades. Los niveles de cada una están en scenes/levels/ (Normal) o en su subcarpeta.
## Muy difícil se abre al terminar los 4 niveles; Límite, al juntar los 12 huesitos (ver difficulty_unlocked).
enum Difficulty { NORMAL, VERY_HARD, LIMIT }
const DIFFICULTIES := [
	{"name": "Normal", "folder": "", "text": "The puppy's adventure.", "unlock": ""},
	{"name": "Very Hard", "folder": "muy_dificil/", "text": "Many more things at once.", "opening": "very_hard", "closing": "very_hard_ending", "unlock": "Finish the game"},
	{"name": "Extreme", "folder": "limite/", "text": "As hard as it gets and still beatable.", "opening": "extreme", "closing": "extreme_ending", "unlock": "Collect all 12 bones\nin a single difficulty"},
]
const DIFFICULTY_SCENE := "res://scenes/difficulty_select.tscn"
const TUTORIAL_SCENE := "res://scenes/tutorial.tscn"
const MENU_SCENE := "res://scenes/menu.tscn"
const LEVEL_SELECT_SCENE := "res://scenes/level_select.tscn"
## Progreso guardado: huesitos, niveles terminados, mejores marcas y controles elegidos.
## En la versión web, user:// se guarda en el navegador (IndexedDB) y sobrevive al cerrar la pestaña.
const SAVE_PATH := "user://progreso.cfg"
const ENDING_SCENE := "res://scenes/ending.tscn"
const SLIDES_SCENE := "res://scenes/slides.tscn"

## Orden de la partida: slides de historia y niveles. Los números de nivel son posiciones en LEVELS.
## Los textos de las slides están en scripts/story.gd. En Muy difícil y Límite cambian (ver _slides_for).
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
	{"scene": ENDING_SCENE},
]
## Qué presenta cada nivel (los nombres son los de TUTORIAL y los "hint_" de god.gd). Si se entra directo a un nivel,
## lo de los anteriores se da por sabido y solo se enseña lo nuevo. Si algo pasa a presentarse en otro nivel, cambiarlo acá.
const TEACHES := [
	["push", "wall", "hold", "catch", "bone", "pigeons", "hint_throw"],
	["light", "lamp", "bridge", "pet"],
	["slow", "cover"],
	["cloud", "umbrella", "hint_van"],
]
## Huesitos por nivel (3 como máximo cada uno). Se guarda el mejor resultado de cada nivel.
const BONES_PER_LEVEL := 3
const AUDIO_FOLDER := "res://audio/"
## Volumen de la música según el lugar, en decibeles: los temas vienen grabados a volúmenes distintos
## y esto los empareja. Más cerca de 0 = más fuerte.
const MUSIC_DB := {"menu": -13.5, "historia": -1.0, "parque": -7.0, "ciudad": -8.0, "perrera": 1.0, "barrio": -7.5, "victoria": 9.0}
const MUSIC_DB_DEFAULT := -8.0
## Temas con introducción: segundo desde el que se repiten. Lo de antes suena una sola vez al empezar.
const MUSIC_LOOP_FROM := {"menu": 64.0, "ciudad": 8.0, "perrera": 56.88887, "barrio": 38.4, "parque": 72.0}
## Temas que suenan una sola vez (los demás van en loop).
const MUSIC_ONCE := ["victoria"]
const MUSIC_FADE_OUT := 0.8  # segundos que tarda en irse el tema anterior
## Al ganar, la música del nivel se va más despacio y tapa el comienzo del tema de victoria, que casi no se oye.
const MUSIC_FADE_OUT_ONCE := 2.2
## Segundo desde el que arranca un tema: en el de victoria, para que la melodía entre a los 1,8 s, junto con los resultados.
const MUSIC_START_FROM := {"victoria": 0.7}
## Volumen de cada sonido de fondo, en dB: queda unos 35 dB por debajo de la música para no taparla.
const AMBIENCE_DB := {"parque": -31.0, "ciudad": -17.0, "barrio": -25.0}  # la lluvia va más fuerte: es la tormenta del nivel
const AMBIENCE_DB_DEFAULT := -32.0
## Cuánto sube el sonido de fondo cuando termina la música de ganar, y en cuántos segundos.
const AMBIENCE_WIN_BOOST := {"ciudad": 12.0}
const AMBIENCE_WIN_BOOST_DEFAULT := 26.0
const AMBIENCE_WIN_TIME := 2.0
## Volumen de cada efecto, en dB (los que no están van en 0). Se suma al que pide cada lugar del código.
const SOUND_DB := {"hand_push": 8.0, "rewind": 3.0, "bone_get": 3.0, "checkpoint": 6.0, "bike_bell": 5.0,
	"dogcatcher": -4.0, "alarm": 6.0, "thunder": 4.0, "van_engine": 9.0,
	"skate_thrown": -8.0, "ball_bounce": 2.0, "trash_fall": 6.0, "falling": 13.0, "object_hit": 9.0, "bridge": 9.0,
	"cover": -4.0, "wall": 7.0, "freeze": -2.0, "hail_zap": 11.0, "pigeons_fly": 6.0,
	"dog_wake": -10.0, "dog_whimper": -1.0, "dog_sniff": 14.0, "dog_happy": 3.0,
	"big_bark": -11.0, "cart_rattle": 2.0, "trash_roll": 4.0, "pot_break": 9.0, "umbrella_open": 11.0, "lamp_on": -2.0,
	"heavy_hit": -1.0, "van_brake": 7.0,
	"ui_hover": 6.0, "ui_click": 5.0}
## Efectos largos: no se enciman consigo mismos y se cortan al rebobinar, al ganar o al salir del nivel.
const LONG_SOUNDS := ["alarm", "thunder", "van_engine", "freeze"]
## Estos también se cortan, pero puede sonar más de uno a la vez (caen varias cosas juntas).
const CUT_SOUNDS := ["falling", "slow"]

## Dificultad elegida. Cada una guarda sus propios huesitos, niveles terminados y marcas:
## bones, completed y best son siempre los de la elegida.
var difficulty: int = Difficulty.NORMAL
var _progress: Array = []  # por dificultad: {"bones": {}, "completed": [], "best": {}}
var current_level := 0
var current_slides := ""
var _step := -1
## true si el nivel se está reintentando (el perrito se despierta más rápido).
var retry := false
## Cuántas veces murió el perrito en la partida (para la pantalla final).
var deaths := 0
## Controles que el jugador ya usó (no se vuelven a enseñar).
var learned := {}
## Controles practicados en el tutorial desde que se abrió el juego: los niveles no los vuelven a enseñar.
var practiced := {}
## Lo que presentan los niveles anteriores que se saltearon: en el nivel actual no se enseña (ver enter_level).
var assumed := {}
## Niveles terminados en esta partida: lo que no se llegó a aprender ahí se sigue enseñando en los siguientes.
var played := {}
## El tutorial se ofrece una sola vez, al tocar "Jugar" (se guarda con el progreso).
var tutorial_offered := false
## true si se entró al tutorial desde "Jugar": al salir empieza la partida en vez de volver al menú.
var tutorial_then_play := false
## Niveles cuyo texto inicial ya se leyó en esta partida (no se vuelve a mostrar).
var intro_seen := {}
## Poderes de teclado cuyo cartel de "¡Nuevo poder!" ya se vio en esta partida (no se repite al reiniciar).
var powers_shown := {}
var bones := {}  # nivel -> [huesito 1, 2, 3] (lo ganado queda ganado, también entre partidas)
## Niveles terminados alguna vez (el siguiente queda desbloqueado).
var completed: Array = []
## Mejores marcas por nivel: {"time": segundos, "returns": vueltas a banderitas}.
var best := {}
## Datos del intento actual del nivel, para la pantalla final.
var run_returns := 0  # veces que volvió a una banderita
var run_saves := 0  # empujones en el último instante (tecla dorada)

## La persona salió de la pantalla completa (solo en la web).
signal fullscreen_exited
var _fullscreen_callback: JavaScriptObject  # hay que guardarlo: si se libera, deja de avisar
var _music: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _ambience_name := ""
var _ambience_tween: Tween
var _long_sounds := {}  # nombre -> reproductor, de los LONG_SOUNDS que están sonando
## Volumen de 0 a 1, por separado para la música y los efectos (se guarda con el progreso).
var music_volume := 0.8
var sfx_volume := SFX_VOLUME_DEFAULT
const SFX_VOLUME_DEFAULT := 0.4
const OLD_SFX_DEFAULT := 0.8  # el de antes: sonaban muy fuerte


func _ready() -> void:
	_setup_buses()
	load_progress()
	_apply_volumes()
	_setup_input()
	_watch_fullscreen()
	get_tree().node_added.connect(_add_button_sounds)
	_setup_menu_hand()
	# la primera escena ya entró al árbol antes de este _ready: node_added no avisa de sus botones
	for button in get_tree().root.find_children("*", "BaseButton", true, false):
		_add_button_sounds(button)
		_add_menu_hand(button)


func start_game() -> void:
	deaths = 0
	learned = practiced.duplicate()
	played.clear()
	intro_seen.clear()
	powers_shown.clear()
	_step = -1
	next_step()


## Número de nivel según el archivo de la escena (-1 si no es un nivel). Sirve también al correr la escena sola con F6.
func level_of_scene(path: String) -> int:
	for i in LEVELS.size():
		if LEVELS[i].get_file() == path.get_file():
			return i
	return -1


## Si se corrió la escena de un nivel sola (F6), acomoda el número de nivel y la dificultad:
## así el cartel, el progreso y "Siguiente" son los de ese nivel. Entrando desde el juego ya coinciden y no hace nada.
func _recognize_scene(path: String) -> void:
	var index := level_of_scene(path)
	if index < 0 or path == level_path(current_level):
		return
	current_level = index
	for i in DIFFICULTIES.size():
		if LEVELS[index].replace("levels/", "levels/" + DIFFICULTIES[i]["folder"]) == path:
			_use_difficulty(i)


## La llama el nivel al empezar: lo que presentan los niveles anteriores que no se jugaron se da por sabido.
func enter_level(path: String) -> void:
	_recognize_scene(path)
	assumed.clear()
	for i in level_of_scene(path):
		if not played.has(i):
			for id in TEACHES[i]:
				assumed[id] = true


## true si ya no hace falta enseñarlo: lo usó, o es de un nivel anterior que se salteó.
func knows(id: String) -> bool:
	return learned.has(id) or assumed.has(id)


## Pasa a lo siguiente de SEQUENCE (slides, nivel o escena).
func next_step() -> void:
	_step += 1
	if _step >= SEQUENCE.size():
		go_to_menu()
		return
	var step: Dictionary = SEQUENCE[_step]
	if step.has("slides"):
		current_slides = _slides_for(step["slides"])
		if current_slides.is_empty():
			next_step()
			return
		_change_scene(SLIDES_SCENE)
	elif step.has("level"):
		load_level(step["level"])
	else:
		_change_scene(step["scene"])


const FADE_TIME := 0.3

## Cambia de pantalla con un fundido: la anterior queda como foto encima y se desvanece.
## El cambio es inmediato (el fundido es solo la foto), así que no hay que esperar nada.
func _change_scene(path: String) -> void:
	if DisplayServer.get_name() != "headless":
		var photo := TextureRect.new()
		photo.texture = ImageTexture.create_from_image(get_viewport().get_texture().get_image())
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.set_anchors_preset(Control.PRESET_FULL_RECT)
		photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var layer := CanvasLayer.new()
		layer.layer = 100
		layer.process_mode = Node.PROCESS_MODE_ALWAYS
		layer.add_child(photo)
		add_child(layer)
		var tween := layer.create_tween().set_ignore_time_scale()
		tween.tween_interval(0.05)  # la pantalla nueva tarda un cuadro o dos en aparecer
		tween.tween_property(photo, "modulate:a", 0.0, FADE_TIME)
		tween.tween_callback(layer.queue_free)
	get_tree().change_scene_to_file(path)


## Slides que tocan en la dificultad elegida. Las que tienen "opening" lo muestran en lugar de la intro,
## "closing" en lugar del final, y saltean las de entre niveles ("" = no mostrar nada).
func _slides_for(group: String) -> String:
	var info: Dictionary = DIFFICULTIES[difficulty]
	if not info.has("opening"):
		return group
	match group:
		"intro":
			return info["opening"]
		"ending":
			return info["closing"]
	return ""


func load_level(index: int) -> void:
	current_level = index
	retry = false
	_reset_run()
	_change_scene(level_path(index))


## Desde la pantalla de elegir nivel: juega ese nivel y después sigue la historia desde ahí.
func play_from_select(index: int) -> void:
	deaths = 0
	_step = SEQUENCE.find({"level": index})
	load_level(index)


## Repetir el nivel desde la pantalla final (sin avanzar en la historia).
func replay_level() -> void:
	load_level(current_level)


## Escena del nivel en la dificultad elegida.
func level_path(index: int) -> String:
	return LEVELS[index].replace("levels/", "levels/" + DIFFICULTIES[difficulty]["folder"])


func set_difficulty(value: int) -> void:
	if not difficulty_unlocked(value):
		return
	_use_difficulty(value)
	save_progress()


func _use_difficulty(value: int) -> void:
	difficulty = value
	bones = _progress[value]["bones"]
	completed = _progress[value]["completed"]
	best = _progress[value]["best"]


## Cuenta lo logrado en cualquier dificultad: lo que se abrió no se vuelve a cerrar.
func difficulty_unlocked(value: int) -> bool:
	match value:
		Difficulty.VERY_HARD:
			return range(DIFFICULTIES.size()).any(difficulty_finished)
		Difficulty.LIMIT:
			return _progress.any(func(p): return _count_bones(p["bones"]) >= LEVELS.size() * BONES_PER_LEVEL)
	return true


## true si terminó los 4 niveles en esa dificultad alguna vez: lleva el huesito dorado en los menús.
func difficulty_finished(value: int) -> bool:
	return _progress[value]["completed"].size() >= LEVELS.size()


func _count_bones(by_level: Dictionary) -> int:
	var total := 0
	for level in by_level:
		total += by_level[level].count(true)
	return total


func is_unlocked(index: int) -> bool:
	if OS.has_feature("editor"):  # al probar desde Godot están todos abiertos; en el juego exportado, no
		return true
	return index == 0 or completed.has(index - 1)


func _reset_run() -> void:
	run_returns = 0
	run_saves = 0


## El perrito llegó: guarda que el nivel está terminado y las mejores marcas. Devuelve qué marcas mejoró.
func finish_level(level: int, earned_bones: Array, seconds: float) -> Dictionary:
	var open_before := range(DIFFICULTIES.size()).filter(difficulty_unlocked)
	save_bones(level, earned_bones)
	if not completed.has(level):
		completed.append(level)
	var record: Dictionary = best.get(level, {})
	var improved := {}
	if not record.has("time") or seconds < record["time"]:
		improved["time"] = record.has("time")
		record["time"] = seconds
	if not record.has("returns") or run_returns < record["returns"]:
		improved["returns"] = record.has("returns")
		record["returns"] = run_returns
	best[level] = record
	# dificultades que se acaban de abrir (las muestra la pantalla final del nivel)
	improved["difficulties"] = range(DIFFICULTIES.size()).filter(func(i): return difficulty_unlocked(i) and not open_before.has(i))
	save_progress()
	return improved


func save_progress() -> void:
	var cfg := ConfigFile.new()
	for i in _progress.size():
		var suffix := _section_suffix(i)
		for level in _progress[i]["bones"]:
			cfg.set_value("huesitos" + suffix, str(level), _progress[i]["bones"][level])
		cfg.set_value("progreso" + suffix, "terminados", _progress[i]["completed"])
		for level in _progress[i]["best"]:
			cfg.set_value("marcas" + suffix, str(level), _progress[i]["best"][level])
	cfg.set_value("opciones", "dificultad", difficulty)
	cfg.set_value("opciones", "tutorial_ofrecido", tutorial_offered)
	cfg.set_value("opciones", "volumen_musica", music_volume)
	cfg.set_value("opciones", "volumen_efectos", sfx_volume)
	cfg.set_value("opciones", "volumen_version", 2)
	cfg.save(SAVE_PATH)


## Normal usa las secciones de siempre (las partidas viejas siguen valiendo); las demás, "huesitos_1", etc.
func _section_suffix(i: int) -> String:
	return "" if i == Difficulty.NORMAL else "_%d" % i


func load_progress() -> void:
	_progress.clear()
	for i in DIFFICULTIES.size():
		_progress.append({"bones": {}, "completed": [], "best": {}})
	_use_difficulty(Difficulty.NORMAL)
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for i in _progress.size():
		var suffix := _section_suffix(i)
		if cfg.has_section("huesitos" + suffix):
			for key in cfg.get_section_keys("huesitos" + suffix):
				_progress[i]["bones"][int(key)] = cfg.get_value("huesitos" + suffix, key)
		_progress[i]["completed"] = cfg.get_value("progreso" + suffix, "terminados", [])
		if cfg.has_section("marcas" + suffix):
			for key in cfg.get_section_keys("marcas" + suffix):
				_progress[i]["best"][int(key)] = cfg.get_value("marcas" + suffix, key)
	var chosen: int = clampi(cfg.get_value("opciones", "dificultad", Difficulty.NORMAL), 0, DIFFICULTIES.size() - 1)
	_use_difficulty(chosen if difficulty_unlocked(chosen) else Difficulty.NORMAL)
	tutorial_offered = cfg.get_value("opciones", "tutorial_ofrecido", false)
	music_volume = clampf(cfg.get_value("opciones", "volumen_musica", music_volume), 0.0, 1.0)
	sfx_volume = clampf(cfg.get_value("opciones", "volumen_efectos", sfx_volume), 0.0, 1.0)
	# Las partidas viejas guardaban 0.8 aunque nadie tocara la barra: esas pasan al volumen inicial nuevo, una sola vez.
	if not cfg.has_section_key("opciones", "volumen_version") and is_equal_approx(sfx_volume, OLD_SFX_DEFAULT):
		sfx_volume = SFX_VOLUME_DEFAULT


## Se llama cuando el perrito muere: el nivel vuelve a empezar desde el principio.
func restart_level() -> void:
	deaths += 1
	retry = true
	_reset_run()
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
	return _count_bones(bones)


## then_play: al terminar o salir del tutorial empieza la partida.
func go_to_tutorial(then_play := false) -> void:
	tutorial_then_play = then_play
	mark_tutorial_offered()
	_change_scene(TUTORIAL_SCENE)


func mark_tutorial_offered() -> void:
	if not tutorial_offered:
		tutorial_offered = true
		save_progress()


func go_to_difficulty_select() -> void:
	_change_scene(DIFFICULTY_SCENE)


func go_to_menu() -> void:
	_change_scene(MENU_SCENE)


func go_to_level_select() -> void:
	_change_scene(LEVEL_SELECT_SCENE)


## Reproduce res://audio/<nombre>.ogg (o .wav). Si el archivo no existe todavía, no hace nada.
## Devuelve el reproductor (o null), por si hay que cortarlo antes con fade_sound.
func play_sound(sound_name: String, volume_db := 0.0) -> AudioStreamPlayer:
	var stream := _load_audio(sound_name)
	if stream == null:
		return null
	var current = _long_sounds.get(sound_name)
	if is_instance_valid(current) and current.get_playback_position() < 1.0:
		return current  # recién empezó: no arranca de nuevo
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db + SOUND_DB.get(sound_name, 0.0)
	player.bus = "Efectos"
	add_child(player)
	player.finished.connect(player.queue_free)
	if LONG_SOUNDS.has(sound_name):
		_fade_long_sound(sound_name)
		_long_sounds[sound_name] = player
	if CUT_SOUNDS.has(sound_name):
		player.add_to_group("cut_sounds")
	player.play()
	return player


## Corta los efectos largos que sigan sonando (truenos, alarma, camioneta).
func stop_long_sounds() -> void:
	for sound_name in _long_sounds.keys():
		_fade_long_sound(sound_name)
	for player in get_tree().get_nodes_in_group("cut_sounds"):
		fade_sound(player, 0.4)


func _fade_long_sound(sound_name: String) -> void:
	var old = _long_sounds.get(sound_name)
	_long_sounds.erase(sound_name)
	fade_sound(old, 0.4)


## Apaga de a poco un efecto que devolvió play_sound. Si ya terminó, no hace nada.
func fade_sound(player, time := 0.15) -> void:
	if not is_instance_valid(player) or player.is_queued_for_deletion():
		return
	var fade_out: Tween = player.create_tween()
	fade_out.tween_property(player, "volume_db", -50.0, time)
	fade_out.tween_callback(player.queue_free)


func _load_audio(sound_name: String) -> AudioStream:
	for extension in [".ogg", ".wav", ".mp3"]:
		var path: String = AUDIO_FOLDER + sound_name + extension
		if ResourceLoader.exists(path):
			return load(path)
	return null


## Música del lugar, en loop: res://audio/musica_<lugar>.ogg (menu, historia, parque, ciudad, perrera, barrio).
## Los de MUSIC_ONCE (victoria) suenan una vez y después queda en silencio.
## Si ese lugar no tiene tema propio usa music.ogg, y si tampoco está, queda en silencio.
## Si ya suena ese tema, sigue de largo (al reiniciar el nivel no vuelve a empezar).
func play_music(place: String) -> void:
	var stream := _load_audio("musica_" + place)
	if stream == null:
		stream = _load_audio("music")
	if _music and _music.stream == stream:
		return
	if _music:
		var old := _music
		_music = null
		var fade_out := old.create_tween()
		if MUSIC_ONCE.has(place):
			fade_out.tween_property(old, "volume_linear", 0.0, MUSIC_FADE_OUT_ONCE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)  # se mantiene y después baja
		else:
			fade_out.tween_property(old, "volume_db", -50.0, MUSIC_FADE_OUT)
		fade_out.tween_callback(old.queue_free)
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		stream.loop = not MUSIC_ONCE.has(place)  # vuelve a empezar sin corte
		stream.loop_offset = MUSIC_LOOP_FROM.get(place, 0.0)
	_music = AudioStreamPlayer.new()
	_music.process_mode = Node.PROCESS_MODE_ALWAYS  # en la pausa sigue sonando
	_music.stream = stream
	_music.volume_db = MUSIC_DB.get(place, MUSIC_DB_DEFAULT)
	_music.bus = "Musica"
	add_child(_music)
	if not MUSIC_ONCE.has(place):
		_music.finished.connect(_music.play)  # loop de los .wav y .mp3
	else:
		_music.finished.connect(_after_victory)
	_music.play(MUSIC_START_FROM.get(place, 0.0))


## Terminó la música de ganar: sube el sonido de fondo del lugar. Si el lugar no tiene (la perrera), vuelve su música.
func _after_victory() -> void:
	if _ambience:
		_fade_ambience(AMBIENCE_WIN_BOOST.get(_ambience_name, AMBIENCE_WIN_BOOST_DEFAULT), AMBIENCE_WIN_TIME)
	else:
		play_music(_ambience_name)


## Calla la música y el sonido de fondo (para un video con su propio sonido); con false siguen desde donde estaban.
func pause_music(paused: bool) -> void:
	for player in [_music, _ambience]:
		if player:
			player.stream_paused = paused


## Sonido de fondo del lugar, en loop: res://audio/ambiente_<lugar>.ogg. Si ya suena ese, sigue de largo
## (y vuelve a su volumen, si había subido al ganar).
func play_ambience(place: String) -> void:
	if place == _ambience_name:
		_fade_ambience(0.0, 0.8)
		return
	_ambience_name = place
	if _ambience:
		var old := _ambience
		_ambience = null
		_ambience_tween.kill()
		var fade_out := old.create_tween()
		fade_out.tween_property(old, "volume_db", -50.0, 0.8)
		fade_out.tween_callback(old.queue_free)
	var stream := _load_audio("ambiente_" + place)
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		stream.loop = true  # vuelve a empezar sin corte
	_ambience = AudioStreamPlayer.new()
	_ambience.stream = stream
	_ambience.volume_db = -40.0
	_ambience.bus = "Efectos"
	add_child(_ambience)
	_ambience.finished.connect(_ambience.play)  # loop
	_ambience.play()
	_fade_ambience(0.0, 0.8)


## Lleva el sonido de fondo a su volumen más boost (en dB).
func _fade_ambience(boost: float, time: float) -> void:
	if _ambience == null:
		return
	if _ambience_tween:
		_ambience_tween.kill()
	_ambience_tween = _ambience.create_tween()
	_ambience_tween.tween_property(_ambience, "volume_db", AMBIENCE_DB.get(_ambience_name, AMBIENCE_DB_DEFAULT) + boost, time)


## Todos los botones del juego suenan igual, sin tener que conectarlos uno por uno.
func _add_button_sounds(node: Node) -> void:
	if node is Button and not node.pressed.is_connected(play_sound.bind("ui_click")):
		node.pressed.connect(play_sound.bind("ui_click"))
		var born := Time.get_ticks_msec()
		node.mouse_entered.connect(func():
			# los botones recién creados pasan un instante por la esquina: eso no es pasarles el mouse
			if not node.disabled and node.is_visible_in_tree() and Time.get_ticks_msec() - born > 300:
				play_sound("ui_hover"))


## En los menús, la mano apunta con el dedo sobre todo lo que se puede elegir (botones y barras de volumen).
## Para cambiar el dibujo alcanza con pisar el PNG: 48 x 48, con la punta del dedo en MENU_HAND_HOTSPOT.
const MENU_HAND := "res://art/cursor/apuntar.png"
const MENU_HAND_HOTSPOT := Vector2(7, 10)
## Fuera de los botones, la mano abierta: la flecha del sistema no se ve nunca.
const OPEN_HAND := "res://art/cursor/mano.png"
const OPEN_HAND_HOTSPOT := Vector2(28, 28)


func _setup_menu_hand() -> void:
	show_open_hand()
	if ResourceLoader.exists(MENU_HAND):
		Input.set_custom_mouse_cursor(load(MENU_HAND), Input.CURSOR_POINTING_HAND, MENU_HAND_HOTSPOT)
	get_tree().node_added.connect(_add_menu_hand)


## La mano abierta en lugar de la flecha. En los niveles, god.gd la cambia según lo que hace.
func show_open_hand() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if ResourceLoader.exists(OPEN_HAND):
		Input.set_custom_mouse_cursor(load(OPEN_HAND), Input.CURSOR_ARROW, OPEN_HAND_HOTSPOT)


func _add_menu_hand(node: Node) -> void:
	if node is Slider:
		node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	elif node is BaseButton and not node.draw.is_connected(_update_menu_hand.bind(node)):
		node.draw.connect(_update_menu_hand.bind(node))  # se redibuja al habilitarse o deshabilitarse
		_update_menu_hand(node)


## Lo que está bloqueado no se puede elegir: ahí queda la mano abierta.
func _update_menu_hand(button: BaseButton) -> void:
	var shape := Control.CURSOR_ARROW if button.disabled else Control.CURSOR_POINTING_HAND
	if button.mouse_default_cursor_shape != shape:
		button.mouse_default_cursor_shape = shape


## Dos buses de audio (además de Master): "Musica" y "Efectos", para tener volúmenes separados.
func _setup_buses() -> void:
	for bus_name in ["Musica", "Efectos"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var index := AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus_name)
			AudioServer.set_bus_send(index, "Master")


## volume: 0 a 1. Se aplica enseguida y se guarda.
func set_volume(kind: String, volume: float) -> void:
	if kind == "musica":
		music_volume = clampf(volume, 0.0, 1.0)
	else:
		sfx_volume = clampf(volume, 0.0, 1.0)
	_apply_volumes()
	save_progress()


func _apply_volumes() -> void:
	for pair in [["Musica", music_volume], ["Efectos", sfx_volume]]:
		var index := AudioServer.get_bus_index(pair[0])
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(pair[1], 0.0001)))
		AudioServer.set_bus_mute(index, pair[1] <= 0.01)


## Teclas del juego. Se crean por código para no tener que tocar la configuración del proyecto.
func _setup_input() -> void:
	# mano izquierda: dirección dos veces = Empuje, mantenida = Muro (direction_keys.gd); E = Lento
	_add_key_action("power_slow", [KEY_E])
	_add_key_action("dir_left", [KEY_A, KEY_LEFT])
	_add_key_action("dir_right", [KEY_D, KEY_RIGHT])
	_add_key_action("dir_back", [KEY_W, KEY_UP])
	_add_key_action("retry_checkpoint", [KEY_R])
	# la P hace lo mismo que Esc: en la web, a pantalla completa, el navegador usa Esc para salir de ahí
	_add_key_action("back_to_menu", [KEY_ESCAPE, KEY_P])
	_add_key_action("ui_cancel", [KEY_P])


## En la web avisa con `fullscreen_exited` al salir de la pantalla completa. Esc no le llega al juego en ese
## momento, y adentro del marco de itch.io `fullscreenElement` está vacío: por eso se mira también el tamaño
## (si cubre la pantalla, o si el marco se achicó de golpe en las dos medidas).
func _watch_fullscreen() -> void:
	if not OS.has_feature("web"):
		return
	_fullscreen_callback = JavaScriptBridge.create_callback(func(_args): fullscreen_exited.emit.call_deferred())
	JavaScriptBridge.get_interface("window").onGameFullscreenExited = _fullscreen_callback
	JavaScriptBridge.eval("""(function () {
		var mode = window.matchMedia('(display-mode: fullscreen)');
		function isFull() {
			return !!document.fullscreenElement || mode.matches
				|| (window.innerWidth >= screen.width - 1 && window.innerHeight >= screen.height - 1);
		}
		var was = isFull(), width = window.innerWidth, height = window.innerHeight;
		function check() {
			var now = isFull();
			var shrunk = window.innerWidth < width * 0.95 && window.innerHeight < height * 0.95;
			if (!now && (was || shrunk)) window.onGameFullscreenExited();
			was = now;
			width = window.innerWidth;
			height = window.innerHeight;
		}
		window.addEventListener('resize', check);
		document.addEventListener('fullscreenchange', check);
		if (mode.addEventListener) mode.addEventListener('change', check);
	})()""", true)


func _add_key_action(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
