class_name Story
## Textos de las slides de historia. Editalos acá libremente.
## Cada slide tiene: "text" (lo que se lee) y "art" (descripción de la ilustración para el equipo de arte).
## Si existe res://art/slides/<grupo>_<número>.png (por ejemplo intro_1.png), se muestra esa imagen.
## El juego está en inglés; al lado de cada "art" queda la descripción en español para los artistas.
## El dibujo ocupa toda la pantalla y el texto va encima, en un globo. Opcionales, para que no tape a nadie:
## "bubble": dónde va el globo: bottom (si no se pone nada), bottom_left, bottom_right, top, top_left o top_right.
## "width": ancho del globo (600 si no se pone nada; la pantalla mide 640). "zoom": agranda el dibujo (1.12 = 12 %)
## para que no se vea el borde de papel que traen algunos. "zoom_from": 1.0 recorta solo arriba y sube a los personajes.
## Si no existe, se ve un recuadro con la descripción, para saber qué dibujar.
## Grupos: intro, after_level_1, after_level_2, after_level_3, ending.
## very_hard y extreme reemplazan a la intro en esas dificultades, y very_hard_ending y extreme_ending a las slides del final:
## con "black" van en pantalla negra, sin dibujo.

const SLIDES := {
	"very_hard": [
		{"text": "Oh, so you want to risk Corki just to have some fun, huh... I see who you are.", "black": true},
		{"text": "You already know the story. Let's jump right into the game.", "black": true},
	],
	"extreme": [
		{"text": "You again????", "black": true},
		{"text": "Corki trusted you, you know...", "black": true},
	],
	"very_hard_ending": [
		{"text": "Fine. You got him home.", "black": true},
		{"text": "Maybe I was wrong about you.", "black": true},
	],
	"extreme_ending": [
		{"text": "Corki never doubted you for a second.", "black": true},
		{"text": "I did, though.", "black": true},
		{"text": "So, congrats! You are a real gamer.", "black": true},
	],
	"intro": [
		{"text": "In all your life as a god, you have only ever watched from afar, letting the lives of mortals unfold without stepping in.",
		 "art": "Huge clouds; among them, a giant glowing hand resting like someone looking out a window."},  # Nubes enormes; entre ellas, una mano gigante y luminosa apoyada como quien mira por una ventana.
		{"text": "Until one fateful day, while watching a family walk through the city, you grew fond of a little dog named Corki. You noticed that Corki couldn't see, and so he walked along without a care in the world.",
		 "bubble": "top_right", "width": 265.0, "art": "The family walking; the puppy with his eyes closed, nose up, wagging his tail."},  # La familia caminando; el perrito con los ojitos cerrados, la nariz para arriba, moviendo la cola.
		{"text": "Along the way, the family crossed paths with a man in a suit, distracted and talking on his phone. Not noticing Corki, he bumped him with his briefcase by accident. Frightened, Corki ran away.",
		 "art": "Close-up: the man's legs and his big briefcase hitting Corki, who runs off scared, leash loose."},  # Primer plano: las piernas del señor y su maletín grande, que le pega a Corki; él sale corriendo asustado, con la correa suelta.
		{"text": "That day, you decided to take matters into your own hands. You couldn't let anything happen to that defenseless dog. You swore to protect Corki's journey.",
		 "art": "Corki asleep in the dark city, lit from above by a beam of divine light."},  # Corki dormido en la ciudad a oscuras, iluminado desde arriba por un haz de luz divina.
	],
	"after_level_1": [
		{"text": "Corki found a place to sleep beside a park bench, and you decided to let him rest. But in the middle of the night, a storm woke him up. The journey must continue.",
		 "bubble": "top_left", "width": 400.0, "art": "The puppy leaving the park at night; in the background, tall buildings and lightning between the clouds."},  # El perrito saliendo del parque de noche; al fondo, edificios altos y un rayo entre las nubes.
	],
	"after_level_2": [
		{"text": "Corki finally found shelter inside a box and settled in for the night. But before dawn, workers from the dog pound woke him up and took him by force.",
		 "bubble": "top_left", "width": 485.0, "art": "The dog catcher carrying the box with a net; the puppy poking his nose out, confused."},  # El perrero cargando la caja con una red; el perrito asomando la nariz, confundido.
	],
	"after_level_3": [
		{"text": "You guided Corki to a hole in the fence, and he escaped the dog pound. He rested until sunrise, then went on his way... But the dog pound van is still on his trail.",
		 "bubble": "top_left", "width": 485.0, "art": "The puppy going through the fence; behind him, the dog pound van with its siren on."},  # El perrito saliendo por el alambrado; atrás, la camioneta de la perrera con la sirena prendida.
	],
	"ending": [
		{"text": "When the father left for work that morning, there was Corki!",
		 "bubble": "top_left", "width": 295.0, "art": "The family at the front door, the kid running with open arms."},  # La familia en la puerta de la casa, el nene corriendo con los brazos abiertos.
		{"text": "The relieved family hugged him, bathed him and gave him a double dinner. He fell asleep on his same old cushion.",
		 "art": "Close-up: Corki sound asleep in his soft bed, cheeks pink."},  # Primer plano: Corki bien dormido en su cama blandita, con los cachetes rosados.
		{"text": "Corki never knew who looked after him along the way. But every now and then he wags his tail at the sky.",
		 "bubble": "top_left", "width": 330.0, "art": "The puppy in the yard looking up; in the clouds, the glowing hand waves."},  # El perrito en el patio mirando para arriba; en las nubes, la mano luminosa saluda.
	],
}
