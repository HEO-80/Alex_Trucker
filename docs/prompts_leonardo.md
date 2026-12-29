# Prompts para Leonardo: menú, introducción y pantalla 1

## Antes de empezar

Las tres imágenes de referencia de Héctor mandan sobre cualquier descripción. Se guardan así:

- Ficha de Alex: `arte_original/01_alex_ficha.jpg`
- Ficha del jefe: `arte_original/02_jefe_ficha.jpg`
- Pantalla del nivel 1: `docs/referencia_nivel1.jpg`

De las fichas salen los retratos de los diálogos (las tres caras de cada uno) y las figuras de la introducción. No hay que generarlos.

En Leonardo:

1. Imágenes 03 y 04_05: usa la referencia que indica cada una.
2. Imágenes 06 a 08 y 13 a 17: sube `referencia_nivel1.jpg` como referencia de estilo.
3. Guarda cada imagen en `E:\Proyectos\Games\Alex_Trucker\arte_original\` con el nombre indicado.

Negative prompt para todas, si el modelo lo permite:

```
text, letters, numbers, watermark, logo, user interface, buttons, blurry, photorealistic, 3d render, cropped, extra limbs
```

## Alex empujando la traspaleta

Cada postura se hace en una imagen aparte, siempre a partir de la primera de su vista. Orden del paseo de lado: 1, 2, 3, 4 y vuelta a empezar.

### 03_alex_lado_1.png

Ya está hecha.

### Las posturas 2, 3 y 4 juntas (horizontal, 16:9)

Prueba primero esta: `03_alex_lado_234.png`. Referencia: `03_alex_lado_1.png`. Si falla una postura, repite solo esa con su prompt individual.

```
Same character, same face, same clothes, same colors and same pixel art style as the reference image. Exactly 3 full body figures in one row, all in side view facing right, same size, identical head, body and arms. ONLY the legs change, and the legs are DIFFERENT in each figure. "Striped leg" means the leg closest to the viewer, with the reflective stripe.
LEFT figure: legs close together. Striped leg lifted in the air, knee strongly bent, foot next to the other knee. Far leg straight and vertical, foot flat on the ground.
CENTER figure: legs wide apart. Striped leg stretched FORWARD to the right, heel on the ground, toes up. Far leg stretched BACK to the left, heel raised, toes on the ground.
RIGHT figure: legs close together. Striped leg straight and vertical, foot flat on the ground. Far leg lifted behind it, knee strongly bent, foot in the air.
Wide empty space between figures, no objects, no text, no shadows, solid flat bright green background.
```

### 03_alex_lado_2.png (cuadrada, 1:1)

Referencia: `03_alex_lado_1.png`

```
Same character, same face, same clothes, same colors, same size, same pixel art style and same position in the frame as the reference image. Change ONLY the legs. Head, body and arms stay exactly the same, side view facing right. Passing pose of a walk: the leg closest to the viewer, the one with the reflective stripe, is lifted off the ground and swinging forward, knee strongly bent, foot in the air next to the other knee. The far leg is straight and vertical under the body, foot flat on the ground, carrying all the weight. The legs are close together, not spread apart. Solid flat green background, single character, no objects.
```

### 03_alex_lado_3.png (cuadrada, 1:1)

Referencia: `03_alex_lado_1.png`

```
Same character, same face, same clothes, same colors, same size, same pixel art style and same position in the frame as the reference image. Change ONLY the legs. Head, body and arms stay exactly the same, side view facing right. Opposite step of a walk: the leg closest to the viewer, the one with the reflective stripe, is now stretched FORWARD to the right, heel touching the ground, toes up. The far leg is now stretched BACK to the left, partly hidden behind, heel raised, only the toes touching the ground. The legs are swapped compared with the reference image. Solid flat green background, single character, no objects.
```

### 03_alex_lado_4.png (cuadrada, 1:1)

Referencia: `03_alex_lado_1.png`

```
Same character, same face, same clothes, same colors, same size, same pixel art style and same position in the frame as the reference image. Change ONLY the legs. Head, body and arms stay exactly the same, side view facing right. Passing pose of a walk: the leg closest to the viewer, the one with the reflective stripe, is straight and vertical under the body, foot flat on the ground, carrying all the weight. The far leg is lifted off the ground behind it and swinging forward, knee strongly bent, foot in the air, partly hidden by the near leg. The legs are close together, not spread apart. Solid flat green background, single character, no objects.
```

## Objetos (tres imágenes, todo junto)

Referencia de estilo en todas: `docs/referencia_nivel1.jpg`. Si un objeto sale mal, se rehace solo ese.

### 06_carga.png (horizontal, 16:9)

```
Game sprite sheet, detailed 16-bit pixel art, dark outlines, soft cel shading, same style and same high top-down three-quarter camera angle as the reference image. Exactly 8 separate objects in a grid of 4 columns and 2 rows, one object centered in each cell, all at the same scale, wide empty space between them, nothing touching.
TOP ROW, left to right:
1) small red electric pallet truck, side view, black handle on the left, two long low empty forks pointing RIGHT.
2) the same red pallet truck seen from BEHIND, handle closest to the camera, empty forks pointing UP, away from the camera.
3) the same red pallet truck seen from the FRONT, empty forks pointing DOWN, towards the camera, handle at the back.
4) broken wooden pallet with crushed, open and spilled cardboard boxes.
BOTTOM ROW, left to right, all pallets with the same width:
5) wooden pallet with a low neat cube of brown cardboard boxes, two boxes high.
6) wooden pallet with a very tall, slightly crooked tower of light cardboard boxes, four boxes high.
7) wooden pallet with a heavy grey load wrapped in plastic and tied with thick black straps.
8) empty wooden pallet.
No people, no text, no numbers, no grid lines, no shadows on the background, solid flat bright green background.
```

### 07_camion_almacen.png (horizontal, 16:9)

```
Game sprite sheet, detailed 16-bit pixel art, dark outlines, soft cel shading, same style and same high top-down three-quarter camera angle as the reference image. Exactly 10 separate objects, wide empty space between them, nothing touching.
LEFT HALF, one single big object: white box truck seen from BEHIND, both rear doors wide open to the sides, cargo area completely EMPTY, cargo floor fully visible from above and divided into a clear grid of 3 columns and 4 rows of square metal tiles, red tail lights, red and white striped bumper, blank license plate.
RIGHT HALF, 9 small objects in a grid of 3 columns and 3 rows, one centered in each cell:
Top row: 1) patch of cracked raised concrete, a floor bump; 2) deep dark hole in a concrete floor with broken edges; 3) orange and white traffic cone.
Middle row: 4) one closed cardboard box; 5) pile of three closed cardboard boxes; 6) open cardboard box with crumpled paper around it.
Bottom row: 7) stack of five empty wooden pallets; 8) grey plastic pallet, empty; 9) metal shelf with tools and paint cans.
CAMERA, very important: straight frontal view from slightly above. The front edge of every object is perfectly HORIZONTAL, parallel to the bottom of the image. NOT isometric, NOT diagonal, no corner pointing at the viewer.
No people, no text, no numbers, no grid lines, no shadows on the background, solid flat bright green background.
```

### 08_palets_cajas_toro.png (horizontal, 16:9)

De `06_carga.png` solo se usan las tres traspaletas: los palets salieron en diagonal. Referencia: `docs/referencia_nivel1.jpg`.

```
Game sprite sheet, detailed 16-bit pixel art, dark outlines, soft cel shading, same style and same camera as the reference image. Exactly 9 separate objects in a grid of 3 columns and 3 rows, one centered in each cell, wide empty space between them, nothing touching.
CAMERA, very important: straight frontal view from slightly above, like the pallets at the bottom of the reference image. The front edge of every pallet and box is perfectly HORIZONTAL, parallel to the bottom of the image. You see only the front face and the top face. NOT isometric, NOT diagonal, NOT rotated, no corner pointing at the viewer.
TOP ROW, empty pallets, all exactly the same width and shape:
1) wooden pallet in good condition; 2) grey plastic pallet; 3) broken wooden pallet with snapped planks.
MIDDLE ROW, cargo WITHOUT any pallet under it:
4) one single closed cardboard box, clean, perfect rectangular shape so copies can be stacked; 5) the same cardboard box crushed and torn open; 6) one heavy grey load wrapped in plastic and tied with black straps, as wide as a pallet.
BOTTOM ROW, the same red and black warehouse forklift truck three times, with roof cage, vertical mast and two long forks, seat EMPTY, no driver, forks empty:
7) side view, forks pointing RIGHT; 8) seen from BEHIND, forks pointing UP, away from the camera; 9) seen from the FRONT, forks pointing DOWN, towards the camera.
No people, no text, no numbers, no grid lines, no shadows on the background, solid flat bright green background.
```

## Fondos

### 10_fondo_muelle.png (horizontal, 16:9)

```
Detailed 16-bit pixel art game background, dark outlines, soft cel shading, high top-down three-quarter view like a classic 16-bit RPG. Interior of a warehouse loading dock. Top quarter: white brick wall with a blue lower stripe, steel columns, hanging lamps, tool cabinet, fire extinguishers, two loading bays with yellow and black striped edges at the left and right, and an empty open dock door in the center. The rest: large clean empty grey concrete floor with yellow painted lines. No truck, no pallets, no loose boxes, no holes, no people, no text, no signs.
```

### 11_fondo_intro.png (horizontal, 16:9)

```
Detailed 16-bit pixel art background for a 2D game cutscene, dark outlines, soft cel shading, eye level view. Outside yard of a logistics warehouse in the morning, loading dock doors, a white box truck parked in the distance, blue sky with a few clouds. Empty concrete floor across the lower third for characters to stand on. No people, no text, no signs.
```

### 12_fondo_menu.png (horizontal, 16:9)

Referencia de estilo: `10_fondo_muelle.png`.

```
Detailed 16-bit pixel art background for a video game title screen, dark outlines, soft cel shading, same art style and colors as the reference image, but eye level view from OUTSIDE the building. Truck depot at sunrise: a long warehouse with white brick walls, a blue lower stripe and closed loading dock doors across the middle distance, yellow bollards, a lamp post, warm orange and pink sky with a few clouds. The upper half is open sky, empty, for the title. The lower third is flat empty concrete with yellow painted lines, for placing a truck on it. No trucks, no vehicles, no people, no text, no signs, no buttons.
```

### 13_menu_piezas.png (horizontal, 16:9)

Referencia de estilo: `docs/referencia_nivel1.jpg`.

```
Game sprite sheet for a title screen, detailed 16-bit pixel art, dark outlines, soft cel shading, same art style as the reference image. Exactly 5 separate elements, wide empty space between them, nothing touching.
TOP, centered, very large: game logo with the exact text "ALEX TRUCKER" in two lines, "ALEX" above and "TRUCKER" below. Thick chunky pixel letters, "ALEX" in red and "TRUCKER" in yellow, white inner highlight, thick dark navy outline.
BOTTOM LEFT, large: white box truck, side view facing right, eye level, red and white striped bumper, driver cabin empty, no text on it.
BOTTOM RIGHT, three rectangular buttons in a vertical column, all exactly the same size and shape, same style as the panels in the reference image: dark navy blue plate, light grey blue border, cut corners.
Button 1 with the exact text "JUGAR" in white pixel letters.
Button 2 with the exact text "SALIR" in white pixel letters.
Button 3 completely blank, without text.
Only those texts, spelled exactly like that, nothing else written. No people, no shadows on the background, solid flat bright green background.
```

## Alex de espaldas y de frente (una imagen)

### 04_05_alex_arriba_abajo.png (horizontal, 16:9)

Referencia: `01_alex_ficha.jpg`. Sustituye a las cuatro imágenes sueltas 04 y 05. El otro paso se saca reflejando la figura.

```
Same character as the reference image, detailed 16-bit pixel art, dark outlines, soft cel shading. Exactly 4 full body figures in one row, all the same size, slightly high camera angle, both arms stretched forward at waist height with hands closed, as if pushing a handle. Red cap, yellow t-shirt, black vest, black trousers with yellow reflective side stripes, brown work boots.
FIGURE 1, seen from BEHIND, we see his back and the back of the cap, NOT his face: middle of a big step, left leg forward and right leg back with the heel raised, showing the sole of the boot.
FIGURE 2, seen from BEHIND, NOT his face: standing, both legs straight and close together, both feet flat on the ground.
FIGURE 3, seen from the FRONT, we see his face: middle of a big step, left leg forward with the heel on the ground, right leg back with the knee bent.
FIGURE 4, seen from the FRONT: standing, both legs straight and close together, both feet flat on the ground.
Wide empty space between figures, no objects, no text, no shadows, solid flat bright green background.
```

## Carretera

Referencia de estilo en todas: `docs/referencia_nivel1.jpg`.

### 14_camion_vistas.png (horizontal, 16:9)

```
Game sprite sheet, detailed 16-bit pixel art, dark outlines, soft cel shading, same art style as the reference image, high top-down three-quarter camera angle. The SAME white box truck six times, identical design, colors and scale: white cargo box, white cab, red and white striped rear bumper, black wheels. Grid of 3 columns and 2 rows, one truck centered in each cell, wide empty space between them, nothing touching.
TOP ROW: 1) side view driving to the RIGHT; 2) driving diagonally UP and to the right; 3) driving diagonally DOWN and to the right.
BOTTOM ROW: 4) seen from BEHIND, rear doors CLOSED; 5) seen from the FRONT, windshield and headlights visible; 6) side view facing right, stopped, rear doors open on the left and many cardboard boxes spilled on the ground behind it.
No driver visible, no text, no logos, no shadows on the background, solid flat bright green background.
```

### 15_se_cruzan.png (horizontal, 16:9)

```
Game sprite sheet, detailed 16-bit pixel art, dark outlines, soft cel shading, same art style as the reference image, high top-down three-quarter camera angle, funny cartoon expressions. Exactly 8 separate characters in a grid of 4 columns and 2 rows, one centered in each cell, all in side view walking to the RIGHT, wide empty space between them.
TOP ROW: 1) old lady with a shopping trolley; 2) schoolboy with a backpack running after a ball; 3) small brown dog; 4) white hen.
BOTTOM ROW: 5) sheep; 6) black and white cow; 7) wild boar; 8) angry old lady jumping back and waving her walking stick.
No blood, no injuries, no text, no shadows on the background, solid flat bright green background.
```

### 34_gato_alce.png (horizontal, 16:9). Hecha

Para los que se cruzan en la carretera. Al llegar, se prepara con `herramientas/preparar_imagenes.py` y salen solos en el juego.

```
Game sprite sheet, detailed 16-bit pixel art, dark outlines, soft cel shading, same art style as the reference image, high top-down three-quarter camera angle, funny cartoon expressions. Exactly 2 separate animals side by side, one centered in each half, both in side view walking to the RIGHT, wide empty space between them: 1) grey tabby cat running; 2) big brown moose with large antlers.
No blood, no injuries, no text, no shadows on the background, solid flat pure magenta background (#FF00FF).
```

### 43_oficina_jefe.png (horizontal, 16:9). Hecha

Fondo de la despedida del jefe. Sin personajes: el juego pone encima al jefe, a Alex y el camión.

```
Detailed 16-bit pixel art game background, same art style as the reference image. Interior of a trucking company boss office, front view, wooden desk with papers on the left side, filing cabinet, wall clock, and one very large window on the center and right showing an empty loading yard at sunset. Clear empty floor in front, no people, no trucks, no text.
```

### 28_almacen_mediano.png (horizontal, 16:9). Hecha

La sala mediana, para más adelante. Con el pequeño y el grande de referencia de estilo.

```
Detailed 16-bit pixel art game background, same room, colors and camera angle as the reference image, medium size warehouse storage room, white walls with one blue and one yellow stripe, one doorway on the left wall and one on the right wall, empty concrete floor with exactly 12 separate yellow painted rectangles in 3 rows of 4, all the same size. No loading doors, no people, no objects, no text.
```

### 16_trafico.png (horizontal, 16:9)

```
Game sprite sheet, detailed 16-bit pixel art, dark outlines, soft cel shading, same art style as the reference image, high top-down three-quarter camera angle. Exactly 8 separate objects in a grid of 4 columns and 2 rows, one centered in each cell, vehicles in side view facing RIGHT, same scale, wide empty space between them.
TOP ROW: 1) small blue car; 2) old green van; 3) generic police car, white and dark blue with blue lights on the roof; 4) black and purple truck from a rival company.
BOTTOM ROW: 5) red car; 6) yellow tractor; 7) road barricade made of tyres and wooden pallets; 8) group of four protesting workers with blank signs and a megaphone.
No text, no logos, no shadows on the background, solid flat bright green background.
```

### 17_carretera.png (horizontal, 16:9)

```
Detailed 16-bit pixel art game background, dark outlines, soft cel shading, same art style as the reference image, high top-down three-quarter camera angle. Straight horizontal two way road crossing the whole image from left to right, with four lanes: two upper lanes and two lower lanes, divided by a yellow line in the middle, white dashed lines between lanes, gravel shoulders. Above the road: grass, bushes and a fence. Below the road: grass and small stones. The road is perfectly horizontal and its edges are at the same height on the left and right sides of the image, so it can repeat seamlessly. No vehicles, no people, no animals, no text, no signs.
```

### 49_grietas_carretera.png (horizontal, 16:9)

```
Sprite sheet, detailed 16-bit pixel art, dark outlines, soft cel shading, same art style as the reference image, seen from directly above. Four separate road damages on dark grey asphalt colour, in one row with wide gaps: 1) long thin crack; 2) branching crack; 3) wide crack with small loose stones; 4) sunken patch of cracked asphalt. Only the damage, no road around it. No text, no shadows on the background, solid flat magenta background.
```

## Solo si quieres repetir las fichas

Úsalas con la ficha actual como referencia de personaje. El fondo verde facilita recortarlas.

### 01_alex_ficha

```
Character sheet, detailed 16-bit pixel art, dark outlines, soft cel shading. 24 year old young man, brown messy hair, light stubble, plain red baseball cap, yellow t-shirt, open black work vest, black trousers with yellow reflective side stripe, brown work boots. Top row: three head portraits, confident, scared and sweating, relaxed with closed eyes. Bottom row: three full body views, front holding truck keys, side, and three-quarter touching his cap and holding a clipboard. Solid flat green background, no grid, no text.
```

### 02_jefe_ficha

```
Character sheet, detailed 16-bit pixel art, dark outlines, soft cel shading. 64 year old warehouse boss, bald with grey hair on the sides, thick grey eyebrows, black earpiece, orange high visibility jacket with reflective stripes, dark blue shirt, blue work trousers, brown work boots. Top row: three head portraits, serious, furious and red faced, smiling with a coffee mug. Bottom row: three full body views, front with hands on hips, side, and three-quarter shouting with a walkie-talkie and a clipboard. Solid flat green background, no grid, no text.
```

## Lo que hace Claude Code, no Leonardo

Marcadores y botones de la pantalla 1, textos del suelo y medidor de equilibrio. Si hace falta otro botón de menú, escribe el texto sobre el botón vacío.

## 50_mejoras_camion.png

Pixel art de 16 bits, contorno oscuro grueso, el mismo estilo que los productos de la tienda. Fondo magenta liso (#FF00FF). Una fila de 3 objetos separados, vistos en tres cuartos, sin texto: volante negro de camión con su columna de dirección; disco de freno metálico con pinza roja; amortiguador de camión con muelle azul.

## 51_piezas_camion_2.png

```
Game shop icons sheet, detailed 16-bit pixel art, bold dark outlines, soft cel shading. Horizontal 16:9 image. Exactly 2 separate truck spare parts side by side, one centered in each half, three-quarter view, wide empty space between them: 1) truck anti-roll bar, a thick bent steel bar with a short metal link at each end; 2) truck refrigeration unit, a white metal box with a round fan and a black grille.
No text, no logos, no shadows on the background, solid flat pure magenta background (#FF00FF).
```

## 52_trafico_diagonal.png

```
Game sprite sheet, detailed 16-bit pixel art, bold dark outlines, soft cel shading, high top-down three-quarter camera angle like a 16-bit RPG. Horizontal 16:9 image. Exactly 10 separate vehicles in a grid of 5 columns and 2 rows, one centered in each cell, complete, same scale, wide empty space between them.
Columns, from left to right: 1) small blue car; 2) red car; 3) old dull green van; 4) generic police car, white and dark blue with blue lights on the roof; 5) yellow farm tractor.
TOP ROW: each vehicle driving diagonally toward the bottom right corner, front visible. BOTTOM ROW: the same five vehicles driving diagonally toward the top right corner, seen from behind.
No text, no logos, no shadows on the background, solid flat pure magenta background (#FF00FF).
```

## 53_campo_obstaculos.png. Hecha

Árboles y matorrales, para que los animales salgan de detrás de algo.

```
Game sprite sheet, detailed 16-bit pixel art, bold dark outlines, soft cel shading, high top-down three-quarter camera angle like a 16-bit RPG. Horizontal 16:9 image. Exactly 8 separate countryside plants in a grid of 4 columns and 2 rows, one centered in each cell, complete, not cropped, wide empty space between them.
TOP ROW, four different trees: 1) leafy round oak tree with a thick brown trunk; 2) umbrella pine with a flat wide crown; 3) olive tree with a twisted trunk and silvery green leaves; 4) tall narrow dark green cypress.
BOTTOM ROW, four different bushes: 5) big dense dark green bush, wide enough to hide a cow behind it; 6) medium round bush with small yellow flowers; 7) long low hedge of wild shrubs; 8) clump of tall dry golden grass.
Natural Spanish countryside greens. No ground under them, no animals, no people. No text, no logos, no shadows on the background, solid flat pure magenta background (#FF00FF).
```

## 56_motor_turbo.png. Hecha

```
Game shop icons sheet, detailed 16-bit pixel art, bold dark outlines, soft cel shading. Horizontal 16:9 image. Exactly 2 separate truck spare parts side by side, one centered in each half, three-quarter view, wide empty space between them: 1) big grey diesel truck engine with belts and pipes; 2) shiny metal turbocharger, a snail-shaped housing with a visible turbine wheel.
No text, no logos, no shadows on the background, solid flat pure magenta background (#FF00FF).
```

## 57_camino_tierra.png. Hecha

Caminos de tierra que atajan.

```
Game tile sheet, detailed 16-bit pixel art, seen from directly above (flat top-down view, no perspective). Horizontal 16:9 image. Exactly 2 separate square tiles of the same size, side by side, with a wide gap between them.
LEFT TILE: a straight horizontal dirt country road crossing the square from the left edge to the right edge, perfectly horizontal and centered. The road is one third of the height of the square. Light brown packed earth, two darker parallel wheel tracks, a few small stones, irregular grassy edges. Above and below the road, flat olive green grass (#879F48) with a few small tufts.
RIGHT TILE: the same square, but the road starts on the left edge as dark grey asphalt with a yellow center line and thin white side lines, and in the middle of the square the asphalt breaks up and becomes the same light brown dirt road, which continues to the right edge. Same road width and same grass as the left tile.
The road touches the edges at exactly the same height in both tiles, so they join seamlessly. No vehicles, no people, no signs, no text, solid flat pure magenta background (#FF00FF) around the two tiles.
```

## 57_bateria_toro.png

El toro desde atrás, cerrado y con el hueco de la batería abierto por el lateral.

```
Game sprite sheet, detailed 16-bit pixel art, bold dark outlines, soft cel shading. Horizontal 16:9 image. Exactly 2 separate drawings of the same small red and dark grey electric warehouse forklift, side by side, one centered in each half, same size, same proportions, wide empty space between them. Both are seen exactly from behind, straight rear view, camera at chest height, no perspective tilt: rounded red counterweight at the bottom, two small black rear wheels, black driver seat seen from the back, steering wheel, dark grey overhead guard, lifting mast behind it. No driver.
LEFT DRAWING: the forklift completely closed.
RIGHT DRAWING: the identical forklift, but the side panel on the RIGHT side of its body is open and swung upward, showing a big empty rectangular battery compartment that opens toward the right edge of the image. The compartment is dark inside and empty, with a flat steel floor. The red rear counterweight stays closed and intact. A short black cable with a red plug hangs from the upper edge of the opening.
No battery, no people, no text, no logos, no ground, no shadows on the background, solid flat pure magenta background (#FF00FF).
```

## Traspaleta eléctrica y diagonales

### 64_electrica_vistas.png (horizontal, 16:9)

La eléctrica de lado, de espaldas y de frente. Arriba, la máquina sin horquilla; abajo, la horquilla sola, para poder subirla.

```
Detailed 16-bit pixel art game sprite sheet, bold dark outlines, soft cel shading, high top-down three-quarter camera angle like a 16-bit RPG. Horizontal 16:9 image. Walk-behind electric pallet stacker: compact red body with a black battery cover, a tall narrow dark grey double mast about as tall as a person, a long black steering handle at the back, small black wheels, two long flat steel forks at the front. No person. Exactly 6 separate objects in a grid of 3 columns and 2 rows, one centered in each cell. TOP ROW, the complete machine WITHOUT its forks: 1) exact side view, front pointing RIGHT, handle on the left; 2) seen from BEHIND, front pointing UP, handle closest to the viewer; 3) seen from the FRONT, front pointing DOWN toward the viewer. BOTTOM ROW, ONLY the pair of steel forks with its small lifting carriage plate, no machine, each at the same angle and scale as the machine above it: 4) forks pointing RIGHT; 5) forks pointing UP; 6) forks pointing DOWN toward the viewer. Every object complete, not cropped, same scale, wide empty space between them, nothing touching. No text, no letters, no numbers, no logos, no shadows on the background, solid flat pure magenta background (#FF00FF).
```

### 65_electrica_diagonal.png (horizontal, 16:9)

La eléctrica en las dos diagonales, también con la horquilla aparte.

```
Detailed 16-bit pixel art game sprite sheet, bold dark outlines, soft cel shading, high top-down three-quarter camera angle like a 16-bit RPG. Horizontal 16:9 image. Walk-behind electric pallet stacker: compact red body with a black battery cover, a tall narrow dark grey double mast about as tall as a person, a long black steering handle at the back, small black wheels, two long flat steel forks at the front. No person. Exactly 4 separate objects in a grid of 2 columns and 2 rows, one centered in each cell. TOP ROW, the complete machine WITHOUT its forks. BOTTOM ROW, ONLY the pair of steel forks with its small lifting carriage plate, no machine, each at the same angle and scale as the machine above it. In both rows, LEFT: pointing diagonally toward the BOTTOM RIGHT corner, front of the forks closest to the viewer. RIGHT: pointing diagonally toward the TOP RIGHT corner, seen from behind, handle closest to the viewer. Every object complete, not cropped, same scale, wide empty space between them, nothing touching. No text, no letters, no numbers, no logos, no shadows on the background, solid flat pure magenta background (#FF00FF).
```

### 66_traspaleta_diagonal.png (horizontal, 16:9)

La traspaleta normal en las dos diagonales.

```
Detailed 16-bit pixel art game sprite sheet, bold dark outlines, soft cel shading, high top-down three-quarter camera angle like a 16-bit RPG. Horizontal 16:9 image. Manual hand pallet truck: red steel frame, two long flat red forks, a red hydraulic pump, a long thin black steering handle with a loop grip, small black wheels. No mast, no person. Exactly 2 separate objects side by side, one centered in each half, the same machine at two angles. LEFT: pointing diagonally toward the BOTTOM RIGHT corner, front of the forks closest to the viewer. RIGHT: pointing diagonally toward the TOP RIGHT corner, seen from behind, handle closest to the viewer. Every object complete, not cropped, same scale, wide empty space between them, nothing touching. No text, no letters, no numbers, no logos, no shadows on the background, solid flat pure magenta background (#FF00FF).
```

### 67_alex_diagonal.png (horizontal, 16:9)

Alex andando en diagonal, con los brazos hacia el mango. Vale para las dos máquinas.

```
Detailed 16-bit pixel art game sprite sheet, bold dark outlines, soft cel shading, high top-down three-quarter camera angle like a 16-bit RPG. Horizontal 16:9 image. Exactly 4 full body figures in one row, all the SAME young man, same size: light skin, short brown hair, plain red baseball cap with no logo, black work vest over a yellow t-shirt, black work trousers with a yellow reflective stripe down the side, brown work boots, dark grey work gloves. He walks holding an invisible handle, both arms stretched forward at waist height, hands closed. No machine, no objects. FIGURES 1 and 2: walking diagonally toward the BOTTOM RIGHT corner, face visible in three-quarter view; 1) in the middle of a big step, legs wide apart; 2) legs close together, both feet flat. FIGURES 3 and 4: walking diagonally toward the TOP RIGHT corner, seen from behind in three-quarter view, face not visible; 3) in the middle of a big step, legs wide apart; 4) legs close together, both feet flat. Every object complete, not cropped, same scale, wide empty space between them, nothing touching. No text, no letters, no numbers, no logos, no shadows on the background, solid flat pure magenta background (#FF00FF).
```
