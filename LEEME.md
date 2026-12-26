# Perrito Ciego: prototipo (BOB Game Jam 2026)

Prototipo jugable en **Godot 4.8** (GDScript, renderer Compatibility, listo para web, solo PC). Ventana de **1920 x 1080**: el juego se arma sobre una grilla de 640 x 360 que se agranda 3 veces, y se dibuja a la resolución completa (el arte se ve nítido).
Versión 12: juego de costado a **dos manos** (teclado + mouse), 4 niveles con una regla especial cada uno (la plaza, la tormenta a oscuras, los reflectores, la persecución con granizo), slides de historia y huesitos. Los controles se enseñan solos la primera vez que hacen falta, y hay **3 esquemas de controles** para elegir en el menú. Cada nivel está dividido en **secciones por puntos de control** (banderitas): al lastimarse, el tiempo vuelve hasta la última banderita y se sigue desde ahí. El perrito ya usa el dibujo del equipo; el resto son formas provisorias.

## Cómo abrirlo

1. Bajá Godot 4.8 (versión estándar, **no** la .NET) de https://godotengine.org/download
2. Descomprimí este zip en una carpeta.
3. Abrí Godot, tocá **Importar**, elegí el archivo `project.godot` de esa carpeta y dale a **Importar y editar**.
4. Apretá **F5** (o el botón ▶ arriba a la derecha) para jugar.

La primera vez tarda unos segundos porque importa las imágenes.

## Cómo se juega

**Controles:** teclado + mouse a la vez. El teclado resuelve lo que llega por los costados o desde el fondo, y el mouse lo que está en la escena o cae de arriba. El Lento usa las dos manos: se tira con la E y se apunta con el mouse.

**Tutorial (botón "Controles"):** un parquecito de más o menos un minuto, sin poder perder y sin guardar progreso, con un cartel por control: Empuje, Muro, Lento, frenar, atrapar, huesitos y acariciar. El perrito espera en cada cartel hasta que sale. Esc sale. Se ofrece una sola vez al tocar "Jugar" (para que se ofrezca de nuevo, borrar `tutorial_ofrecido` de `progreso.cfg`). Lo practicado no se vuelve a enseñar en cámara lenta en los niveles hasta que se cierra el juego. Está en `scenes/tutorial.tscn`, `scripts/tutorial.gd` (las estaciones y sus textos, en `STATIONS`) y `scripts/tutorial_sign.gd` (los carteles).

**Aprender jugando:** no hay tarjeta de controles. La primera vez que aparece algo que se resuelve con un control que todavía no usaste, el tiempo se pone muy lento y aparece la tecla (o el mouse) con un textito. Sigue lento hasta que lo usás. La linterna es la excepción: al empezar la ciudad sale un texto chico arriba en el medio, sin frenar el tiempo, y se va cuando aparece la primera amenaza (`LIGHT_TEXT` en `level.gd`). Lo aprendido no se vuelve a explicar en esa partida. Si se entra directo a un nivel más avanzado (Elegir nivel, o correr la escena con F6), lo de los niveles anteriores se da por sabido y solo se enseña lo nuevo de ese nivel; qué presenta cada uno está en `TEACHES`, en `scripts/game_manager.gd`.

- Vista de costado. El perrito es ciego: arranca durmiendo, se despierta y camina solo hacia la derecha. La cámara lo sigue. Al llegar al lugar seguro del nivel se vuelve a dormir.
- **Mano izquierda (teclado):**
  - **A / ←** es izquierda, **D / →** derecha y **W / ↑** el fondo. No hay que elegir poder: cambia según cómo se aprieta. Arriba a la izquierda están los íconos de los poderes con su recarga.
  - Los poderes **se desbloquean de a uno**, con un cartel que frena el juego hasta que hacés su gesto: Empuje al empezar el parque, Muro en el último tramo del parque y Lento al empezar la perrera.
  - **Dos toques (AA, WW, DD) · Empuje:** saca lo **liviano** de ese lado (bicis, skates, pelotas, perreros, perros de las jaulas). Lo pesado no se mueve ("¡pesado! Mantené D"). Solo alcanza lo que está dentro del **círculo**. Si empuja algo, la recarga vuelve al instante; si erra (al vacío o contra algo pesado), tarda 0,8 segundos en volver. Durante una enseñanza errar no la gasta. Para volver a la regla anterior (la gasta el que pega): `push_refund = false` en `god.gd`.
  - **Mantener A, W o D · Muro:** una pared de ese lado durante 3,5 segundos (con W, un techito detrás del perrito). Lo que choca rebota, **también lo pesado** (carritos, perros bravos, guardias, autos y carros del fondo), y la camioneta choca, retrocede un poco y no pasa mientras dura. Recarga de 5 segundos.
  - **E · Lento:** todo lo que viene de un lado va al 30% durante 4 segundos. El lado se elige con el **mouse**: el cursor a la izquierda o a la derecha del perrito, o arriba de él para el fondo. Unas flechitas celestes al lado del perrito muestran hacia dónde va a salir. Si de ese lado no viene nada, no se gasta. No saca nada: mantiene a raya a un pesado mientras se recarga el Muro. Recarga de 8 segundos.
  - Los tiempos del doble toque (0,35 s) y de mantener (0,25 s) están en `scripts/direction_keys.gd`.
  - Sobre cada amenaza se ve cómo apretar (la tecla dos veces, o la tecla con una barra que se llena), y se pone dorada en el último instante.
  - **R:** vuelve al último punto de control en cualquier momento (cuenta como una vuelta a banderita).
- **Mano derecha (mouse):**
  - **Frenar juegos** (nivel 1): clic sostenido sobre la hamaca, el subibaja o la calesita. Funciona a cuerda: cada segundo que lo sostenés son 2,5 segundos quieto después de soltarlo (máximo 6). El reloj de arriba muestra cuánto queda.
  - **Palomas** (todos los niveles): se espantan pasando el mouse rápido por encima. Si no, el perrito se frena a olerlas.
  - **Faroles** (nivel 2): un clic los prende 6 segundos; después se apagan, se recargan 1,8 segundos y se pueden volver a prender las veces que haga falta. La lucecita del foco avisa: verde = listo, roja con anillo = recargando. Sirven para ver mejor; si están apagados no pasa nada.
  - **Reflectores** (nivel 3): un clic los tapa 3 segundos. Hay más de uno a la vez.
  - **Paraguas** (nivel 4): mientras graniza aparece uno; se arrastra al perrito, aguanta 3 golpes y se rompe. Al rato aparece otro.
  - **Tirar cosas**: lo que cae se puede tirar contra una amenaza (también las pesadas y la camioneta). El tiro se acomoda solo hacia la amenaza de ese lado.
  - **Atrapar** (nivel 1): las piñas, ramas, macetas y baldes avisan con una sombra que crece. Clic sostenido sobre el objeto y arrastralo lejos del perrito: cuando ya está lejos se suelta solo y sale volando (así la mano queda libre enseguida). Si lo soltás cerca del perrito, vuelve a caer.
  - **Puentes** (nivel 2): en los pozos de obra, mantené el clic en un borde y soltá en el otro para tender una tabla. La enseñanza marca los dos bordes y muestra una mano haciendo el gesto.
  - **Linterna** (nivel 2): la ciudad está a oscuras; el cursor ilumina un círculo y, alrededor, un aro más tenue. El perrito no tiene luz propia: el círculo fino que marca el alcance de los poderes muestra dónde está.
  - **Acariciar** (nivel 2): cuando cae un trueno (es lo único que lo asusta), el perrito se da media vuelta, se aleja un poco hacia atrás y se queda agachado tapándose los ojos hasta que lo acaricies (o hasta 6 segundos). La primera vez que pasa, un cartelito explica por qué, y el nivel 2 lo avisa al empezar. Pasale el mouse por encima de un lado al otro para calmarlo.
  - **Granizo** (nivel 4): las piedras caen lento en toda la pantalla, cada una con su sombra en el piso. Hacé clic en las que le van a pegar al perrito para deshacerlas; las demás dejalas pasar.
- **La regla especial de cada nivel:**
  1. **El parque: la plaza.** Hamacas, sube y baja y calesita se mueven con ritmo fijo y no se pueden empujar. Una franja en el piso se pone roja donde golpean. Agarralos con el mouse (clic sostenido) para frenarlos mientras pasa el perrito. Cada uno pide algo distinto: la primera hamaca sola para aprender, **dos sube y baja seguidos** (soltar uno y agarrar el otro), la **calesita con envión** (si la soltás enseguida sale más rápido y abre los brazos un rato), una **hamaca con una bici que llega de atrás** mientras la frenás y un **sube y baja rápido** al final.
  2. **La ciudad: noche de tormenta.** Todo oscuro, con una linterna chiquita (las teclas de las amenazas, los faroles y las palomas se ven solo donde hay luz: linterna, farol o rayo; los carteles de enseñanza, la tecla para acariciar y la de los huesitos se ven siempre). Los truenos (iluminan toda la pantalla un instante y asustan al perrito) y los relámpagos (solo iluminan) caen siempre en el mismo lugar: están puestos a mano. Llueve todo el tiempo (solo se ve, no afecta el juego).
  3. **La perrera: reflectores.** Varios seguidos, cada uno con su ritmo; la luz barre el piso. Las luces van lento, pero si tocan al perrito (cualquier parte de la luz sobre cualquier parte del perro), el tiempo se frena un instante, aparece **"¡TE VIERON!"** sobre la lámpara con líneas a los dos bordes, suena la alarma y **salta de todo**: un perrero por cada lado, un perro que se escapa de las jaulas del fondo y, un toque después, un perro bravo de frente (la primera vez un cartelito lo explica). No perdés directamente, pero es difícil zafar. Con `catch_on_sight = true` en el reflector, en cambio, lo atrapan al toque (vuelve a la banderita). Tapá un reflector con el mouse (uno por vez): aunque esté tapado se ve el contorno de adónde apunta.
  4. **El barrio: persecución.** La camioneta de la perrera lo sigue desde la izquierda; si la trompa lo toca, lo atrapa. **No se puede empujar:** hay que tirarle encima lo que cae del cielo, que es lo que la manda lejos. En algunos tramos acelera, justo cuando hay algo para tirarle; el golpe corta la acelerada. El Muro y el Lento solo dan tiempo (el Lento la deja a la par del perrito) y el granizo no le hace nada. Si todavía no cayó nada para tirarle, se queda pisándole los talones sin atraparlo. Cuando el perrito se para a oler, ella sigue avanzando: si son las palomas (que se podían espantar) y está cerca, lo atrapa. De vez en cuando abre la puerta y suelta un perro bravo que corre más rápido que ella; se saca con el Muro o tirándole algo, y al rebotar pasa por detrás de la camioneta sin chocarla. Al volver a una banderita arranca siempre lejos. De la izquierda no viene nada más que ella y sus perros. Además graniza, cada tramo más fuerte que el anterior. Mientras graniza no caen macetas ni aparecen huesitos: van antes o después de cada tramo.
- **Olfateo al azar:** cada tanto el perrito se frena a oler algo ("snif?" avisa medio segundo antes). Cambia los tiempos y hay que adaptarse.
- **Cámara lenta salvadora:** como mucho cada 20 segundos, si algo está por lastimarlo y todavía se puede evitar, el tiempo se frena un instante y la tecla se ve más grande.
- Cuando hay que reaccionar, aparece la **tecla (o el mouse) en pantalla** sobre la amenaza. La tecla se pone **dorada** en el último instante (empujar "al límite" no asusta al perrito). Al lado va una flechita con la dirección del empujón (y la flecha del teclado, que también sirve). La primera vez de cada poder, el tutorial (celeste) muestra la tecla apretándose sola. El nivel 1 presenta los poderes de a uno: izquierda, derecha, fondo, frenar juego, atrapar.
- **Texto del inicio:** la primera vez que se juega cada nivel en la partida, aparece un cuadro de papel con el número, el nombre y una frase de contexto (`intro_text`, en el Inspector), y el nivel no empieza hasta que aprietan una tecla o hacen clic. Al revivir o reiniciar no vuelve a aparecer ni hay espera ("Jugar" en el menú empieza una partida nueva y los muestra otra vez).
- **Lo que sale del fondo** (autos, pelotas, perros de las jaulas) aparece ya en línea con el lugar donde va a estar el perrito y viene derecho; si algo cambia (un susto, el Lento), dobla de a poco y llega en diagonal, y fija el rumbo poco antes de cruzar (`aim_until`, `aim_speed` y `aim_turn` en `back_car.gd`).
- Si algo lo alcanza: **cámara lenta** y **rebobinado**: el perrito, las amenazas, lo que cayó y el granizo vuelven **hasta el último punto de control** y se sigue jugando desde ahí. La barra de abajo muestra el avance y las banderitas (doradas = ya pasadas). La banderita se activa siempre al pasarla. Al volver a ella se despeja lo que el perrito tenía encima: se van las amenazas cercanas y el granizo que caía, los reflectores que lo estaban por ver arrancan tapados y la camioneta empieza lejos (función `clear_for_retry()` de cada una).
- **Huesitos (3 por nivel, 12 en total):** en cada nivel aparecen 3 huesitos flotando. Hay que agarrarlos con el mouse y arrastrarlos hasta el perrito antes de que desaparezcan. Cada uno es más difícil que el anterior: dura menos y se va moviendo. Arriba a la derecha se ven los de esta partida: en sombra los que faltan, y a color cuando llegan al perrito. **Riesgo:** si se lastima antes de la próxima banderita, el huesito vuelve a su lugar. Lo que ganás al terminar el nivel queda ganado: no hace falta sacar los 3 en la misma pasada. Con los 12 de una misma dificultad se abre **Límite**.
- **Cursor:** cambia según lo que hace la mano: mano abierta, mano cerrada mientras agarrás algo, acariciar sobre el perrito asustado, palma sobre un reflector, tabla cerca del borde de un pozo, y con granizo la nube es el cursor, salvo encima de algo que se agarra (mano), del borde de un pozo (tabla) o de Corki asustado (acariciar); si hay una piedra bajo el mouse vuelve la nube, porque el clic la rompe. En los menús, una mano apunta con el dedo sobre lo que se puede elegir (`_add_menu_hand` en `game_manager.gd`; vale sola para cualquier botón nuevo). Los dibujos están en `art/cursor/` (ver `ASSETS.md`).
- **Prioridad del clic:** si hay varias cosas agarrables bajo el mouse, gana la más cercana al cursor.
- **Empujón con peso:** al empujar algo, el juego se frena una fracción de segundo (0,06 s) para que el golpe se sienta.
- **Dificultades** (nota del menú): Normal, **Muy difícil** (se abre al terminar los 4 niveles) y **Límite** (se abre con los 12 huesitos en una misma dificultad). Cada una guarda sus huesitos, niveles y marcas. Los niveles están en `scenes/levels/` (Normal), `scenes/levels/muy_dificil/` y `scenes/levels/limite/`: **un cambio en un nivel hay que repetirlo en las tres**. Al empezar una partida, Muy difícil y Límite muestran dos mensajes en pantalla negra en lugar de la intro (`very_hard` y `extreme` en `story.gd`) y no muestran las slides entre niveles; al terminar, otros mensajes en pantalla negra (`very_hard_ending` y `extreme_ending`) reemplazan a las slides del final. Cada dificultad con los 4 niveles terminados lleva un **huesito dorado** en esta pantalla y en el cartel de Elegir nivel (`difficulty_finished` en `game_manager.gd`; sale del progreso guardado, así que vale también para las partidas de antes).
- **Créditos** (cartelito del menú): una fila por persona, con lo que hizo y botones a sus redes. **Para poner las redes:** en `scenes/menu.tscn`, elegí la fila de la persona dentro de `Diorama/CreditosPanel` y pegá sus links en `Links`, en el Inspector (uno por renglón). El nombre del botón sale solo de la dirección. Para Discord se pone `discord:usuario`: el botón muestra el usuario y lo copia. Se cierran con "Back", con Esc o con un clic afuera.
- **Acariciar al perrito del menú:** con el mouse encima aparece la mano y le salen corazones. Si la caricia dura 10 segundos seguidos (una pausa de más de 0,8 s reinicia la cuenta), se ve un video sorpresa con la música en pausa; se cierra solo, con un clic o con Esc. El tiempo y el video se cambian en el Inspector, en el nodo `Diorama/Perro` de `scenes/menu.tscn`; con `Video` vacío no aparece nada. El video tiene que ser `.ogv` (Ogg Theora).
- **Huesito del menú:** un huesito chico que asoma atrás del tronco del árbol de la izquierda (en la escena va antes de `Arbol1`, así queda tapado). Con un clic muestra otro video, en el mismo cuadro que el de las caricias. Solo con el mouse: las flechas del teclado no pasan por ahí. El video se cambia en el Inspector, en el nodo `Diorama/Huesito` de `scenes/menu.tscn`; con `Video` vacío no aparece nada.
- **Elegir nivel** (botón del menú): los 4 niveles con sus huesitos y mejores marcas. Cada nivel se desbloquea al terminar el anterior. El cartel de arriba a la derecha (dificultad y huesitos) es un botón: cada clic pasa a la siguiente dificultad abierta. Después de jugar uno, la historia sigue desde ahí.
- **Pantalla final de cada nivel:** la cámara se acerca al perrito mientras se acuesta y lo deja en la mitad izquierda; el menú entra en la mitad derecha con huesitos (los nuevos titilan), tiempo, vueltas a banderitas y salvadas al límite (empujones con la tecla dorada), con "¡récord!" si mejoraste. Todo aparece de a uno: se llenan los huesitos y cada número cuenta hasta su valor; un clic o una tecla lo completa de golpe, y los botones están como maderas lisas hasta el final, cuando aparece su palabra y empiezan a andar (el ritmo se cambia en las constantes de `level_end.gd`). Botones: **Siguiente**, **Repetir** y **Menú**.
- **Progreso guardado:** huesitos, niveles terminados, mejores marcas y el esquema de controles se guardan solos en `user://progreso.cfg`. En la web queda guardado en el navegador. Para empezar de cero, borrá ese archivo (en Windows está en `%APPDATA%\Godot\app_userdata\<nombre del proyecto>\`) o, en la web, los datos del sitio.
- **Pausa (Esc o P):** seguir, reiniciar el nivel, elegir nivel, menú principal, cambiar los controles (se aplica al reiniciar el nivel) y el volumen. La misma tecla de nuevo, o un clic afuera del cuadro, sigue jugando.
- **Música:** un tema por lugar (menú, slides de la historia, cada nivel), en loop. Se pone solo copiando el archivo en `audio/` como `musica_<lugar>.ogg`; los lugares sin tema quedan en silencio. Al ganar un nivel suena `musica_victoria.ogg` una sola vez.
- **Sonido de fondo:** `ambiente_<lugar>.ogg`, en loop y por debajo de la música; cuando termina la de ganar, sube. Los volúmenes de música, fondo y efectos están arriba de todo en `scripts/game_manager.gd` (`MUSIC_DB`, `AMBIENCE_DB`, `SOUND_DB`).
- **Volumen:** música y efectos por separado, en el menú y en la pausa. Se guarda con el progreso. Los efectos arrancan en 40 % (`SFX_VOLUME_DEFAULT` en `scripts/game_manager.gd`).
- **Esc o P** pausa (desde ahí se reinicia el nivel). La P sirve en todos los lugares donde sirve Esc. En la web, a pantalla completa, el navegador usa Esc para salir de ahí y no se puede evitar: el juego se pausa solo en ese momento, y con la P se pausa sin salir.

## Cómo está organizado

```
project.godot          configuración (resolución 640x360, web, etc.)
export_presets.cfg     preset "Web" ya configurado (sin hilos, para itch.io)
art/                   dibujos (PNG). Ver ASSETS.md
audio/                 sonidos y música. Ver audio/LEEME.txt
fonts/                 Shantell Sans SemiBold, la letra de todo el juego (licencia OFL, se puede incluir)
theme/interfaz.tres    aspecto de botones y barras. Tamaños y colores de texto: scripts/tipo.gd
scenes/
  menu.tscn ending.tscn slides.tscn hud.tscn dog.tscn
  objects/             side_runner (bici, skate, carrito, perrero, perro bravo por los costados)
                       back_car (auto, pelota o carro que salen del fondo)
                       faller (piña, rama, maceta, balde que caen), pit (pozo de obra)
                       hail_zone (tramo con granizo), bone (huesito flotante), goal (meta)
                       playground (hamaca, sube y baja, calesita), searchlight (reflector),
                       van (camioneta de la perrera que persigue), van_surge (tramo donde acelera),
                       van_dog (perro que suelta la camioneta)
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
  credits.gd credit_row.gd   los créditos del menú y cada fila con sus redes
  menu_dog.gd menu_bone.gd video_panel.gd   las caricias al perrito y el huesito del menú, y el cuadro de sus videos
```

### La idea general (para el que codea)

- **El perrito** (`dog.gd`) tiene estados: `SLEEPING`, `WAKING`, `WALKING`, `STOPPED` (quieto), `DEAD`, `GOING_TO_SLEEP`, `ASLEEP_AT_GOAL`. Mientras camina suma `walk_speed` a su x. Cuando llega a la meta se duerme y el nivel termina.
- **Las amenazas** heredan de `Threat`. Cada una está "dormida" hasta que el perrito está a `trigger_lead` píxeles de su lugar en el nivel; ahí aparece. Tienen un `side` ("left", "right", "back", o "mouse" para las que se resuelven con el mouse) y responden:
  - `_dangerous_now()`: si en este momento lastima al perrito si lo toca.
  - `in_reach()`: si la Mano divina la alcanza.
  - `_on_pushed()`: qué pasa cuando el dios la empuja.
  Para inventar una amenaza nueva, copiá `side_runner.gd` o `back_car.gd` y cambiá esas funciones.
- **Poderes del teclado:** `god.gd` (`use_power`). El Muro le pregunta a cada amenaza `hits_wall()` y la hace rebotar con `wall_hit()`. Lento le pone `slow` (0,3) a las amenazas de ese lado, y cada amenaza mueve su tiempo con eso. Cada amenaza dice qué poder le sirve con `needed_power()` (`heavy = true` pide Muro).
- **Los números para balancear** son variables `@export`: seleccioná el nodo y cambialos en el Inspector, sin tocar código. Los de los poderes (alcance, recargas, cuánto duran el Muro y Lento) están en el nodo `God` de cada nivel. Los de cada amenaza (velocidad, en qué x aparece, cuánto tarda el auto del fondo) en cada amenaza.

- **Orden de la partida:** `SEQUENCE` en `game_manager.gd` lista slides y niveles en orden.
- **Huesitos:** son nodos `bone.tscn` dentro de `World`, con `index` (0, 1 o 2), `life` (cuánto duran) y `drift` (cómo se mueven). `level.gd` los cuenta (`bones`) y al terminar los guarda en `GameManager.bones`.
- **El perro bravo** hay que empujarlo dos veces (la primera solo retrocede).
- **Rebobinado de todo:** cada 2 frames `level.gd` guarda una "foto" de todo lo que está en el grupo `rewindable` (posición, visibilidad y las variables que cada script lista en `rewind_props`). Al morir las recorre al revés hasta la foto del último punto de control, borra lo que apareció después y sigue desde ahí. Si un script necesita arreglar algo al volver (por ejemplo, soltar lo que tenía agarrado), puede tener una función `after_rewind()`. Por eso las amenazas que salen de escena no se borran: llaman a `retire()` y se esconden. Si inventás algo nuevo que se mueve, sumalo al grupo `rewindable` y poné sus variables en `rewind_props`.
- **Niveles especiales:** en el nodo raíz del nivel, `dark` + `light_radius` (oscuridad y tamaño de la linterna), `halo_radius` y `halo_light` (hasta dónde llega el aro tenue y cuánto alumbra), `dog_light` (luz propia del perrito: 0 = nada, 0.6 = como antes), y `storm` (lluvia; cuánta y qué tan visible, en las constantes de `scripts/rain.gd`).
- **Tiempos del rebobinado:** en el nodo raíz del nivel (`slowmo_time`, `rewind_time`).
- **Poderes por nivel:** en el nodo raíz de cada nivel, `powers` dice cuáles se pueden usar y `new_powers` cuáles se presentan en la tarjeta. Nombres: `left right back freeze` (teclado) y `hold catch bridge light pet cloud` (mouse). `dark` = nivel a oscuras, `random_sniff` = olfateo al azar.

### Cómo ubicar los truenos

- En el editor, dentro de `World`, los **Trueno_...** (rayo amarillo con una línea hasta el piso) asustan al perrito cuando llega a esa línea. El rayo se ve 0,7 segundos antes. Los **Relampago_...** (celestes) solo iluminan.
- **Para timearlo:** arrastralo hacia los costados. El perrito camina 45 píxeles por segundo: 45 píxeles a la derecha = un segundo más tarde. La altura no importa.
- **Para agregar otro:** seleccionalo, Ctrl+D y arrastralo. En `Scares`, en el Inspector, se elige si asusta.
- Al asustarse retrocede 54 píxeles y queda quieto hasta que lo acarician (o 6 segundos): conviene un tramo donde no venga nada encima. Todos los truenos asustan, aunque estén cerca. Para que se pueda acariciar, el nivel tiene que tener `pet` en `powers`.

### Cómo armar o editar un nivel

1. Duplicá `scenes/levels/level_1.tscn` (clic derecho > Duplicar) y agregalo a la lista `LEVELS` en `scripts/game_manager.gd`.
2. Dentro de `World`: `Start` es donde duerme el perrito al empezar y `Goal` es la meta (`style`: banco, caja, agujero o familia, que es la casa: ahí Corki gana en `sleep_offset`, sube el escalón y se duerme en la puerta; `end_text` es el mensaje al llegar). La meta se dibuja siempre detrás de las amenazas, esté donde esté en la lista de nodos. El fondo se elige en `Background > scenery` y el largo en `length`.
3. Arrastrá amenazas de `scenes/objects/` adentro de `World`. **La posición manda:** si movés una cosa en el editor, cambia dónde y cuándo aparece. `trigger_lead` es cuántos píxeles antes de llegar ahí el perrito la hace aparecer; al mover la cosa se mueve todo junto. La altura solo importa en los huesitos (las de costado y las que caen están a distinta altura para que se puedan elegir con el mouse). El número del nombre es la x que tenía al ponerle el nombre: no se actualiza solo.
   - `side_runner.tscn`: ponelo más o menos donde querés que se cruce con el perrito; elegí `from_right` y `speed`. Aparece fuera de la pantalla. Si cambiás la velocidad, el cruce se corre: el `trigger_lead` justo es 45 x `spawn_distance` / (`speed` + 45) si viene de la derecha, o / (`speed` - 45) si viene de la izquierda.
   - En los niveles oscuros (la ciudad) todas las amenazas se acercan más despacio: `dark_threat_speed`, en el nodo raíz del nivel (0.8; con 1 van como en los demás). Ajusta solo la velocidad y el `trigger_lead` al empezar, así que en el editor los valores se ponen como siempre y el cruce no se corre.
   - `back_car.tscn`: ponelo en la x donde cruza la vereda; `trigger_lead`, unos 90 px o más, y `approach_time` para la velocidad. `kind`: auto, pelota o carro.
   - `faller.tscn`: ponelo donde querés que caiga; `trigger_lead` es 45 x `fall_time`. Si el perrito se frena, cae donde él va a estar. Siempre entra desde arriba de la pantalla y tarda `fall_time` en llegar al piso. `kind`: pina, rama, maceta, balde.
   - `pit.tscn`: ponelo en la x del pozo; `trigger_lead` unos 330 px (para que se vea venir). Si Corki se cae, se achica, gira y desaparece en el agujero (`fall_into` en `dog.gd`; `FALL_TIME`, `FALL_SPIN`).
   - `hail_zone.tscn`: ponelo donde empieza el granizo; `width` es el largo del tramo.
   - `bone.tscn`: ponelo donde querés que aparezca flotando (la altura también cuenta). Son 3 por nivel.
   - `playground.tscn`: ponelo en su x (`trigger_lead` unos 420 px, para que ya se mueva al entrar en pantalla); `kind` (hamaca, subeybaja, calesita), `period` (segundos por ciclo; es solo el ritmo del movimiento: mientras se mueve, pega siempre) y `phase`.
   - `searchlight.tscn`: ponelo en su x; `sweep` (cuánto barre), `period` y `phase`.
   - `van.tscn`: ponelo donde está el perrito cuando arranca la persecución; `chase_gain` es qué tan rápido se acerca; `crash_distance` (lo que le tirás) y `wall_distance` (Muro), cuánto retrocede con cada golpe; `max_distance`, lo más lejos que puede quedar; `retry_distance`, a qué distancia arranca al volver a una banderita; `art_size`, el tamaño del dibujo. La munición es lo que cae (`faller`): si desde el último golpe no cayó nada, la camioneta se queda a `wait_distance` y no lo atrapa; después de que cae algo, sí.
   - `van_surge.tscn` (`Acelera_x`, franja naranja en el editor): tramo donde la camioneta acelera. Arrastralo para cambiar dónde empieza y Ctrl+D agrega otro; `length` es el largo y `speed` cuánto más rápido que el perrito va ahí (afuera usa `chase_gain`). Conviene que empiece cuando ya se ve caer algo, unos 100 px antes de la x de la maceta. En cada tramo gana `length` x `speed` / 45 píxeles: con más de 200 lo alcanza aunque arranque lejos.
   - `van_dog.tscn` (`Suelta_perro_x`): la camioneta suelta un perro cuando el perrito llega a esa x: la puerta se abre unos 43 px (1 s) antes y el perro sale por ahí. Arrastralo para cambiar dónde y Ctrl+D agrega otro. `speed` es lo más rápido que corre y `min_warning`, los segundos que hay como mínimo para sacarlo. Pide el Muro (recarga de 5 s = 225 px): conviene que no haya otra cosa pesada en los 80 px anteriores ni en los 300 siguientes.
   - `checkpoint.tscn`: banderita de punto de control, en la x donde empieza una sección (2 por nivel está bien).
4. No hace falta tarjeta de controles: cada control se enseña solo la primera vez que hace falta.
5. **Para probar sin jugar todo el nivel:** al correr desde Godot (F5 o F6) hay botones abajo a la izquierda, y teclas: **0** va al principio y **1, 2, 3...** a cada banderita. Saltar vuelve a cargar el nivel: guardá la escena (Ctrl+S) y saltá, sin cerrar el juego, para ver el cambio. Terminar un nivel después de saltar a una banderita no guarda nada. Al correr la escena de un nivel sola (F6), el juego reconoce qué nivel y dificultad es, y el progreso se guarda ahí. En el juego exportado no aparece. Está en `scripts/debug_checkpoints.gd`.

### Cómo poner los dibujos

- **Perrito:** solo hay que copiar los PNG en `art/` con los nombres de `ASSETS.md` (por ejemplo `perro_caminar_01.png` a `perro_caminar_06.png`). El código los encuentra solo y arma la animación. Mientras falten, dormir y despertarse se simulan achatando el dibujo, con "zzz".
- **Amenazas y familia:** abrí su escena en `scenes/objects/`, agregale un hijo `Sprite2D` con el PNG, y la forma provisoria deja de dibujarse sola. En el auto del fondo, el Sprite2D se agranda solo a medida que se acerca.
- **Fondo:** hoy lo dibuja `background.gd`. Se reemplaza borrando ese script del nodo `Background` y poniendo adentro `Sprite2D` con los dibujos (idealmente dentro de nodos `Parallax2D`, así las casas de atrás se mueven más lento).

- **Slides:** hay 9 ilustraciones en `art/slides/`; la última del final (`ending_3`) va con solo el texto en negro hasta que esté el dibujo: al ponerlo, sacale `"black": true` en `story.gd` (jpg de 1920 x 1080, ocupan toda la pantalla, con el texto encima en un globo semitransparente; dónde va el globo, su ancho y el zoom se eligen por slide en `story.gd`, y la transparencia es `BUBBLE_COLOR` en `slides.gd`). El texto se escribe de a poco: la velocidad y las pausas están arriba de todo en `slides.gd` (`LETTERS_PER_SECOND`). Para cambiar una, reemplazá el archivo con el mismo nombre (`.png` o `.jpg`): `art/slides/intro_1.png` … `intro_4.png`, `after_level_1_1.png`, `after_level_2_1.png`, `after_level_3_1.png`, `ending_1.png` … `ending_3.png`. (`secret_1.jpg` quedó del final secreto, que se sacó: no se usa.) Mientras falten, se ve un recuadro con la descripción de qué dibujar.
- **Tarjeta de controles:** si existe `art/ui/controles_nivel_1.png` (hasta `_4`), se muestra esa imagen en lugar de la tarjeta armada por código.

### Cómo poner los sonidos

Copiá los archivos a `audio/` con los nombres de `audio/LEEME.txt` (por ejemplo `whistle.ogg`). Suenan solos; si falta alguno, el juego sigue sin ese sonido.

## Exportar para web (itch.io)

1. En Godot: **Editor > Administrar plantillas de exportación > Descargar e instalar** (una sola vez).
2. **Proyecto > Exportar**, elegí el preset **Web** y **Exportar proyecto**, guardalo como `build/web/index.html`.
3. Comprimí el contenido de `build/web/` en un zip y subilo a itch.io como juego HTML (marcá "This file will be played in the browser"). Tamaño de la ventana: 1280 x 720, y marcá "Fullscreen button". El juego se adapta a cualquier forma de pantalla (16:9, ultrawide, 16:10, 4:3) y se dibuja a la resolución real del monitor: en pantallas más anchas o más altas se ve un poco más de escenario, sin bandas negras.

El preset ya tiene **Thread Support desactivado**, que es lo que hace falta para que ande en itch.io y Safari sin configurar nada raro. El juego es solo para PC (teclado y mouse).

Junto con este zip va también `perrito_web.zip`, una exportación ya hecha que se puede subir a itch.io (como página privada) para probar.
