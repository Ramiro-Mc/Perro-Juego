class_name Story
## Textos de las slides de historia. Editalos acá libremente.
## Cada slide tiene: "text" (lo que se lee) y "art" (descripción de la ilustración para el equipo de arte).
## Si existe res://art/slides/<grupo>_<número>.png (por ejemplo intro_1.png), se muestra esa imagen.
## El juego está en inglés; al lado de cada "art" queda la descripción en español para los artistas.
## Si no existe, se ve un recuadro con la descripción, para saber qué dibujar.
## Grupos: intro, after_level_1, after_level_2, after_level_3, ending.
## very_hard y extreme reemplazan a la intro en esas dificultades: con "black" van en pantalla negra, sin dibujo.

const SLIDES := {
	"very_hard": [
		{"text": "Oh, so you want to risk Corki just to have some fun, huh... I see who you are.", "black": true},
		{"text": "You already know the story. Let's jump right into the game.", "black": true},
	],
	"extreme": [
		{"text": "You again????", "black": true},
		{"text": "Corki trusted you, you know...", "black": true},
	],
	"intro": [
		{"text": "In all your life as a god, you have only ever watched from afar, letting the lives of mortals unfold without stepping in.",
		 "art": "Huge clouds; among them, a giant glowing hand resting like someone looking out a window."},  # Nubes enormes; entre ellas, una mano gigante y luminosa apoyada como quien mira por una ventana.
		{"text": "Until one fateful day, while watching a family walk through the city, you grew fond of a little dog named Corki. You noticed that Corki couldn't see, and so he walked along without a care in the world.",
		 "art": "The family walking; the puppy with his eyes closed, nose up, wagging his tail."},  # La familia caminando; el perrito con los ojitos cerrados, la nariz para arriba, moviendo la cola.
		{"text": "Along the way, the family crossed paths with a man in a suit, distracted and talking on his phone. Not noticing Corki, he kicked him by accident. Frightened, Corki ran away.",
		 "art": "Close-up: the shoe, the puppy flying a little, the man doesn't even turn around."},  # Primer plano: el zapato, el perrito volando un poquito, el señor ni se da vuelta.
		{"text": "That day, you decided to take matters into your own hands. You couldn't let anything happen to that defenseless dog. You swore to protect Corki's journey.",
		 "art": "The glowing hand closes into a fist; below, the tiny puppy running alone among the crowd."},  # La mano luminosa se cierra en un puño; abajo, el perrito chiquito corriendo solo entre la gente.
	],
	"after_level_1": [
		{"text": "Corki found a place to sleep beside a park bench, and you decided to let him rest. But in the middle of the night, a storm woke him up. The journey must continue.",
		 "art": "The puppy leaving the park at night; in the background, tall buildings and lightning between the clouds."},  # El perrito saliendo del parque de noche; al fondo, edificios altos y un rayo entre las nubes.
	],
	"after_level_2": [
		{"text": "Corki finally found shelter inside a box and settled in for the night. But before dawn, workers from the dog pound woke him up and took him by force.",
		 "art": "The dog catcher carrying the box with a net; the puppy poking his nose out, confused."},  # El perrero cargando la caja con una red; el perrito asomando la nariz, confundido.
	],
	"after_level_3": [
		{"text": "You guided Corki to a hole in the fence, and he escaped the dog pound. He rested until sunrise, then went on his way... But the dog pound van is still on his trail.",
		 "art": "The puppy going through the fence; behind him, the dog pound van with its siren on."},  # El perrito saliendo por el alambrado; atrás, la camioneta de la perrera con la sirena prendida.
	],
	"ending": [
		{"text": "When the father left for work that morning, there was Corki!",
		 "art": "The family at the front door, the kid running with open arms."},  # La familia en la puerta de la casa, el nene corriendo con los brazos abiertos.
		{"text": "The relieved family hugged him, bathed him and gave him a double dinner. He fell asleep on his same old cushion.",
		 "art": "The puppy asleep on his cushion, belly full, with the family watching closely."},  # El perrito dormido en su almohadón, panza llena, con la familia mirando de cerca.
		{"text": "Corki never knew who looked after him along the way. But every now and then he wags his tail at the sky.",
		 "art": "The puppy in the yard looking up; in the clouds, the glowing hand waves."},  # El perrito en el patio mirando para arriba; en las nubes, la mano luminosa saluda.
	],
}
