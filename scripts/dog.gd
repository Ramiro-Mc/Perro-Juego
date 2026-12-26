extends Area2D
## El perrito ciego (vista de costado). Camina solo hacia la derecha.
## Ciclo del nivel: duerme -> se despierta -> camina -> llega a la meta -> se vuelve a dormir.
##
## ARTE: usa los PNG de res://art/ automáticamente (mirando a la derecha):
##   perro_quieto.png                      quieto
##   perro_caminar_01.png ... _08.png      caminando
##   perro_dormido_01.png ...              durmiendo (loop)
##   perro_despertar_01.png ...            despertándose (una vez; si no está, usa dormirse al revés)
##   perro_dormirse_01.png ...             acostándose a dormir (una vez)
##   perro_sentado_01.png ...              sentado esperando (cuando el dios lo hace sentar)
##   perro_media_vuelta_01.png ...         se da vuelta al asustarse (una vez)
##   perro_volver_01.png ...               vuelve a mirar hacia adelante (una vez, después del último de media_vuelta)
##   perro_asustado_01.png ...             se agacha (una vez) y se queda en el último, tapándose los ojos
##   perro_uy_01.png ...                   cuando se lastima
## Si falta alguna, se usa la de quieto con un efecto provisorio.

signal died
signal woke_up
signal fell_asleep
signal bumped  ## con safe: algo lo tocó (en vez de lastimarse)

## Cuánto dura cada dibujo de perro_despertar, como en el original: dormido (3), se sienta, se para, se agacha, se estira (largo) y se para (2).
## En total siempre tarda wake_duration. Si cambia la cantidad de dibujos, duran todos lo mismo.
const WAKE_UNITS := [2.0, 8.0, 2.0, 2.0, 2.0, 2.0, 14.0, 3.0, 1.0]
## Lo mismo para perro_dormirse: los dos de espaldas duran la mitad, y el último ya es el dormido.
const FALL_ASLEEP_UNITS := [1.0, 1.0, 1.0, 0.5, 0.5, 1.0, 1.0, 0.5]

enum State { SLEEPING, WAKING, WALKING, STOPPED, SNIFFING, DEAD, GOING_TO_SLEEP, ASLEEP_AT_GOAL, REWIND }

@export var walk_speed := 45.0
## Segundos que duerme al empezar el nivel antes de despertarse.
@export var sleep_time_at_start := 2.0
## Lo que tarda en despertarse. También en dormirse, si no hay dibujos.
@export var wake_duration := 2.4
@export var art_scale := 0.13
## Olfato al azar: cada cuántos segundos (entre min y max) se frena a oler algo.
@export var sniff_every_min := 7.0
@export var sniff_every_max := 14.0
@export var sniff_duration := 1.4
## Aviso antes de frenarse a oler ("snif").
@export var sniff_warning := 0.5
## Asustado: se da media vuelta, se va hacia atrás y se queda quieto tapándose los ojos.
## La vuelta y la huida duran scared_retreat_time en total; retrocede scared_retreat_time x scared_retreat_speed px.
@export var scared_retreat_time := 1.5
@export var scared_retreat_speed := 36.0
## Lo que tarda en darse media vuelta, sin moverse (sale de scared_retreat_time; el resto lo camina más rápido).
@export var scared_turn_time := 0.5
## Lo que tarda en volver a mirar hacia adelante cuando se calma. Es solo el dibujo: ya va caminando.
@export var turn_back_time := 0.25
## Si nadie lo calma, se le pasa solo después de estos segundos (en total, contando el retroceso).
@export var scared_max_time := 6.0
@export var animation_fps := 10.0
## Velocidad de la caminata y de acostarse (la del dibujo original: 6 dibujos por segundo). Si apura el paso, se acelera sola.
@export var walk_fps := 6.0
## Velocidad de los dibujos de asustado (la del dibujo original).
@export var scared_fps := 12.0

var state := State.SLEEPING
## Hasta dónde camina (x de la meta). Lo pone el nivel.
var goal_x := INF
## Dónde se acuesta, si no es en goal_x: ya ganó, pero sigue caminando hasta acá. Lo pone la meta (goal.gd).
var bed_x := -INF
## Escalón antes de acostarse: dónde empieza y cuánto sube.
var step_x := INF
var step_height := 0.0
## Para el tutorial: se queda oliendo en esta x hasta que se la cambien (INF = no espera).
var wait_x := INF
## Para el tutorial: nada lo lastima, solo avisa con "bumped".
var safe := false
var _timer := 0.0
var _anim_time := 0.0
var _sprite_base_y := 0.0
var _frames_info := {}  # animación -> cantidad de frames dibujados (0 = usa quieto)
var sniff_enabled := true
var _sniff_timer := 0.0
var _sniff_warn := 0.0
var _scared := 0.0  # segundos que le quedan asustado (0 = tranquilo)
var _retreat := 0.0  # segundos que le quedan retrocediendo por el susto (contando la media vuelta)
var _facing_left := false  # ya se dio vuelta por el susto
var _turn_back := 0.0  # segundos que le quedan de volver a mirar hacia adelante
var _start_x := -INF  # no retrocede más atrás que el inicio del nivel
var _hearts := 0.0
## Lo que se guarda para rebobinar unos segundos.
var rewind_props: Array[String] = ["state", "_timer", "_scared", "_retreat", "_facing_left", "_turn_back", "_sniff_timer", "_sniff_warn", "_hearts"]

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	add_to_group("dog")
	_build_animations()


## start_x: dónde arranca (inicio o punto de control). sleeping: si arranca durmiendo.
func setup(start_x: float, sleeping: bool) -> void:
	position.x = start_x
	_start_x = start_x
	_sniff_timer = randf_range(sniff_every_min, sniff_every_max)
	if sleeping:
		state = State.SLEEPING
		_timer = sleep_time_at_start
	else:
		state = State.WALKING


## Se despierta dentro de estos segundos (cuando ya leyeron el texto del inicio).
func wake_in(seconds: float) -> void:
	if state == State.SLEEPING:
		_timer = seconds


## Dónde va a estar dentro de estos segundos si nada cambia (cuenta el susto y las paradas a oler).
## La usan las amenazas del fondo para apuntarle. Con foresee_sniff cuenta también la próxima parada a oler, aunque
## todavía no haya avisado: así lo que viene del fondo sale desde el principio hacia el lugar justo.
func predict_x(seconds: float, foresee_sniff := false) -> float:
	if is_scared() and state == State.WALKING:
		var running := minf(seconds, _retreat) - maxf(0.0, _retreat - _run_time())  # sin contar la media vuelta
		var back := maxf(0.0, running) * _run_speed() if _can_retreat() else 0.0
		return minf(position.x - back + walk_speed * maxf(0.0, seconds - _scared), goal_x)
	var walking := seconds
	if state == State.SNIFFING or state == State.STOPPED:
		walking = maxf(0.0, seconds - _timer)
	elif state != State.WALKING:
		walking = 0.0
	elif _sniff_warn > 0.0:  # está por frenarse a oler
		walking = minf(seconds, _sniff_warn) + maxf(0.0, seconds - _sniff_warn - sniff_duration)
	elif foresee_sniff and sniff_enabled and not _near_rhythm_hazard():
		var sniff_in := maxf(0.0, _sniff_timer) + sniff_warning
		walking = minf(seconds, sniff_in) + maxf(0.0, seconds - sniff_in - sniff_duration)
	return minf(position.x + current_speed() * walking, minf(goal_x, wait_x))


func is_alive() -> bool:
	return state != State.DEAD


func is_walking() -> bool:
	return state == State.WALKING


## true si está parado en wait_x esperando.
func is_waiting() -> bool:
	return state == State.WALKING and not is_scared() and position.x >= wait_x


## true si ya ganó y todavía está caminando hasta donde se acuesta.
func is_going_to_bed() -> bool:
	return state == State.GOING_TO_SLEEP and position.x < bed_x


func is_scared() -> bool:
	return _scared > 0.0 and is_alive()


## true si ya terminó de taparse los ojos (la animación de asustado no se repite: queda en el último dibujo).
func is_covering_eyes() -> bool:
	if not is_scared():
		return false
	if _frames_info.get("asustado", 0) == 0:
		return _retreat <= 0.0
	return sprite.animation == "asustado" and not sprite.is_playing()


## Cuánto camina hacia atrás en un susto, sin contar la media vuelta.
func _run_time() -> float:
	return maxf(0.1, scared_retreat_time - scared_turn_time) if _frames_info.get("media_vuelta", 0) > 0 else scared_retreat_time


## Va más rápido para retroceder lo mismo que si no se diera vuelta.
func _run_speed() -> float:
	return scared_retreat_speed * scared_retreat_time / _run_time()


## Se terminó el susto: si había quedado mirando hacia atrás, se da vuelta otra vez.
func _face_forward() -> void:
	if _facing_left and _frames_info.get("volver", 0) > 0:
		_turn_back = turn_back_time
	_facing_left = false


## Se asusta: se da media vuelta, retrocede un poco y se queda quieto, tapándose los ojos, hasta que lo acaricien.
## Si ya está asustado no vuelve a empezar: si no, los truenos lo podrían dejar trabado.
## Lo único que lo asusta son los truenos (thunder.gd).
func scare() -> void:
	if not is_alive() or state == State.GOING_TO_SLEEP or state == State.ASLEEP_AT_GOAL:
		return
	if _scared > 0.0:
		return
	GameManager.play_sound("dog_whimper")
	_scared = scared_max_time
	_retreat = scared_retreat_time
	_turn_back = 0.0
	_sniff_warn = 0.0
	if state == State.SNIFFING:
		state = State.WALKING  # deja de oler


## Retrocede solo si atrás no hay nada que lo lastime (el susto cuesta tiempo, no lo mete en un golpe inevitable).
func _can_retreat() -> bool:
	if position.x <= _start_x:
		return false
	for threat in get_tree().get_nodes_in_group("threats"):
		if not threat.active or threat.retired or not threat.side in ["rhythm", "chase"]:
			continue
		var behind: float = position.x - threat.global_position.x
		if behind > -40.0 and behind < 160.0:
			return false
	for light in get_tree().get_nodes_in_group("searchlights"):
		if light.threatening():
			return false
	return true


func calm() -> void:
	_scared = 0.0
	_retreat = 0.0
	_face_forward()
	_hearts = 1.2
	GameManager.play_sound("dog_calm")


## Se frena a oler algo que encontró en el camino (las palomas).
func smell(seconds: float) -> void:
	if state == State.WALKING and not is_scared():
		state = State.SNIFFING
		_timer = seconds
		_sniff_warn = 0.0
		GameManager.play_sound("dog_sniff")


## Lo que cae le pega cuando le toca el lomo, no cuando llega al piso: si no, parece que lo atraviesa
## y se lastima después "sin razón". BACK_HEIGHT: altura del lomo. BODY_HALF: medio cuerpo, sin la cola ni el hocico.
const BACK_HEIGHT := 36.0
const BODY_HALF := 24.0


## true si algo que baja de old_height a new_height (alturas sobre el piso) en world_x le toca el lomo.
func hit_from_above(world_x: float, old_height: float, new_height: float) -> bool:
	return is_alive() and old_height > BACK_HEIGHT and new_height <= BACK_HEIGHT and absf(world_x - global_position.x) < BODY_HALF


## Velocidad a la que camina ahora (asustado: negativa mientras retrocede, 0 cuando se queda quieto).
func current_speed() -> float:
	if is_scared():
		return -_run_speed() if _retreat > 0.0 and _retreat <= _run_time() and _can_retreat() else 0.0
	if is_waiting():
		return 0.0
	return walk_speed


## Frena al perrito un rato (por ejemplo, si el dios silba). Después sigue solo.
func _near_rhythm_hazard() -> bool:
	# tampoco en medio del granizo: sería injusto
	for zone in get_tree().get_nodes_in_group("hail_zones"):
		if zone.is_raining():
			return true
	for threat in get_tree().get_nodes_in_group("threats"):
		if threat.side == "rhythm" and absf(threat.global_position.x - position.x) < 140.0:
			return true
	return false


func die() -> void:
	if safe:
		bumped.emit()
		return
	if state == State.DEAD or state == State.GOING_TO_SLEEP or state == State.ASLEEP_AT_GOAL:
		return
	state = State.DEAD
	GameManager.play_sound("dog_yelp")
	died.emit()


## Caída en un pozo: cuánto dura (en segundos reales; entra en la cámara lenta de level.gd, así no alarga la espera),
## cuánto gira, el saltito del principio y de qué tamaño llega al fondo.
const FALL_TIME := 0.7
const FALL_SPIN := 2.4
const FALL_HOP := 14.0
const FALL_END_SCALE := 0.12
var _fall := -1.0  # segundos que lleva cayendo (-1 = no se cayó)
var _fall_to := Vector2.ZERO
var _fall_from := Vector2.ZERO


## Se cae en un pozo: es como die(), pero se lo ve caer. hole: el centro del agujero, en el mundo.
func fall_into(hole: Vector2) -> void:
	die()
	if state != State.DEAD or _fall >= 0.0:
		return
	_fall = 0.0
	_fall_to = to_local(hole)
	_fall_from = sprite.position
	sprite.play("walk")  # patalea


func _process(_delta: float) -> void:
	if _fall < 0.0 or state != State.DEAD:
		return
	_fall += _delta / Engine.time_scale  # en tiempo real, aunque haya cámara lenta
	var t := clampf(_fall / FALL_TIME, 0.0, 1.0)
	sprite.position.x = lerpf(_fall_from.x, _fall_to.x, smoothstep(0.0, 0.6, t))
	sprite.position.y = lerpf(_fall_from.y, _fall_to.y, t * t) - sin(minf(t * 2.0, 1.0) * PI) * FALL_HOP
	sprite.rotation = FALL_SPIN * t * t
	sprite.scale = Vector2.ONE * art_scale * lerpf(1.0, FALL_END_SCALE, smoothstep(0.1, 1.0, t))
	sprite.modulate.a = 1.0 - smoothstep(0.8, 1.0, t)
	sprite.speed_scale = 3.0 / Engine.time_scale


## Deja el dibujo como antes de caerse.
func _end_fall() -> void:
	_fall = -1.0
	sprite.position = Vector2(0.0, _sprite_base_y)
	sprite.rotation = 0.0
	sprite.scale = Vector2.ONE * art_scale
	sprite.modulate = Color.WHITE


## Tope de velocidad de las patas al rebobinar: más rápido, los dibujos parpadean.
const REWIND_MAX_PACE := 3.0
var _rewind_x := 0.0


## Rebobinado: el nivel mueve al perrito para atrás. Se ve caminando al revés.
func start_rewind() -> void:
	state = State.REWIND
	if _fall >= 0.0:
		_end_fall()
	sprite.visible = true
	sprite.flip_h = false
	sprite.speed_scale = 1.0
	sprite.play_backwards("walk")
	_rewind_x = position.x


## La llama el nivel en cada paso del rebobinado: las patas van al ritmo de lo que se movió, y quietas si no se movió.
func animate_rewind() -> void:
	var speed := (_rewind_x - position.x) * Engine.physics_ticks_per_second / walk_speed
	sprite.speed_scale = clampf(speed, -REWIND_MAX_PACE, REWIND_MAX_PACE)
	_rewind_x = position.x


## Después de rebobinar: vuelve a la animación que corresponde.
func after_rewind() -> void:
	if state == State.REWIND or state == State.DEAD:
		state = State.WALKING
	sprite.play("walk")  # otra vez para adelante: si no, sigue al revés porque la animación es la misma
	_update_animation()



## Con un perro de la camioneta atrás no se frena a oler solo: no daría tiempo a sacarlo.
func _van_dog_coming() -> bool:
	return get_tree().get_nodes_in_group("threats").any(func(t): return t.get("from_van") and t.active and not t.pushed and not t.retired)


func _physics_process(delta: float) -> void:
	_anim_time += delta
	if state == State.REWIND:
		queue_redraw()
		return
	match state:
		State.SLEEPING:
			_timer -= delta
			if _timer <= 0.0:
				_start_timed(State.WAKING, "despertar")
				GameManager.play_sound("dog_wake")
		State.WAKING:
			_timer -= delta
			if _timer <= 0.0:
				state = State.WALKING
				woke_up.emit()
		State.WALKING:
			if _retreat > 0.0 and not _can_retreat():
				_retreat = 0.0  # no puede seguir: se agacha ahí y ya no se levanta hasta calmarse
			var step := current_speed() * delta
			position.x = minf(position.x + step, wait_x) if step > 0.0 else position.x + step
			if sniff_enabled and not is_scared():
				_sniff_timer -= delta
				if _sniff_timer <= 0.0 and _sniff_warn <= 0.0:
					if _near_rhythm_hazard() or _van_dog_coming():
						_sniff_timer = 1.0  # no se frena a oler en medio de las hamacas: lo deja para después
					else:
						_sniff_warn = sniff_warning
				if _sniff_warn > 0.0:
					_sniff_warn -= delta
					if _sniff_warn <= 0.0 and not _van_dog_coming():
						state = State.SNIFFING
						_timer = sniff_duration
						_sniff_timer = randf_range(sniff_every_min, sniff_every_max)
						GameManager.play_sound("dog_sniff")
			if position.x >= goal_x:
				position.x = goal_x
				_start_timed(State.GOING_TO_SLEEP, "dormirse")
				GameManager.play_sound("dog_happy")
		State.STOPPED, State.SNIFFING:
			_timer -= delta
			if _timer <= 0.0:
				state = State.WALKING
		State.GOING_TO_SLEEP:
			if is_going_to_bed():
				_walk_to_bed(delta)
			else:
				_timer -= delta
			if _timer <= 0.0:
				state = State.ASLEEP_AT_GOAL
				fell_asleep.emit()

	if _scared > 0.0:
		_scared = maxf(0.0, _scared - delta)
		if _retreat > 0.0:
			_retreat = maxf(0.0, _retreat - delta)
			_facing_left = _retreat <= _run_time() + scared_turn_time * 0.5  # desde la mitad de la vuelta
		if _scared <= 0.0:
			_face_forward()
	else:
		_turn_back = maxf(0.0, _turn_back - delta)
	_hearts = maxf(0.0, _hearts - delta)
	if state == State.WALKING or state == State.STOPPED or state == State.SNIFFING:
		_check_danger()
	_update_animation()
	queue_redraw()


## Medio largo entre las patas de adelante y las de atrás, y en cuántos píxeles de camino sube cada par.
const PAWS_HALF := 17.0
const STEP_CLIMB := 14.0


## Camina hasta donde se acuesta. En el escalón suben primero las patas de adelante y después las de atrás.
func _walk_to_bed(delta: float) -> void:
	var floor_y := position.y + _step_rise(position.x)
	position.x = minf(position.x + walk_speed * delta, bed_x)
	position.y = floor_y - _step_rise(position.x)
	rotation = -atan2(_paws_rise(position.x + PAWS_HALF) - _paws_rise(position.x - PAWS_HALF), PAWS_HALF * 2.0)


func _step_rise(x: float) -> float:
	return (_paws_rise(x + PAWS_HALF) + _paws_rise(x - PAWS_HALF)) / 2.0


## Cuánto subieron las patas que están en esa x.
func _paws_rise(x: float) -> float:
	return step_height * smoothstep(step_x - STEP_CLIMB / 2.0, step_x + STEP_CLIMB / 2.0, x)


## Empieza un estado que dura lo que dure su animación (o wake_duration si no hay dibujos).
func _start_timed(new_state: State, anim: String) -> void:
	state = new_state
	_timer = wake_duration
	if _frames_info.get(anim, 0) > 1:
		_timer = _anim_units(sprite.sprite_frames, anim) / sprite.sprite_frames.get_animation_speed(anim)


## Suma de lo que dura cada dibujo de una animación (1 = un cuadro normal).
func _anim_units(frames: SpriteFrames, anim: String) -> float:
	var total := 0.0
	for i in frames.get_frame_count(anim):
		total += frames.get_frame_duration(anim, i)
	return total


func _check_danger() -> void:
	for area in get_overlapping_areas():
		if area.has_method("is_dangerous") and area.is_dangerous():
			die()
			return


# ---------------------------------------------------------------- dibujo y animación

func _update_animation() -> void:
	if _fall >= 0.0:
		return  # lo mueve _process
	var anim := "idle"
	match state:
		State.SLEEPING, State.ASLEEP_AT_GOAL: anim = "dormido"
		State.WAKING: anim = "despertar"
		State.GOING_TO_SLEEP: anim = "walk" if is_going_to_bed() else "dormirse"
		State.WALKING:
			if is_waiting():
				anim = "olfatear"
			elif not is_scared():
				anim = "volver" if _turn_back > 0.0 else "walk"
			elif current_speed() < 0.0:
				anim = "walk"
			elif _retreat > _run_time() and _can_retreat():
				anim = "media_vuelta"
			elif _frames_info.get("asustado", 0) > 0:
				anim = "asustado"
		State.STOPPED: anim = "sentado"
		State.SNIFFING: anim = "olfatear"
		State.DEAD: anim = "uy"
		State.REWIND: return
	if sprite.animation != anim:
		sprite.play(anim)
	sprite.flip_h = _facing_left and is_scared() and anim != "media_vuelta"  # esos dibujos ya se dan vuelta solos
	sprite.speed_scale = absf(current_speed()) / walk_speed if anim == "walk" else 1.0  # las patas acompañan al paso
	sprite.visible = state != State.DEAD

	# Efectos provisorios mientras no estén los dibujos.
	var offset_y := 0.0
	var squash := 1.0
	var progress := 0.0
	if state == State.WAKING or state == State.GOING_TO_SLEEP:
		progress = 1.0 - clampf(_timer / wake_duration, 0.0, 1.0)
	match state:
		State.WALKING:
			if _frames_info.get("walk", 0) <= 1 and current_speed() != 0.0:
				offset_y = -absf(sin(_anim_time * 10.0)) * 3.0
		State.SLEEPING, State.ASLEEP_AT_GOAL:
			if _frames_info.get("dormido", 0) == 0:
				squash = 0.75 + 0.03 * sin(_anim_time * 2.0)  # respira
			elif _frames_info["dormido"] == 1:
				squash = 1.0 + 0.03 * sin(_anim_time * 2.0)  # con un solo dibujo, respira por código
		State.WAKING:
			if _frames_info.get("despertar", 0) == 0:
				squash = lerpf(0.75, 1.0, progress)
				if progress > 0.6:  # saltito al final
					offset_y = -sin((progress - 0.6) / 0.4 * PI) * 10.0
		State.GOING_TO_SLEEP:
			if _frames_info.get("dormirse", 0) == 0:
				squash = lerpf(1.0, 0.75, progress)
	if state == State.SNIFFING and _frames_info.get("olfatear", 0) == 0:
		offset_y = absf(sin(_anim_time * 14.0)) * 2.0  # cabeceo provisorio
	sprite.scale = Vector2(art_scale, art_scale * squash)
	sprite.position.y = _sprite_base_y * squash + offset_y
	if is_scared():
		sprite.position.x = sin(_anim_time * 60.0) * 1.5  # tiembla
		sprite.modulate = Color(0.85, 0.9, 1.15)
	else:
		sprite.position.x = 0.0
		sprite.modulate = Color.WHITE


func _build_animations() -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var idle_textures := _load_frames("perro_quieto")
	var sources := {
		"idle": ["perro_quieto", true],
		"walk": ["perro_caminar", true],
		"dormido": ["perro_dormido", true],
		"despertar": ["perro_despertar", false],
		"dormirse": ["perro_dormirse", false],
		"sentado": ["perro_sentado", true],
		"olfatear": ["perro_olfatear", true],
		"media_vuelta": ["perro_media_vuelta", false],
		"volver": ["perro_volver", false],
		"asustado": ["perro_asustado", false],
		"uy": ["perro_uy", true],
	}
	for anim in sources:
		var textures := _load_frames(sources[anim][0])
		var reversed := false
		if anim == "despertar" and textures.is_empty():
			# Se levanta con los dibujos de acostarse al revés. El primero (oliendo) no va: termina parado.
			textures = _load_frames("perro_dormirse").slice(1)
			textures.reverse()
			reversed = true
		elif anim == "volver" and not textures.is_empty():
			textures = _load_frames("perro_media_vuelta").slice(-1) + textures  # arranca de espaldas, como quedó
		_frames_info[anim] = textures.size()
		if textures.is_empty():
			textures = idle_textures
		frames.add_animation(anim)
		var fps := animation_fps
		if anim in ["walk", "dormirse"]:
			fps = walk_fps
		elif anim == "asustado":
			fps = scared_fps
		elif anim == "media_vuelta":
			fps = textures.size() / scared_turn_time
		elif anim == "volver":
			fps = textures.size() / turn_back_time
		frames.set_animation_speed(anim, fps)
		frames.set_animation_loop(anim, sources[anim][1])
		for i in textures.size():
			# Al acostarse, el último dibujo (ya echado) se queda el doble, como en el original.
			var held: bool = textures.size() > 1 and ((anim == "dormirse" and i == textures.size() - 1) or (reversed and i == 0))
			var units := 2.0 if held else 1.0
			if anim == "despertar" and not reversed and textures.size() == WAKE_UNITS.size():
				units = WAKE_UNITS[i]
			elif anim == "dormirse" and textures.size() == FALL_ASLEEP_UNITS.size():
				units = FALL_ASLEEP_UNITS[i]
			frames.add_frame(anim, textures[i], units)
		if anim == "despertar" and textures.size() > 1:
			# Despertarse tarda siempre wake_duration, para no cambiar el ritmo del nivel.
			frames.set_animation_speed(anim, _anim_units(frames, anim) / wake_duration)
	sprite.sprite_frames = frames
	if not idle_textures.is_empty():
		# El origen del perrito está en sus patas: subimos el dibujo para que apoye en el piso.
		_sprite_base_y = -idle_textures[0].get_height() * art_scale * 0.5 + 3.0
	sprite.scale = Vector2.ONE * art_scale
	sprite.position.y = _sprite_base_y
	sprite.play("idle")


## Busca nombre.png o nombre_01.png, nombre_02.png, ...
func _load_frames(prefix: String) -> Array[Texture2D]:
	var result: Array[Texture2D] = []
	var single := "res://art/%s.png" % prefix
	if ResourceLoader.exists(single):
		result.append(load(single))
		return result
	var i := 1
	while true:
		var path := "res://art/%s_%02d.png" % [prefix, i]
		if not ResourceLoader.exists(path):
			break
		result.append(load(path))
		i += 1
	return result


func _draw() -> void:
	var head := Vector2(18, _sprite_base_y * 2.0)
	if is_scared():
		# gotitas de susto
		var sweat := head + Vector2(-30, 6)
		if sprite.animation == "asustado" and _frames_info.get("asustado", 0) > 0:
			sweat += Vector2(40, 10)  # agachado, la cabeza queda más abajo y adelante
		if sprite.flip_h:
			sweat.x = -sweat.x
		draw_circle(sweat + Vector2(0, fmod(_anim_time * 20.0, 8.0)), 2.0, Color(0.6, 0.85, 1.0))
		draw_circle(sweat + Vector2(-8, -4 + fmod(_anim_time * 20.0 + 4.0, 8.0)), 2.0, Color(0.6, 0.85, 1.0))
	if _hearts > 0.0:
		# tres corazones que suben, uno atrás del otro
		for i in 3:
			var t := clampf(((1.2 - _hearts) - i * 0.15) / 0.9, 0.0, 1.0)
			if t > 0.0 and t < 1.0:
				var grow := minf(1.0, t * 6.0) * minf(1.0, (1.0 - t) * 4.0)
				draw_heart(self, head + Vector2([-10, 4, -22][i] + sin(t * 5.0) * 3.0, -8 - t * 30.0), grow)
	match state:
		State.SLEEPING, State.ASLEEP_AT_GOAL, State.GOING_TO_SLEEP:
			# "zzz" que suben
			for i in (0 if is_going_to_bed() else 3):
				var t := fmod(_anim_time * 0.6 + i / 3.0, 1.0)
				var pos := head + Vector2(6 + t * 14, -t * 22)
				var zed_size := Vector2(ZED.get_width() / float(ZED.get_height()), 1.0) * (8.0 + t * 6.0)
				draw_texture_rect(ZED, Rect2(pos - Vector2(0, zed_size.y), zed_size), false, Color(1, 1, 1, 1.0 - t))
		State.WAKING:
			draw_texture_rect(WARNING, Rect2(head + Vector2(2, -22), Vector2(10.3, 20.0)), false)
		State.STOPPED:
			Tipo.draw_outlined(self, head + Vector2(4, -4), "?", 14, Color.WHITE)
		State.SNIFFING:
			Tipo.draw_outlined(self, head + Vector2(2, -4), "sniff sniff", 13, Color.WHITE)
		State.WALKING:
			if _sniff_warn > 0.0:
				Tipo.draw_outlined(self, head + Vector2(2, -4), "sniff?", 13, Color(1, 1, 0.6))
		State.DEAD:
			if _fall >= 0.0:
				if _fall >= FALL_TIME:
					Tipo.draw_outlined(self, _fall_to + Vector2(-14, -18), "ouch!", 13, Color.WHITE)
				return
			draw_texture_rect(CLOUD, Rect2(-28, -31, 56, 34.2), false)
			Tipo.draw_outlined(self, Vector2(-14, -10), "ouch!", 13, Color.WHITE)


## También lo usa el perrito del menú (menu_dog.gd).
const HEART := preload("res://art/ui/corazon.png")
const ZED := preload("res://art/ui/avisos/zeta.png")
const WARNING := preload("res://art/ui/avisos/exclamacion.png")
const CLOUD := preload("res://art/objetos/nube.png")

static func draw_heart(canvas: CanvasItem, center: Vector2, grow := 1.0) -> void:
	var heart_size := Vector2(HEART.get_width() / float(HEART.get_height()), 1.0) * 15.0 * grow
	canvas.draw_texture_rect(HEART, Rect2(center - heart_size / 2.0, heart_size), false)
