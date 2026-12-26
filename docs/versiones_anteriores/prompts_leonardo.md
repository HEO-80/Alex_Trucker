# Prompts para Leonardo: menú, introducción y pantalla 1

## Cómo usarlos

1. Haz primero la imagen 01 y repítela hasta que Alex te convenza. Es la referencia de todo lo demás.
2. En las otras imágenes de Alex (02 y 03), sube la 01 como referencia de personaje.
3. En el resto, sube la 01 como referencia de estilo para que todo parezca del mismo juego.
4. Los prompts van en inglés porque suelen dar mejor resultado.
5. Si te sale la opción de PNG transparente, úsala en todo menos en los fondos (12, 13 y 14). Si no, deja el fondo verde que pide el prompt: Claude Code lo quita.
6. Guarda cada imagen con el nombre indicado en `E:\Proyectos\Games\Camionero_Alex\arte_original\`.

**Negative prompt para todas (si tu modelo lo permite):**

```
text, letters, watermark, logo, brand, blurry, photorealistic, 3d render, gradients, cropped, extra limbs, duplicate
```

## Personajes

### 01_alex_referencia.png (vertical, 2:3)

```
Pixel art character for a 2D arcade game, 16-bit beat 'em up style, bold dark outlines, bright flat colors, limited palette. Full body, standing, three-quarter view facing right. 24 year old young man, dark hair, plain red baseball cap without any logo, blue sweater, black work vest, black trousers with a single yellow stripe down the side, black safety shoes. Determined but slightly nervous expression. Single character, centered, solid flat green background.
```

### 02_alex_conduciendo.png (vertical, 2:3)

```
Same character, pixel art, 16-bit beat 'em up style, bold dark outlines, limited palette. Full body, strict side view facing right, standing upright with knees slightly bent and both hands held forward at waist height, as if gripping a control handle. Plain red cap, blue sweater, black vest, black trousers with yellow side stripe, black safety shoes. No vehicle. Single character, centered, solid flat green background.
```

### 03_alex_retrato.png (cuadrada, 1:1)

```
Same character, pixel art dialogue portrait for a 2D game, 16-bit style, bold dark outlines, limited palette. Head and shoulders, facing slightly left. Young man, dark hair, plain red baseball cap without logo, blue sweater, black vest. Nervous half smile, raised eyebrows. Centered, solid flat green background.
```

### 04_jefe_cuerpo.png (vertical, 2:3)

El documento solo dice que tiene la voz ronca y un walkie-talkie. El resto del aspecto es una propuesta: cámbialo si lo imaginas de otra forma.

```
Pixel art character for a 2D arcade game, 16-bit beat 'em up style, bold dark outlines, bright flat colors, limited palette. Full body, three-quarter view facing left. Gruff warehouse boss, man in his fifties, stocky, grey moustache, white shirt with rolled up sleeves, high visibility vest, holding a walkie-talkie in one hand, impatient expression. Single character, centered, solid flat green background.
```

### 05_jefe_retrato.png (cuadrada, 1:1)

Sube la 04 como referencia de personaje.

```
Same character, pixel art dialogue portrait for a 2D game, 16-bit style, bold dark outlines, limited palette. Head and shoulders, facing slightly right. Gruff warehouse boss in his fifties, grey moustache, high visibility vest, walkie-talkie near his mouth, shouting. Centered, solid flat green background.
```

## Objetos de la pantalla 1

Todos de perfil exacto. Si alguno sale en perspectiva, repítelo: en el juego no encajaría.

### 06_traspaleta.png (cuadrada, 1:1)

```
Pixel art game sprite, 16-bit style, bold dark outlines, limited palette. Electric stacker pallet truck, strict flat side view, orthographic, no perspective. Yellow and black body on the left, small standing platform at the rear for the driver, vertical metal mast on the right side. No forks, no driver, no cargo. Single object, centered, solid flat green background.
```

### 07_horquilla.png (horizontal, 16:9)

```
Pixel art game sprite, 16-bit style, bold dark outlines, limited palette. Single steel forklift fork, strict flat side view, orthographic: a short vertical plate on the left and a long thin horizontal blade extending to the right, L shape. Dark grey metal. Single object, centered, solid flat green background.
```

### 08_camion.png (horizontal, 16:9)

```
Pixel art game sprite, 16-bit style, bold dark outlines, limited palette. Old worn semi truck with a long cargo trailer, strict flat side view, orthographic, facing right. The side wall of the trailer is cut away so the empty cargo space inside is fully visible. Rear doors open on the left. Slightly rusty white and red paint, no brand, no text. Single object, centered, solid flat green background.
```

### 09_palet_estandar.png (cuadrada, 1:1)

```
Pixel art game sprite, 16-bit style, bold dark outlines, limited palette. Wooden pallet loaded with a neat cube of brown cardboard boxes wrapped with straps, strict flat side view, orthographic, no perspective. Single object, centered, solid flat green background.
```

### 10_palet_alto.png (vertical, 2:3)

```
Pixel art game sprite, 16-bit style, bold dark outlines, limited palette. Wooden pallet with a very tall narrow stack of light cardboard boxes, twice as tall as it is wide, slightly uneven, strict flat side view, orthographic, no perspective. Single object, centered, solid flat green background.
```

### 11_palet_pesado.png (cuadrada, 1:1)

```
Pixel art game sprite, 16-bit style, bold dark outlines, limited palette. Wooden pallet loaded with a low heavy dark metal crate with thick bolts, wider than tall, strict flat side view, orthographic, no perspective. Single object, centered, solid flat green background.
```

## Fondos

### 12_fondo_menu.png (horizontal, 16:9)

```
Pixel art background for a 2D arcade game title screen, 16-bit style, limited palette. Truck depot at sunrise, an old semi truck parked on the right side, warehouse behind, warm orange sky. Large empty sky area in the upper left for the title. No people, no text, no logos.
```

### 13_fondo_intro.png (horizontal, 16:9)

```
Pixel art background for a 2D game cutscene, 16-bit style, limited palette, flat side view. Outside yard of a logistics warehouse in the morning, loading dock doors, blue sky with a few clouds, empty concrete floor across the lower third for characters to stand on. No people, no text, no logos.
```

### 14_fondo_muelle.png (horizontal, 16:9)

```
Pixel art background for a 2D side scrolling game, 16-bit style, limited muted palette, flat side view. Interior of a warehouse loading dock, high shelves with boxes in the distance, hanging lamps, wide completely flat empty concrete floor along the bottom. Low contrast so foreground objects stand out. No people, no vehicles, no text, no logos.
```

## Lo que no hace falta pedirle a Leonardo

- **Título, botones y textos:** se hacen en Godot con una fuente pixelada. Las imágenes de IA suelen escribir mal.
- **Baches, medidor de equilibrio y cajas rotas:** los prepara Claude Code con la misma paleta y trozos de las imágenes anteriores.
- **Animaciones:** se mueven las piezas en Godot.
