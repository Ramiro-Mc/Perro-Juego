class_name Story
## Textos de las slides de historia. Editalos acá libremente.
## Cada slide tiene: "text" (lo que se lee) y "art" (descripción de la ilustración para el equipo de arte).
## Si existe res://art/slides/<grupo>_<número>.png (por ejemplo intro_1.png), se muestra esa imagen.
## Si no existe, se ve un recuadro con la descripción, para saber qué dibujar.
## Grupos: intro, after_level_1, after_level_2, after_level_3, ending, secret (solo con los 12 huesitos).

const SLIDES := {
	"intro": [
		{"text": "Desde allá arriba, un dios miraba la ciudad. Casi nunca intervenía. Casi.",
		 "art": "Nubes enormes; entre ellas, una mano gigante y luminosa apoyada como quien mira por una ventana."},
		{"text": "Ese día vio a un perrito ciego paseando con su familia por la vereda.",
		 "art": "La familia caminando; el perrito con los ojitos cerrados, la nariz para arriba, moviendo la cola."},
		{"text": "Un señor apurado, mirando el celular, no lo vio. La patada fue sin querer. Pero fue.",
		 "art": "Primer plano: el zapato, el perrito volando un poquito, el señor ni se da vuelta."},
		{"text": "El perrito salió corriendo, asustado, y se perdió. El dios se enojó con todos los humanos. Desde ahora, el perrito era asunto suyo.",
		 "art": "La mano luminosa se cierra en un puño; abajo, el perrito chiquito corriendo solo entre la gente."},
	],
	"after_level_1": [
		{"text": "Durmió bajo el banco hasta la noche. Cuando despertó, se venía una tormenta sobre la ciudad. Su casa quedaba del otro lado.",
		 "art": "El perrito saliendo del parque de noche; al fondo, edificios altos y un rayo entre las nubes."},
	],
	"after_level_2": [
		{"text": "Mientras dormía en una caja, una red lo levantó. Lo llevaron a la perrera.",
		 "art": "El perrero cargando la caja con una red; el perrito asomando la nariz, confundido."},
	],
	"after_level_3": [
		{"text": "Encontró un agujero en el alambrado y salió. Pero la camioneta de la perrera ya arrancaba para buscarlo.",
		 "art": "El perrito saliendo por el alambrado; atrás, la camioneta de la perrera con la sirena prendida."},
	],
	"ending": [
		{"text": "La puerta se abrió. Era su familia.",
		 "art": "La familia en la puerta de la casa, el nene corriendo con los brazos abiertos."},
		{"text": "Lo abrazaron, lo bañaron y le dieron doble comida. Se durmió en su almohadón de siempre.",
		 "art": "El perrito dormido en su almohadón, panza llena, con la familia mirando de cerca."},
		{"text": "El perrito nunca supo quién lo cuidó en el camino. Pero cada tanto mueve la cola mirando al cielo.",
		 "art": "El perrito en el patio mirando para arriba; en las nubes, la mano luminosa saluda."},
	],
	"secret": [
		{"text": "Esa noche, el dios bajó un ratito. Le dejó los doce huesitos en el patio y le rascó la panza. El perrito no lo vio. Pero lo supo.",
		 "art": "Patio de noche: la mano luminosa, chiquita, rascándole la panza al perrito panza arriba; doce huesitos alrededor."},
	],
}
