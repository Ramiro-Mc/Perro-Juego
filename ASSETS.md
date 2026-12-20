# Lista de assets para el arte

Todo en **PNG con fondo transparente**. La pantalla del juego es de 640 x 360, pero se ve a 1280 x 720 o más, así que conviene dibujar **al doble del tamaño en pantalla** (o más grande, se achica sin problema). Los tamaños de abajo son "tamaño en pantalla del juego aprox."; dibujen proporcional.

Perspectiva: todo de costado (como el perrito). El perrito camina sobre la vereda, a la altura y = 300 de la pantalla de 640 x 360.

## 1. El perrito (prioridad máxima)

Todos los frames de una misma animación: **mismo tamaño de lienzo** (unos 512 px de ancho, como `perro_quieto.png`), el perrito en el mismo lugar, las patas a la misma altura, **mirando a la derecha**. En pantalla mide unos 50 px de ancho: chequeen que se lea achicado.

| Archivo | Frames | Para qué | Prioridad |
|---|---|---|---|
| `perro_quieto.png` | 1 (ya está) | quieto | listo |
| `perro_caminar_01.png` … `_06.png` | 6 (mín. 4) | caminando | MVP |
| `perro_sentado_01.png` … | 1 a 2 | sentado esperando (↓ / S) | extra |
| `perro_dormido_01.png` … | 2 a 4 | durmiendo (loop, respira) | MVP |
| `perro_despertar_01.png` … | 4 a 8 | se despierta al empezar el nivel (se reproduce una vez) | MVP |
| `perro_dormirse_01.png` … | 4 a 8 | se acuesta a dormir al llegar a la meta (una vez) | MVP |
| `perro_uy_01.png` … | 1 a 2 | cuando se lastima (nubecita, nada explícito) | MVP |
| `perro_quieto_01.png` … | 2 a 4 | respirando quieto (reemplaza al de 1 frame) | extra |

Se ponen en `art/` con esos nombres y el juego los usa solo.

## 2. La familia

| Asset | Tamaño en pantalla | Notas | Prioridad |
|---|---|---|---|
| Hermanito | ~35 px de ancho | mismo estilo que el perrito, más chiquito; 1 frame quieto + 2 moviendo la cola | MVP |
| Mamá | ~50 px | igual | MVP |
| Papá | ~55 px | para el nivel 3 | extra |
| Escena de reencuentro | 1280 x 720 | ilustración final con toda la familia | extra |

## 3. Amenazas (de costado)

| Asset | Tamaño en pantalla | Frames / notas | Prioridad |
|---|---|---|---|
| Bici con ciclista distraído | ~40 x 50 px | mirando a la derecha (se espeja); 2 a 4 frames de pedaleo | MVP |
| Carrito de súper desbocado | ~40 x 40 px | 1 a 2 | MVP |
| Auto que sale del fondo | ~64 x 50 px | **de frente** (viene hacia la pantalla); se agranda solo | MVP |
| Skate, pelota, perro grande, etc. | ~40 px | ideas para más amenazas de costado | extra |
| "!" de aviso | 20 x 20 | opcional, hoy es un círculo con "!" | extra |

## 4. Escenarios

Fondo en capas, todo de costado, para que se mueva con la cámara (efecto parallax):

| Capa | Tamaño | Notas |
|---|---|---|
| Cielo | 640 x 360 | fijo |
| Edificios lejanos | tira de ~1280 x 250 que se pueda repetir | se mueve lento |
| Casas cercanas | piezas sueltas de ~120 x 150 (4 a 6 casas distintas, con puerta o garaje) | de acá salen los autos del fondo |
| Vereda y calle | tira de ~640 x 80 que se pueda repetir | el perrito camina en el borde de arriba de la vereda |
| Decoración | árbol, farol, banco, buzón, arbustos | para variar |

Para El parque: lo mismo con árboles, juegos, lago. Para el bosque (nivel 3): árboles, tormenta.

## 5. Slides de historia (9 ilustraciones)

1280 x 720 aprox., horizontales. Los textos están en `scripts/story.gd` y en cada recuadro del juego se ve qué dibujar.

| Archivo | Qué muestra |
|---|---|
| `art/slides/intro_1.png` | El perrito con los ojitos cerrados, oliendo una flor, con su familia atrás |
| `art/slides/intro_2.png` | Rayo en el cielo, el perrito corriendo asustado por la calle mojada |
| `art/slides/intro_3.png` | El perrito chiquito en una esquina enorme y vacía, de noche |
| `art/slides/intro_4.png` | Vista desde las nubes: una mano gigante y luminosa sobre la ciudad |
| `art/slides/after_level_1_1.png` | Los dos perritos durmiendo acurrucados, con un rayito de sol |
| `art/slides/after_level_1_2.png` | El perrito olfateando para arriba; al fondo, el parque |
| `art/slides/ending_1.png` | Mamá lamiéndole la cabeza al perrito dormido |
| `art/slides/ending_2.png` | Toda la familia caminando junta hacia casa |
| `art/slides/ending_3.png` | El perrito mirando al cielo moviendo la cola; la mano luminosa saluda |

## 6. Interfaz

| Asset | Tamaño | Prioridad |
|---|---|---|
| Logo / título del juego | ~400 x 120 px | MVP |
| Tarjeta de controles nivel 1 y 2 (opcional) | ~400 x 200 | `art/ui/controles_nivel_1.png`; si no está, se arma sola | extra |
| Fondo del menú | 1280 x 720 | MVP |
| Ícono de Fe (para la barra) | 16 x 16 | extra |
| Botón Congelar (relojito) | 32 x 32 | extra |
| Huesitos de puntaje | 24 x 24 | extra |
| Portada para itch.io | 630 x 500 | MVP (para la página de la jam) |

## 7. Sonido y música (para los músicos)

Formato `.ogg` (o `.wav`), nombres exactos en `audio/LEEME.txt`: música en loop, silbido, agarrar, congelar, sin fe, ladrido/quejido "uy", perrito contento, olfateo, bocina, maceta cayendo, maceta rompiéndose, gato bufando, punto de control.
