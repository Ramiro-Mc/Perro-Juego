# Perrito Ciego: prototipo (BOB Game Jam 2026)

Prototipo jugable en **Godot 4.8** (GDScript, renderer Compatibility, listo para web, solo PC). Ventana de **1920 x 1080**: el juego se arma sobre una grilla de 640 x 360 que se agranda 3 veces, y se dibuja a la resolución completa (el arte se ve nítido).
Versión 11: juego de costado a **dos manos** (teclado + mouse), 4 niveles con una regla especial cada uno (la plaza, la tormenta a oscuras, los reflectores, la persecución con granizo), slides de historia, huesitos y final secreto. Los controles se enseñan solos la primera vez que hacen falta, y hay **3 esquemas de controles** para elegir en el menú. Cada nivel está dividido en **secciones por puntos de control** (banderitas): al lastimarse, el tiempo vuelve hasta la última banderita y se sigue desde ahí. El perrito ya usa el dibujo del equipo; el resto son formas provisorias.

## Cómo abrirlo

1. Bajá Godot 4.8 (versión estándar, **no** la .NET) de https://godotengine.org/download
2. Descomprimí este zip en una carpeta.
3. Abrí Godot, tocá **Importar**, elegí el archivo `project.godot` de esa carpeta y dale a **Importar y editar**.
4. Apretá **F5** (o el botón ▶ arriba a la derecha) para jugar.

La primera vez tarda unos segundos porque importa las imágenes.

## Cómo se juega

**Esquemas de controles:** el juego es **teclado + mouse** (lo elegido). Los otros dos quedan en el código y se pueden probar desde la pausa, solo por esa sesión:
- **Teclado + mouse:** lo de abajo.
- **Solo mouse (gestos):** empujar = agarrar la amenaza con clic y arrastrar hacia donde tiene que salir (izquierda, derecha, o arriba para lo que sale del fondo). Rueda del mouse = congelar.
- **Teclado con combinaciones:** cada amenaza muestra una secuencia de 2 teclas (3 para perreros, perros bravos y la camioneta): la primera es la de su lado (A, D o W) y las otras salen de Q, E, Z, X, C. Una tecla equivocada borra lo que venías tocando. En este modo no hay recarga para empujar: la dificultad está en la combinación.

**Aprender jugando:** no hay tarjeta de controles. La primera vez que aparece algo que se resuelve con un control que todavía no usaste, el tiempo se pone muy lento y aparece la tecla (o el mouse) con un textito. Sigue lento hasta que lo usás. Lo aprendido no se vuelve a explicar en esa partida.

- Vista de costado. El perrito es ciego: arranca durmiendo, se despierta y camina solo hacia la derecha. La cámara lo sigue. Al llegar al lugar seguro del nivel se vuelve a dormir.
- **Mano izquierda (teclado):**
  - **A / ←**: empujar lo que viene de la izquierda. **D / →**: lo de la derecha. **W / ↑**: mandar al fondo lo que sale de atrás. Solo alcanza lo que está dentro del **círculo** alrededor del perrito.
  - **Espacio**: congela las amenazas 2,5 segundos (desde el nivel 2).
  - Cada poder tiene **recarga** (arriba a la izquierda). El empujón solo gasta la recarga si pega: apretar al vacío no se cobra (el círculo titila en rojo para avisar que no había nada adentro).
- **Mano derecha (mouse):**
  - **Frenar juegos** (nivel 1): clic sostenido sobre la hamaca, el subibaja o la calesita. Se quedan quietos mientras no soltás, aunque muevas el mouse (se dibuja una mano con pausa encima y el juego se pone celeste). Al soltar vuelve a moverse: nunca hay una parte quieta que parezca pausa.
  - **Atrapar** (nivel 1): las piñas, ramas, macetas y baldes avisan con una sombra que crece. Clic sostenido sobre el objeto y arrastralo lejos del perrito: cuando ya está lejos se suelta solo y sale volando (así la mano queda libre enseguida). Si lo soltás cerca del perrito, vuelve a caer.
  - **Puentes** (nivel 2): en los pozos de obra, mantené el clic en un borde y soltá en el otro para tender una tabla. La enseñanza marca los dos bordes y muestra una mano haciendo el gesto.
  - **Linterna** (nivel 2): la ciudad está a oscuras; el cursor ilumina un poquito.
  - **Acariciar** (nivel 2): si truena o si usás muchos poderes seguidos (con 3 seguidos se pone nervioso y aparece "?!"; con 5 se asusta), el perrito se asusta y corre más rápido. La primera vez que pasa, un cartelito explica por qué, y el nivel 2 lo avisa al empezar. Pasale el mouse por encima de un lado al otro para calmarlo.
  - **Tapar reflectores** (nivel 3): poné el cursor encima de un reflector y la mano lo tapa.
  - **Granizo** (nivel 4): las piedras caen lento en toda la pantalla, cada una con su sombra en el piso. Hacé clic en las que le van a pegar al perrito para deshacerlas; las demás dejalas pasar.
- **La regla especial de cada nivel:**
  1. **El parque: la plaza.** Hamacas, sube y baja y calesita se mueven con ritmo fijo y no se pueden empujar. Una franja en el piso se pone roja donde golpean. Agarralos con el mouse (clic sostenido) para frenarlos mientras pasa el perrito. Cada uno pide algo distinto: la primera hamaca sola para aprender, **dos sube y baja seguidos** (soltar uno y agarrar el otro), la **calesita con envión** (si la soltás enseguida sale más rápido y abre los brazos un rato), una **hamaca con una bici que llega de atrás** mientras la frenás (con teclado; en "solo mouse" esa bici no sale) y un **sube y baja rápido** al final.
  2. **La ciudad: noche de tormenta.** Todo oscuro, con una linterna chiquita (las teclas y los avisos se ven igual, por encima de la oscuridad). Cada tanto cae un rayo que ilumina toda la pantalla un instante, y el trueno asusta al perrito.
  3. **La perrera: reflectores.** Varios seguidos, cada uno con su ritmo; la luz barre el piso. Las luces van lento, pero si tocan al perrito (cualquier parte de la luz sobre cualquier parte del perro), el tiempo se frena un instante, aparece **"¡TE VIERON!"** sobre la lámpara con líneas a los dos bordes, suena la alarma y **salta de todo**: un perrero por cada lado, un perro que se escapa de las jaulas del fondo y, un toque después, un perro bravo de frente (la primera vez un cartelito lo explica). No perdés directamente, pero es difícil zafar. Con `catch_on_sight = true` en el reflector, en cambio, lo atrapan al toque (vuelve a la banderita). Tapá un reflector con el mouse (uno por vez): aunque esté tapado se ve el contorno de adónde apunta. En **dos tramos hay dos reflectores juntos**: no alcanza con tapar, hay que congelar uno y tapar el otro (un reflector congelado no ve; en la perrera congelar dura 4,5 segundos). No hay autos: de las jaulas del fondo se escapan perros, y **guardias** hacen la ronda con linterna aunque tapes todas las luces.
  4. **El barrio: persecución.** La camioneta de la perrera lo sigue desde la izquierda y se acerca de a poco; si lo alcanza, lo atrapa. **No se puede empujar:** hay que usar las otras cosas en su contra. Una bici o skate que empujás hacia atrás la choca, una maceta que le tirás encima la golpea, y el granizo que no deshacés le pega. Cada golpe la manda para atrás y la deja mareada. Además graniza, cada tramo más fuerte que el anterior.
- **Olfateo al azar:** cada tanto el perrito se frena a oler algo ("snif?" avisa medio segundo antes). Cambia los tiempos y hay que adaptarse.
- **Cámara lenta salvadora:** como mucho cada 20 segundos, si algo está por lastimarlo y todavía se puede evitar, el tiempo se frena un instante y la tecla se ve más grande.
- Cuando hay que reaccionar, aparece la **tecla (o el mouse) en pantalla** sobre la amenaza. La tecla se pone **dorada** en el último instante (empujar "al límite" no asusta al perrito). Al lado va una flechita con la dirección del empujón (y la flecha del teclado, que también sirve). La primera vez de cada poder, el tutorial (celeste) muestra la tecla apretándose sola. El nivel 1 presenta los poderes de a uno: izquierda, derecha, fondo, frenar juego, atrapar.
- **Texto del inicio:** cada nivel arranca con su nombre y un textito de contexto, que dura según lo largo que sea (de 4 a 10 segundos). El perrito duerme hasta que se va. Vuelve a aparecer al reiniciar con R (no al volver a una banderita).
- Si algo lo alcanza: **cámara lenta** y **rebobinado**: el perrito, las amenazas, lo que cayó y el granizo vuelven **hasta el último punto de control** y se sigue jugando desde ahí. La barra de abajo muestra el avance y las banderitas (doradas = ya pasadas). La banderita guarda solo cuando no hay nada a punto de lastimarlo; si no, espera un toque.
- **Huesitos (3 por nivel, 12 en total):** en cada nivel aparecen 3 huesitos flotando. Hay que agarrarlos con el mouse y arrastrarlos hasta el perrito antes de que desaparezcan. Cada uno es más difícil que el anterior: dura menos y se va moviendo. Arriba a la derecha se ve cuántos llevás. **Riesgo:** mientras llevás un huesito, el perrito lo huele y apura el paso, y si se lastima antes de la próxima banderita, el huesito vuelve a su lugar. Lo que ganás al terminar el nivel queda ganado: no hace falta sacar los 3 en la misma pasada. Con los 12 se ve una **slide secreta** al final.
- **Cursor:** cambia según lo que hace la mano: mano abierta, mano cerrada mientras agarrás algo, acariciar sobre el perrito asustado, palma sobre un reflector, tabla cerca del borde de un pozo, y con granizo la nube es el cursor. Son dibujos provisorios en `art/cursor/` (ver `ASSETS.md`).
- **Prioridad del clic:** si hay varias cosas agarrables bajo el mouse, gana la más cercana al cursor.
- **Empujón con peso:** al empujar algo, el juego se frena una fracción de segundo (0,06 s) para que el golpe se sienta.
- **Elegir nivel** (botón del menú): los 4 niveles con sus huesitos y mejores marcas. Cada nivel se desbloquea al terminar el anterior. Después de jugar uno, la historia sigue desde ahí.
- **Pantalla final de cada nivel:** huesitos (los nuevos titilan), tiempo, vueltas a banderitas y salvadas al límite (empujones con la tecla dorada), con "¡récord!" si mejoraste. Botones: **Siguiente**, **Repetir** y **Menú**.
- **Progreso guardado:** huesitos, niveles terminados, mejores marcas y el esquema de controles se guardan solos en `user://progreso.cfg`. En la web queda guardado en el navegador. Para empezar de cero, borrá ese archivo (en Windows está en `%APPDATA%\Godot\app_userdata\<nombre del proyecto>\`) o, en la web, los datos del sitio.
- **Pausa (Esc):** seguir, reiniciar el nivel, elegir nivel, menú principal, cambiar los controles (se aplica al reiniciar el nivel) y el volumen. Esc de nuevo, o un clic afuera del cuadro, sigue jugando.
- **Volumen:** música y efectos por separado, en el menú y en la pausa. Se guarda con el progreso.
- **R** reinicia el nivel, **Esc** pausa.

## Cómo está organizado

```
project.godot          configuración (resolución 640x360, web, etc.)
export_presets.cfg     preset "Web" ya configurado (sin hilos, para itch.io)
art/                   dibujos (PNG). Ver ASSETS.md
audio/                 sonidos y música. Ver audio/LEEME.txt
scenes/
  menu.tscn ending.tscn slides.tscn hud.tscn dog.tscn
  objects/             side_runner (bici, skate, carrito, perrero, perro bravo por los costados)
                       back_car (auto, pelota o carro que salen del fondo)
                       faller (piña, rama, maceta, balde que caen), pit (pozo de obra)
                       hail_zone (tramo con granizo), bone (huesito flotante), goal (meta)
                       playground (hamaca, sube y baja, calesita), searchlight (reflector),
                       van (camioneta de la perrera que persigue)
  levels/              level_1 (El parque) … level_4 (El barrio)
scripts/
  game_manager.gd      (autoload) orden de la partida (SEQUENCE), huesitos, reintentos, sonidos, teclas
  story.gd             TEXTOS DE LA HISTORIA (editalos acá)
  level.gd             conecta perrito + dios + HUD + cámara; huesitos y oscuridad del nivel
  dog.gd               el perrito: dormir, caminar, olfatear, asustarse, lastimarse
  god.gd               el jugador: teclado, mouse, poderes, recargas, cámara lenta salvadora
  threat.gd            base de todas las amenazas (las demás hacen "extends Threat")
  side_runner.gd back_car.gd faller.gd pit.gd hail_zone.gd bone.gd
  playground.gd searchlight.gd van.gd
  background.gd        fondos provisorios dibujados por código (parque, ciudad, perrera, barrio)
  hud.gd key_cap.gd slides.gd goal.gd menu.gd ending.gd
```

### La idea general (para el que codea)

- **El perrito** (`dog.gd`) tiene estados: `SLEEPING`, `WAKING`, `WALKING`, `STOPPED` (quieto), `DEAD`, `GOING_TO_SLEEP`, `ASLEEP_AT_GOAL`. Mientras camina suma `walk_speed` a su x. Cuando llega a la meta se duerme y el nivel termina.
- **Las amenazas** heredan de `Threat`. Cada una está "dormida" hasta que el perrito pasa por su `trigger_x`; ahí aparece. Tienen un `side` ("left", "right", "back", o "mouse" para las que se resuelven con el mouse) y responden:
  - `_dangerous_now()`: si en este momento lastima al perrito si lo toca.
  - `in_reach()`: si la Mano divina la alcanza.
  - `_on_pushed()`: qué pasa cuando el dios la empuja.
  Para inventar una amenaza nueva, copiá `side_runner.gd` o `back_car.gd` y cambiá esas funciones.
- **Congelar** llama a `set_frozen(true)` en todo lo que está en el grupo `hazards`. Mientras está congelada, una amenaza no se mueve ni lastima.
- **Los números para balancear** son variables `@export`: seleccioná el nodo y cambialos en el Inspector, sin tocar código. Los de los poderes (alcance, recargas, cuánto dura congelar) están en el nodo `God` de cada nivel. Los de cada amenaza (velocidad, en qué x aparece, cuánto tarda el auto del fondo) en cada amenaza.

- **Orden de la partida:** `SEQUENCE` en `game_manager.gd` lista slides y niveles en orden. La entrada `secret` solo se muestra con los 12 huesitos.
- **Huesitos:** son nodos `bone.tscn` dentro de `World`, con `index` (0, 1 o 2), `life` (cuánto duran) y `drift` (cómo se mueven). `level.gd` los cuenta (`bones`) y al terminar los guarda en `GameManager.bones`.
- **El perro bravo** hay que empujarlo dos veces (la primera solo retrocede).
- **Rebobinado de todo:** cada 2 frames `level.gd` guarda una "foto" de todo lo que está en el grupo `rewindable` (posición, visibilidad y las variables que cada script lista en `rewind_props`). Al morir las recorre al revés hasta la foto del último punto de control, borra lo que apareció después y sigue desde ahí. Si un script necesita arreglar algo al volver (por ejemplo, soltar lo que tenía agarrado), puede tener una función `after_rewind()`. Por eso las amenazas que salen de escena no se borran: llaman a `retire()` y se esconden. Si inventás algo nuevo que se mueve, sumalo al grupo `rewindable` y poné sus variables en `rewind_props`.
- **Niveles especiales:** en el nodo raíz del nivel, `dark` + `light_radius` (oscuridad y tamaño de la linterna), y `storm` (rayos y truenos).
- **Tiempos del rebobinado:** en el nodo raíz del nivel (`slowmo_time`, `rewind_time`).
- **Tests:** `tests/bot_niveles.gd` juega los niveles solo. Ver `tests/LEEME.md`.
- **Poderes por nivel:** en el nodo raíz de cada nivel, `powers` dice cuáles se pueden usar y `new_powers` cuáles se presentan en la tarjeta. Nombres: `left right back freeze` (teclado) y `hold catch bridge light pet cloud` (mouse). `dark` = nivel a oscuras, `random_sniff` = olfateo al azar.

### Cómo armar o editar un nivel

1. Duplicá `scenes/levels/level_1.tscn` (clic derecho > Duplicar) y agregalo a la lista `LEVELS` en `scripts/game_manager.gd`.
2. Dentro de `World`: `Start` es donde duerme el perrito al empezar y `Goal` es la meta (`style`: banco, caja, agujero o familia; `end_text` es el mensaje al llegar). El fondo se elige en `Background > scenery` y el largo en `length`.
3. Arrastrá amenazas de `scenes/objects/` adentro de `World`:
   - `side_runner.tscn`: elegí `from_right`, `speed` y `trigger_x` (dónde tiene que estar el perrito para que aparezca). Aparece fuera de la pantalla.
   - `back_car.tscn`: ponelo en la x donde cruza la vereda; `trigger_x` unos 90 px antes y `approach_time` para la velocidad. `kind`: auto, pelota o carro.
   - `faller.tscn`: solo `trigger_x`; cae donde va a estar el perrito. `kind`: pina, rama, maceta, balde.
   - `pit.tscn`: ponelo en la x del pozo; `trigger_x` unos 330 px antes (para que se vea venir).
   - `hail_zone.tscn`: `from_x` y `to_x` del tramo con granizo (posición y = 300).
   - `bone.tscn`: `trigger_x` donde aparece el huesito flotante (uno por nivel).
   - `playground.tscn`: ponelo en su x; `kind` (hamaca, subeybaja, calesita), `period` (segundos por ciclo; es solo el ritmo del movimiento: mientras se mueve, pega siempre) y `phase`.
   - `searchlight.tscn`: ponelo en su x; `sweep` (cuánto barre), `period` y `phase`.
   - `van.tscn`: `trigger_x` donde arranca la persecución; `chase_gain` es qué tan rápido se acerca; `crash_distance` y `hail_distance` cuánto retrocede con cada golpe. Conviene poner bicis o skates que vengan de la izquierda: son la munición contra la camioneta.
   - `checkpoint.tscn`: banderita de punto de control, en la x donde empieza una sección (2 por nivel está bien).
4. No hay tarjeta de controles: cada control se enseña solo la primera vez que hace falta.

### Cómo poner los dibujos

- **Perrito:** solo hay que copiar los PNG en `art/` con los nombres de `ASSETS.md` (por ejemplo `perro_caminar_01.png` a `perro_caminar_06.png`). El código los encuentra solo y arma la animación. Mientras falten, dormir y despertarse se simulan achatando el dibujo, con "zzz".
- **Amenazas y familia:** abrí su escena en `scenes/objects/`, agregale un hijo `Sprite2D` con el PNG, y la forma provisoria deja de dibujarse sola. En el auto del fondo, el Sprite2D se agranda solo a medida que se acerca.
- **Fondo:** hoy lo dibuja `background.gd`. Se reemplaza borrando ese script del nodo `Background` y poniendo adentro `Sprite2D` con los dibujos (idealmente dentro de nodos `Parallax2D`, así las casas de atrás se mueven más lento).

- **Slides:** ya están las 11 ilustraciones en `art/slides/` (jpg de 1920 x 1080, llenan la pantalla y el texto va abajo como subtítulo). Para cambiar una, reemplazá el archivo con el mismo nombre (`.png` o `.jpg`): `art/slides/intro_1.png` … `intro_4.png`, `after_level_1_1.png`, `after_level_2_1.png`, `after_level_3_1.png`, `ending_1.png` … `ending_3.png` y `secret_1.png`. Mientras falten, se ve un recuadro con la descripción de qué dibujar.
- **Tarjeta de controles:** si existe `art/ui/controles_nivel_1.png` (hasta `_4`), se muestra esa imagen en lugar de la tarjeta armada por código.

### Cómo poner los sonidos

Copiá los archivos a `audio/` con los nombres de `audio/LEEME.txt` (por ejemplo `whistle.ogg`). Suenan solos; si falta alguno, el juego sigue sin ese sonido.

## Exportar para web (itch.io)

1. En Godot: **Editor > Administrar plantillas de exportación > Descargar e instalar** (una sola vez).
2. **Proyecto > Exportar**, elegí el preset **Web** y **Exportar proyecto**, guardalo como `build/web/index.html`.
3. Comprimí el contenido de `build/web/` en un zip y subilo a itch.io como juego HTML (marcá "This file will be played in the browser"). Tamaño de la ventana: 1280 x 720, y marcá "Fullscreen button". El juego se adapta a cualquier forma de pantalla (16:9, ultrawide, 16:10, 4:3) y se dibuja a la resolución real del monitor: en pantallas más anchas o más altas se ve un poco más de escenario, sin bandas negras.

El preset ya tiene **Thread Support desactivado**, que es lo que hace falta para que ande en itch.io y Safari sin configurar nada raro. El juego es solo para PC (teclado y mouse).

Junto con este zip va también `perrito_web.zip`, una exportación ya hecha que se puede subir a itch.io (como página privada) para probar.
