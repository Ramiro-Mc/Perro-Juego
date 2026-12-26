# Lista de assets para el arte

Todo en **PNG con fondo transparente**. El juego se ve a **1920 x 1080** (por dentro usa una grilla de 640 x 360 agrandada 3 veces). Los tamaños de abajo son en esa grilla de 640 x 360: **multiplíquenlos por 3** para saber cuánto ocupan en pantalla a 1080p, y dibujen a ese tamaño o más grande (se achica sin problema). El perrito, por ejemplo, ocupa unos 200 x 161 px a 1080p (400 x 322 en 4K).

Perspectiva: todo de costado (como el perrito). El perrito camina sobre la vereda, a la altura y = 300 de la pantalla de 640 x 360.

## 1. El perrito (prioridad máxima)

Todos los frames de una misma animación: **mismo tamaño de lienzo** (unos 512 px de ancho, como `perro_quieto.png`), el perrito en el mismo lugar, las patas a la misma altura, **mirando a la derecha**. El lienzo es de 512 x 412 px. En pantalla a 1080p mide unos 200 px de ancho (el 39%): chequeen que se lea achicado, y que las líneas importantes tengan 5 px o más en el lienzo.

| Archivo | Frames | Para qué | Prioridad |
|---|---|---|---|
| `perro_quieto.png` | 1 (ya está) | quieto | listo |
| `perro_caminar_01.png` … `_08.png` | 8 (ya están) | caminando, a 6 dibujos por segundo | listo |
| `perro_sentado_01.png` … | 1 a 2 | sentado esperando (hoy no se usa: ya no se frena al perrito) | extra |
| `perro_dormido_01.png` … | 1 (ya está) | durmiendo; también en el menú. Si se suma `_02`…, se anima solo | listo |
| `perro_despertar_01.png` … | 9 (ya están) | se levanta y se estira al empezar el nivel (una vez). Lienzo de 512 x 532: el de siempre con 60 px más arriba y abajo, porque la cola y las patas se salen. Cuánto dura cada uno: `WAKE_UNITS` en `dog.gd` | listo |
| `perro_dormirse_01.png` … | 8 (ya están) | se acuesta a dormir al llegar a la meta (una vez). Lienzo de 512 x 532, como el de despertar. Cuánto dura cada uno: `FALL_ASLEEP_UNITS` en `dog.gd` | listo |
| `perro_uy_01.png` … | 1 a 2 | cuando se lastima (nubecita, nada explícito) | MVP |
| `perro_olfatear_01.png` | 1 (ya está) | se frena a olfatear; si se suman `_02`, `_03`…, se anima solo | listo |
| `perro_asustado_01.png` … `_03.png` | 3 (ya están; el 2 es igual al 1, como en el original) | se agacha una sola vez después de un susto, a 12 dibujos por segundo (`scared_fps` en `dog.gd`), y se queda en el último tapándose los ojos | listo |
| `perro_media_vuelta_01.png` … `_04.png` | 4 (ya están) | se da media vuelta al asustarse (una vez, en `scared_turn_time`). Lienzo de 512 x 532, como el de despertar. Después camina hacia atrás con `perro_caminar` espejado | listo |
| `perro_volver_01.png` | 1 (ya está) | vuelve a mirar hacia adelante al calmarse, después de `perro_media_vuelta_04` (`turn_back_time`). Mismo lienzo | listo |
| `perro_quieto_01.png` … | 2 a 4 | respirando quieto (reemplaza al de 1 frame) | extra |

Se ponen en `art/` con esos nombres y el juego los usa solo.

## 2. Metas y familia

| Asset | Tamaño en pantalla | Notas | Prioridad |
|---|---|---|---|
| Banco de plaza (meta nivel 1) | ~80 x 50 px | el perrito duerme abajo | MVP |
| Caja de cartón (meta nivel 2) | ~64 x 40 px | | MVP |
| Agujero en el alambrado (meta nivel 3) | ~120 x 120 px | | MVP |
| Casa con escalón en la puerta (meta nivel 4) | ~294 x 299 px | `casa.png` mide 619 x 630 y se ve algo borrosa de cerca: ideal 1300 px de ancho o más, misma forma (si no, ajustar `HOUSE_SCALE` en `goal.gd`) | MVP |
| Familia saludando (pantalla final) | ~65 x 80 px por persona, 3,6 veces más grande en el final | mamá, papá y el nene (2 frames cada uno) | MVP |

## 3. Amenazas (de costado)

| Asset | Tamaño en pantalla | Frames / notas | Prioridad |
|---|---|---|---|
| Bici: `art/objetos/bici_1.png` … `_3` | ~86 x 54 px | mirando a la derecha (se espeja); 3 frames, a 6 por segundo | listo |
| Patineta: `patineta_1.png` … `_4` | ~61 x 13 px | sola, sin skater; 4 frames | listo |
| Carrito de súper desbocado | ~66 x 61 px | 1 a 2 | MVP |
| Perrero con red (nivel 3) | ~40 x 60 px | 2 a 4 | MVP |
| Perro bravo (nivel 3 y 4): `perro_bravo_1.png` … `_8` | ~68 x 44 px | corriendo, mirando a la derecha; 8 frames | listo |
| Auto que sale del fondo | ~64 x 50 px | **de frente**; se agranda solo | MVP |
| Pelota (parque) | ~30 px | de frente | MVP |
| Perro que se escapa de una jaula del fondo (perrera): `perro_jaula_1.png` … `_6` | ~20 x 40 px | **de frente**, corriendo 6 frames; jaula abierta aparte (~32 x 22) | listo |
| **Lo pesado lleva amarillo** (carrito, contenedor, perro bravo y guardia; el juego dice "Yellow means heavy!") | | lo liviano no tiene que llevar amarillo; el guardia ya tiene su versión con amarillo | |
| Guardia de ronda con linterna (perrera) | ~40 x 60 px | caminando 2 a 4 frames; la luz de la linterna la dibuja el juego | MVP |
| Cosas que caen: piña, rama, maceta, balde | ~16 a 24 px | 1 frame + pedacitos rotos | MVP |
| Pozo de obra con conos y tabla | ~60 x 30 px | tabla aparte (para el puente) | MVP |
| Granizo y nube divina | piedras ~6 px, nube ~85 x 30 px | | extra |
| Huesito dorado | ~24 x 12 px | flotando + brillo | MVP |
| Hamaca, sube y baja, calesita (parque) | ~80 x 100 px | piezas que se mueven por separado: asiento, tabla, brazos | MVP |
| Farol de la calle (ciudad) | ~20 x 182 px | apagado y prendido; la luz la dibuja el juego | MVP |
| Palomas (todos los niveles) | ~25 x 20 px cada una, van de a 4 | paradas 2 frames, volando 2 frames | MVP |
| Paraguas (barrio): `art/objetos/paraguas_1.png` a `_3.png` | 294 x 226 px, la tela arriba y el mango al centro | 3 estados (listo) | MVP |
| Reflector con poste (perrera) | ~30 x 130 px | la luz la dibuja el juego | MVP |
| Mano divina tapando el reflector | ~40 x 30 px | | extra |
| Camioneta de la perrera (barrio): `camioneta_1.png` … `_4` (puerta cerrada) y `camioneta_abierta_1.png` … `_4` (cuando suelta un perro) | ~100 x 50 px (se ve a 1,8 veces) | de costado, mirando a la derecha; cuadros completos de Santiago, a tamaño original | listo |

## 4. Escenarios (fondos en capas, de costado, para parallax)

| Nivel | Qué tiene |
|---|---|
| 1. El parque | cielo celeste, lomas, árboles, camino de tierra, pasto |
| 2. La ciudad | DE NOCHE con tormenta: edificios con algunas ventanas prendidas, vereda mojada (casi todo queda a oscuras; se ve entero solo cuando cae un rayo) |
| 3. La perrera | jaulas con barrotes, piso de cemento, poca luz |
| 4. El barrio | atardecer, casas bajas con techo, arbustos, vereda y calle |

Tiras de ~1280 x 250 que se puedan repetir para lo lejano y piezas sueltas (~120 x 150) para lo cercano. El perrito camina en el borde de arriba de la vereda (y = 300).

## 5. Slides de historia (12 ilustraciones)

1280 x 720 aprox., horizontales. Los textos están en `scripts/story.gd` y en cada recuadro del juego se ve qué dibujar.

| Archivo | Qué muestra |
|---|---|
| `art/slides/intro_1.png` | Nubes enormes; una mano gigante y luminosa mirando la ciudad |
| `art/slides/intro_2.png` | La familia paseando; el perrito con los ojitos cerrados moviendo la cola |
| `art/slides/intro_3.png` | El señor con el celular; la patada sin querer |
| `art/slides/intro_4.png` | La mano se cierra en un puño; abajo el perrito corre solo |
| `art/slides/after_level_1_1.png` | El perrito sale del parque hacia la ciudad |
| `art/slides/after_level_2_1.png` | El perrero levanta la caja con la red |
| `art/slides/after_level_3_1.png` | El perrito sale por el alambrado; olor a casa a lo lejos |
| `art/slides/ending_1.png` | La familia en la puerta, el nene corriendo a abrazarlo |
| `art/slides/ending_2.png` | El perrito dormido en su almohadón, panza llena |
| `art/slides/ending_3.png` | El perrito mirando al cielo; la mano luminosa saluda |

## 6. Interfaz

| Asset | Tamaño | Prioridad |
|---|---|---|
| Logo / título del juego | ~400 x 120 px | MVP |
| Fondo del menú | 1280 x 720 | MVP |
| `video/corgi_sorpresa.ogv` | 480 x 848 | video sorpresa del menú (de Instagram, @OMD_.M._; no es del equipo) |
| `video/corgi_corky.ogv` | 854 x 480 | video del huesito del menú (Corki de League of Legends y un corgi, con la marca "NamiSempai"; no es del equipo) |
| Íconos de los poderes: `art/ui/poderes/empuje.png`, `muro.png`, `lento.png` | 256 x 256 (se ven a unos 114 px a 1080p). La teclita y el borde dorado los pone el juego | MVP |
| Copo de nieve de los juegos de la plaza frenados: `art/objetos/copo.png` | 256 x 256, redondo (se ve a unos 90 px) | listo |
| Teclas A, W, D y E: `art/ui/teclas/tecla_a.png`… | 256 x 224 | listo |
| Avisos: `art/ui/avisos/` (`exclamacion`, `flecha_amarilla` de lo que viene de afuera, `linea_roja` y `flecha_roja` del reflector que te vio, `flechas_lento`, `zeta` de dormido) | 128 a 224 px de alto. Las flechas roja y amarilla apuntan a la izquierda; las celestes, a la derecha | listo |
| Nube: `art/objetos/nube.png` (el cursor con granizo y la nubecita del "ouch!") | 367 x 224 | listo |
| Ícono de huesito para el HUD | 24 x 12 | extra |
| Portada para itch.io | 630 x 500 | MVP |
| Cursores de la mano divina | 48 x 48 (PNG transparente) | MVP |

**Cursores** (`art/cursor/`; se reemplazan copiando encima). Todas las manos son de Santiago (26/12); `tabla` sigue siendo la de antes:
- `mano.png`: mano abierta, el cursor normal en todo el juego, también en los menús (la flecha del sistema no se ve nunca). La pantalla de carga web lleva una copia adentro (`web/pantalla_de_carga.html`).
- `agarrar.png`: mano cerrada, mientras tenés algo agarrado (un juego de la plaza, algo que cae, un huesito).
- `acariciar.png`: mano acariciando, encima del perrito asustado.
- `tapar.png`: mano con estrella, encima de un reflector (88 x 88, para que la mano mida lo mismo que en los otros). El mismo dibujo, más grande, queda puesto mientras el reflector está tapado: `art/objetos/reflector_tapado.png` (288 x 288).
- `tabla.png`: una tabla, cerca del borde de un pozo y mientras tendés el puente.
- `apuntar.png`: mano apuntando con el dedo, en los menús, encima de lo que se puede elegir. La punta del dedo está en el píxel (7, 10), que es donde hace clic (`MENU_HAND_HOTSPOT` en `game_manager.gd`).
- Con granizo el cursor es la nube (`art/objetos/nube.png`), y cambia a la mano o la tabla encima de lo que se agarra o de un pozo.

## 7. Sonido y música (para los músicos)

Formato `.ogg` (o `.wav`), nombres exactos en `audio/LEEME.txt`. Lo ideal: una música por nivel (o una sola en loop) y los efectos de esa lista.
