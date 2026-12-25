class_name Story
## Textos de las slides de historia. Editalos acá libremente.
## Cada slide tiene: "text" (lo que se lee) y "art" (descripción de la ilustración para el equipo de arte).
## Si existe res://art/slides/<grupo>_<número>.png (por ejemplo intro_1.png), se muestra esa imagen.
## El juego está en inglés; al lado de cada "art" queda la descripción en español para los artistas.
## Si no existe, se ve un recuadro con la descripción, para saber qué dibujar.
## Grupos: intro, after_level_1, after_level_2, after_level_3, ending, secret (solo con los 12 huesitos).

const SLIDES := {
	"intro": [
		{"text": "Far above, a god watched over the city. He almost never stepped in. Almost.",
		 "art": "Huge clouds; among them, a giant glowing hand resting like someone looking out a window."},  # Nubes enormes; entre ellas, una mano gigante y luminosa apoyada como quien mira por una ventana.
		{"text": "That day he saw a blind puppy out for a walk with his family.",
		 "art": "The family walking; the puppy with his eyes closed, nose up, wagging his tail."},  # La familia caminando; el perrito con los ojitos cerrados, la nariz para arriba, moviendo la cola.
		{"text": "A man in a hurry, eyes on his phone, didn't see him. The kick was an accident. But it was a kick.",
		 "art": "Close-up: the shoe, the puppy flying a little, the man doesn't even turn around."},  # Primer plano: el zapato, el perrito volando un poquito, el señor ni se da vuelta.
		{"text": "The puppy ran off, scared, and got lost. The god was furious with every human. From now on, the puppy was his business.",
		 "art": "The glowing hand closes into a fist; below, the tiny puppy running alone among the crowd."},  # La mano luminosa se cierra en un puño; abajo, el perrito chiquito corriendo solo entre la gente.
	],
	"after_level_1": [
		{"text": "He slept under the bench until nightfall. When he woke up, a storm was closing in on the city. Home was on the other side.",
		 "art": "The puppy leaving the park at night; in the background, tall buildings and lightning between the clouds."},  # El perrito saliendo del parque de noche; al fondo, edificios altos y un rayo entre las nubes.
	],
	"after_level_2": [
		{"text": "While he slept in a box, a net scooped him up. They took him to the dog pound.",
		 "art": "The dog catcher carrying the box with a net; the puppy poking his nose out, confused."},  # El perrero cargando la caja con una red; el perrito asomando la nariz, confundido.
	],
	"after_level_3": [
		{"text": "He found a hole in the fence and got out. But the dog pound van was already on its way to get him.",
		 "art": "The puppy going through the fence; behind him, the dog pound van with its siren on."},  # El perrito saliendo por el alambrado; atrás, la camioneta de la perrera con la sirena prendida.
	],
	"ending": [
		{"text": "The door opened. It was his family.",
		 "art": "The family at the front door, the kid running with open arms."},  # La familia en la puerta de la casa, el nene corriendo con los brazos abiertos.
		{"text": "They hugged him, bathed him and gave him a double dinner. He fell asleep on his same old cushion.",
		 "art": "The puppy asleep on his cushion, belly full, with the family watching closely."},  # El perrito dormido en su almohadón, panza llena, con la familia mirando de cerca.
		{"text": "The puppy never knew who looked after him along the way. But every now and then he wags his tail at the sky.",
		 "art": "The puppy in the yard looking up; in the clouds, the glowing hand waves."},  # El perrito en el patio mirando para arriba; en las nubes, la mano luminosa saluda.
	],
	"secret": [
		{"text": "That night, the god came down for a little while. He left the twelve bones in the yard and scratched the puppy's belly. The puppy didn't see him. But he knew.",
		 "art": "The yard at night: the glowing hand, tiny, scratching the belly of the puppy lying on his back; twelve bones around."},  # Patio de noche: la mano luminosa, chiquita, rascándole la panza al perrito panza arriba; doce huesitos alrededor.
	],
}
