class_name Story
## Textos de las slides de historia. Editalos acá libremente.
## Cada slide tiene: "text" (lo que se lee) y "art" (descripción de la ilustración para el equipo de arte).
## Si existe res://art/slides/<grupo>_<número>.png (por ejemplo intro_1.png), se muestra esa imagen.
## Si no existe, se ve un recuadro con la descripción, para saber qué dibujar.

const SLIDES := {
	"intro": [
		{"text": "Había una vez un perrito que no podía ver. Pero olía todo, escuchaba todo y quería a todos.",
		 "art": "El perrito con los ojitos cerrados, oliendo una flor, con su familia atrás."},
		{"text": "Una noche hubo una tormenta. Un trueno lo asustó tanto que salió corriendo sin mirar... bueno, sin poder mirar.",
		 "art": "Rayo en el cielo, el perrito corriendo asustado por la calle mojada."},
		{"text": "Cuando por fin paró, estaba solo. Su familia se había quedado muy, muy lejos.",
		 "art": "El perrito chiquito en una esquina enorme y vacía, de noche."},
		{"text": "Pero alguien lo estaba mirando desde arriba. Alguien con mucho poder. Vos.",
		 "art": "Vista desde las nubes: una mano gigante y luminosa sobre la ciudad."},
	],
	"after_level_1": [
		{"text": "Con su hermanito al lado, durmió tranquilo por primera vez desde la tormenta.",
		 "art": "Los dos perritos durmiendo acurrucados en la vereda, con un rayito de sol."},
		{"text": "A la mañana, el viento trajo un olor conocido: mamá estaba en el parque.",
		 "art": "El perrito con la nariz para arriba, olfateando; al fondo, los árboles del parque."},
	],
	"ending": [
		{"text": "Mamá lo encontró dormido, como si nada hubiera pasado.",
		 "art": "Mamá lamiéndole la cabeza al perrito dormido."},
		{"text": "El perrito nunca supo quién lo cuidó en el camino.",
		 "art": "Toda la familia caminando junta, de espaldas, hacia casa."},
		{"text": "Pero cada tanto, cuando algo casi le pasa, mueve la cola mirando al cielo.",
		 "art": "El perrito mirando para arriba, moviendo la cola; en las nubes, la mano luminosa saluda."},
	],
}
