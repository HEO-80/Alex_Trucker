# Alex Trucker: contexto para Claude Code

Arcade 2D en pixel art, hecho en Godot 4.7 con GDScript. Son minijuegos unidos por una historia. El diseño completo está en `docs/diseno.md`: léelo antes de empezar.

El aspecto lo mandan las imágenes de Héctor: `arte_original/01_alex_ficha.jpg`, `arte_original/02_jefe_ficha.jpg` y `docs/referencia_nivel1.jpg`. Míralas antes de hacer nada. Si contradicen a `docs/diseno.md` en el aspecto o en la vista, valen las imágenes.

## Reglas de trabajo

- Responde en español, claro y directo.
- Parte del diseño de Héctor. No añadas personajes, mecánicas, historia ni diálogos que no estén en `docs/diseno.md`. Si falta algo, pregunta.
- Trabaja solo en el alcance actual. No adelantes otras pantallas.
- No uses gráficos provisionales de formas simples como resultado. Si falta una imagen, di cuál y su nombre de archivo.
- Ejecuta el proyecto y corrige los errores antes de decir que algo funciona. Di qué has probado y qué no.
- Pide permiso antes de hacer commit o push.

## Alcance actual

1. Menú principal
2. Introducción de `docs/progresion.md`: diálogo, trayecto corto, accidente y deuda. Sustituye a la de `docs/diseno.md`
3. Pantalla 1: La Carga
4. El ciclo sin fin: cargar, viajar a un destino al azar, descargar y otro pedido más difícil

El plan completo del juego está en `docs/progresion.md`. Está hecha la fase 1 y el ciclo de pedidos, preparados para las siguientes:

- Los tipos de caja, de palet y de vehículo son datos (recursos de Godot `.tres` en `datos/`), no valores escritos dentro de las escenas.
- Cada caja tiene medida, peso y aguante, aunque de momento solo haya un tipo.
- La inestabilidad se multiplica por un valor de habilidad, que por ahora es 1.
- El guardado va en un solo script, con número de versión.
- La tienda y el dinero ya están. No hagas todavía flejes, ayudante ni online.

## Decisiones tomadas

- Primero móvil, en horizontal. El mismo proyecto se exporta a web y PC.
- Todo se maneja con táctil y también con teclado, para poder probar en el PC.
- El camión va hacia el lado de la pantalla que se pulsa, no gira como visto desde la cabina. Si ese lado es el de la carretera, sigue su carril y toma la curva; con dos flechas va en diagonal. Espacio o FRENAR frena; la flecha contraria frena y da marcha atrás.
- Antes de cada parte sale una pantalla con el objetivo y los controles (`scripts/ayuda.gd`), y el tiempo no corre. Se puede volver a ver desde la pausa. En PC habla de teclas y en móvil de botones (`Ui.tactil`).
- En el móvil, los botones táctiles son algo transparentes (`OPACIDAD_BOTONES`). Cruz de flechas a la izquierda; en el almacén, Subir/Bajar e Inclinar a la derecha, uno sobre otro.
- En el almacén, el rótulo de abajo dice qué toca hacer y una flecha lo señala.
- 2D. Todo el juego en vista cenital de tres cuartos, como un RPG de 16 bits, también la carretera.
- En la pantalla 1 están los tres obstáculos del diseño: baches, huecos y cajas en el pasillo.
- Alex: 24 años, gorra roja, camiseta amarilla, chaleco negro, pantalón negro con línea amarilla reflectante y botas marrones, como en su ficha. En la referencia del nivel 1 sale con jersey azul: vale la ficha.
- Jefe: 64 años, calvo con pelo canoso a los lados, chaquetón naranja reflectante, pinganillo y walkie-talkie, como en su ficha.
- La gorra va lisa, sin el escudo del Real Zaragoza porque es una marca registrada.
- La carretera se monta con piezas que encajan y el recorrido puede ir en cualquier dirección. La cámara sigue al camión, que cambia de dibujo según hacia dónde va. Se circula por la derecha.
- Los recorridos son datos: `datos/recorridos/*.tres`, dibujados con caracteres (`─ │ ┌ ┼ ═ ║ O`...). La leyenda está en `scripts/recorrido.gd`. `escenas/prueba_carretera.tscn` enseña todas las piezas unidas; al cambiar una pieza, compruébalo ahí.
- A personas y animales nunca se les atropella: se apartan.
- Música y sonidos en `assets/audio/`: `musica_menu`, `musica_almacen`, `musica_carretera`, `musica_persecucion`. Todas en bucle, con fundido al cambiar y más bajas en los diálogos. Los originales están en `music/` y `sounds/`, que no se suben al repositorio; `herramientas/preparar_audio.py` dice qué archivo va en cada sitio.
- Volumen de música y de efectos por separado, guardado en la partida. Todo el audio pasa por `scripts/sonido.gd`.
- Diálogos en texto. De momento, sin voces.

## Dinero, tienda y menú

- Se cobra al superar cada parte (cargar, viajar, descargar): puntos x `EUROS_POR_PUNTO`; `PARTE_DEUDA` va a la deuda. Perder no paga. Todo en `scripts/partida.gd` y `scripts/ajustes.gd`.
- La deuda nace una sola vez. Se ve en cada cobro y en ESTADÍSTICAS.
- La tienda lee `datos/productos/*.tres`. Un producto se puede comprar solo con `disponible = true`, y eso se pone cuando ya hace algo en el juego. Los demás llevan candado y "Próximamente". Los precios son provisionales.
- Menú: JUGAR, TIENDA, ESTADÍSTICAS, OPCIONES, CRÉDITOS y SALIR. OPCIONES tiene los volúmenes y borrar partida, que respeta los volúmenes.
- El toro es un producto (`datos/productos/00_toro.tres`): hasta comprarlo se carga con la traspaleta, sin apilar.
- Guardado: versión 3, en `scripts/guardado.gd`. Hasta 4 partidas, cada una con su nombre, pedido, fase, puntos y dinero. JUGAR abre `escenas/partidas.tscn`: elegir partida o escribir el nombre. Al seguir se vuelve a la fase en la que se dejó, sin repetir la introducción.
- Diálogos: bocadillo con cara y placa. Cada línea puede llevar `"tipo": "grito"` o `"piensa"`. Alex a la derecha; los demás, a la izquierda.

## Créditos

El menú tiene un botón CRÉDITOS, hecho con el botón vacío de `13_menu_piezas.png`. Abre una pantalla con este texto exacto y un botón para volver:

```
ALEX TRUCKER

Idea original y autor
Nacho Comeras

Creador del juego, coautor del diseño y desarrollo
Héctor Eduardo Oviedo

Hecho con Godot Engine
```

Incluye también el aviso de licencia de Godot, accesible desde esa pantalla. Los mismos nombres salen al terminar el juego. No los quites ni los cambies sin preguntar.

## Configuración de Godot

- Renderizador: Compatibility (necesario para web y bueno para móviles modestos)
- Resolución base: 1280x720, horizontal, para conservar el detalle de las referencias
- Stretch: modo `canvas_items`, aspecto `expand`
- Filtro de texturas por defecto: Linear, porque el arte es detallado y se escala a tamaños no enteros
- Interfaz anclada a los bordes, respetando la zona segura del móvil (muesca)
- Botones táctiles de 96x96 px de base como mínimo

## Versión web

- `export_presets.cfg` tiene el preajuste Web, sin hilos para que funcione en itch.io y en móviles.
- Exportar: `godot --headless --path . --export-release Web build/web/index.html` y comprimir el contenido de `build/web` en un zip con `index.html` en la raíz. `build/` no se sube.
- Los canales de sonido van en `default_bus_layout.tres`. Creados desde código, la versión web se queda muda.
- `experimental_virtual_keyboard` tiene que seguir activado: sin él no sale el teclado del móvil para escribir el nombre.

## Estructura

```
Alex_Trucker/
  project.godot
  README.md
  CLAUDE.md
  docs/                 diseno.md, progresion.md, prompts_leonardo.md, referencia_nivel1.jpg
  arte_original/        imágenes tal como salen de Leonardo (con .gdignore)
  assets/sprites/       imágenes ya preparadas para el juego
  assets/fondos/
  assets/audio/
  assets/carretera/     piezas de carretera y sus máscaras de suelo (_suelo)
  escenas/              menu, tienda, estadisticas, opciones, creditos, partidas, intro, trayecto, pantalla_1 (cargar y descargar), viaje, prueba_carretera
  datos/                cajas, palets, vehículos, recorridos y productos (.tres)
  scripts/              un script por escena y ajustes.gd
  herramientas/         scripts para preparar imágenes
```

## Imágenes

1. El original se guarda en `arte_original/` y no se modifica.
2. Un script de `herramientas/` quita el fondo verde, separa los objetos o fotogramas de cada imagen, recorta y los reduce al tamaño final. El grosor de contorno y el tamaño de píxel deben parecer iguales en todo el juego.
3. El resultado va a `assets/`.

- Los retratos de los diálogos se recortan de las caras de las dos fichas, y las figuras de la introducción, de sus cuerpos.
- Hacia la izquierda se usa la vista lateral reflejada.
- Paseo de lado: `03_alex_lado_1` a `_4`, en ese orden y en bucle. De espaldas y de frente, en `04_05_alex_arriba_abajo.png`: paso y parado de espaldas, paso y parado de frente. Orden: paso, parado, paso reflejado, parado.
- Alinea los fotogramas por la cabeza y el torso para que Alex no tiemble al andar.
- `03_alex_lado_234.png`: posturas 2, 3 y 4 del paseo de lado, de izquierda a derecha.
- `06_carga.png`: usa solo las tres traspaletas de la fila de arriba (de lado, de espaldas y de frente). Los palets y cajas están en isométrico y no encajan con la vista.
- `08_palets_cajas_toro.png`, 3x3: palet de madera, de plástico y roto; caja buena, caja rota y carga pesada; toro de lado, de espaldas y de frente.
- La carga se monta en Godot con piezas sueltas: palet + cajas. Estándar: cajas en dos alturas. Alto: torre de cuatro. Pesado: carga gris. Al volcar, cada caja cae por separado y cambia a la imagen de caja rota.
- `09_alex_toro.png`: Alex conduciendo el toro, de lado, de espaldas y de frente. Es la que se usa en el juego; el toro vacío de `08` no se usa.
- `07_camion_almacen.png`: camión a la izquierda. A la derecha, 3x3: bache, hueco, cono; caja, montón de cajas, caja abierta; pila de palets, palet gris, estantería. Los tres primeros y las cajas cerradas afectan al juego; el resto es decorado.
- El camión y los objetos pequeños se escalan por separado, tomando como medida `docs/referencia_nivel1.jpg`.
- `14_camion_vistas.png`, 3x2: derecha, diagonal arriba, diagonal abajo; detrás, delante, parado con cajas por el suelo. `15_se_cruzan.png` y `16_trafico.png`, 4x2, en el orden de su prompt. `17_carretera.png` ya no se usa: la sustituyen las piezas de `19` y `20`.
- `18_trafico_frente_espaldas.png`, 6x2: arriba de frente, abajo de espaldas. Coche azul, coche rojo, furgoneta verde, policía, camión rival, tractor.
- `19_carretera_piezas.png`, 4x2, fondo magenta. Arriba, 2 carriles: recta, curva, cruce en T, cruce. Abajo, 4 carriles: recta, curva, cruce, paso de 4 a 2. Los demás giros salen rotándolas. `20_rotonda.png`: rotonda con cuatro salidas. Las prepara `herramientas/preparar_carretera.py`; el resto, `herramientas/preparar_imagenes.py`.
- `21_bocadillos_paneles.png` (4x2), fondo magenta: bocadillo, grito, pensamiento, placa de nombre; placa de contador, ventana, ficha de producto, barra vacía.
- `22_iconos.png` (6x3): moneda, monedas, billetes, factura, estrella, estrella vacía; cronómetro, trofeo, brazo, caja rota, engranaje, carrito; gráfico, nota, altavoz, pausa, volver, candado.
- `23_tienda.png` (4x3): cartón, cartón reforzado, plástico, metálica; fleje, máquina de flejes, herramientas, ayudante; camión, almacén, muelle, hangar.
- `11_fondo_intro.png`: fondo de la introducción.
- Menú: `12_fondo_menu.png` de fondo y, encima, las piezas de `13_menu_piezas.png` (título, camión, JUGAR, SALIR y botón vacío para otros textos). Pulsado: el mismo botón más oscuro y 4 px más abajo.
- El camión del menú está en marcha: tiembla, echa humo y lleva en la caja la cara de Alex y el título.
- En la pantalla 1, marcadores, botones, textos del suelo y medidor se hacen en Godot con el estilo de `docs/referencia_nivel1.jpg`.

## El ciclo de pedidos

Cargar el camión > viaje > descargar en el destino > cobro > otro pedido, que se carga allí mismo. No tiene fin. `scripts/pedido.gd` inventa cada pedido a partir de su número y una semilla guardada: al repetirlo sale igual.

- **Más difícil con cada pedido:** más palets y torres, más baches y huecos, caminos más largos y menos tiempo por palet.
- **Cargar y descargar** son la misma escena (`pantalla_1`). Se gana al colocar todos los palets a tiempo; si el tiempo llega a cero, se repite esa parte.
- El suelo del camión es una cuadrícula. Con la traspaleta no se apila. Con el toro, sí: hacen falta dos alturas.
- **El primer pedido** es el de siempre: 5 palets y 120 segundos. Al cargarlo sale el diálogo del jefe de `docs/diseno.md`.
- **Despido:** a la tercera caída de carga en un pedido (cargando y descargando cuentan juntas, y se guardan), se repite el pedido entero. Se conservan dinero, puntos y compras.

### El viaje

- Camino al azar, montado con las piezas de carretera, con tiempo límite y tráfico. Se puede adelantar por el carril contrario.
- El camión puede salirse de la carretera, pero va mucho más lento. No puede salir del mapa.
- Golpe a un coche: cuesta `MULTA_CHOQUE` y una caja. Si no hay dinero, sube la deuda.
- Choque muy fuerte (`CHOQUE_GRAVE`, casi siempre de frente): game over. Se pierde la carga y se repite el pedido.
- En el primer trayecto, el de la introducción, los golpes no cuestan nada.

### Límites para apilar

| Qué | Máximo | Si se pasa |
|---|---|---|
| Cajas en un palet | 4 alturas | No deja poner más |
| Palets cargados, uno sobre otro | 2 | Se cae la pila |
| Palets vacíos, uno sobre otro | 5 | Se cae la pila |
| Palet pesado encima de cajas | No se puede | Aplasta las cajas, que se rompen |
| Cualquier palet encima de una torre | No se puede (`nada_encima`) | Se cae la pila |

En los primeros `PEDIDOS_CON_AVISO` pedidos con el toro, la casilla sale en verde o rojo y un rótulo avisa de que se va a caer. Desde el tercero sale en amarillo y no avisa.

### Controles

| Acción | Móvil | PC |
|---|---|---|
| Moverse en cuatro direcciones, con inercia | Cruz de flechas o arrastrar el dedo | WASD o flechas |
| Subir o bajar la horquilla | Botón Subir/Bajar | Espacio |
| Inclinar la carga | Mantener Inclinar y deslizar a los lados | Q / E |

La horquilla coge el palet al subirla debajo de él y lo suelta al bajarla. Con el toro, si hay otro palet delante, lo deja encima.

### Equilibrio

Valor de -100 a 100 en un medidor sobre la carga. El centro es estable.

- Se desplaza hacia un lado con acelerones, frenazos, giros bruscos y baches a velocidad alta.
- Vuelve poco a poco al centro al conducir con suavidad. Inclinar hacia el lado contrario lo corrige.
- Cuanto más alta es la carga, más se mueve.
- La carga se tambalea según ese valor. En un extremo, cae y las cajas que golpean el suelo se rompen.
- Es un valor calculado, no física real: así se puede ajustar.

| Tipo de palet | Inestabilidad | Velocidad |
|---|---|---|
| Estándar | Normal | Normal |
| Alto | Mucha | Normal |
| Pesado | Poca | Lenta |

**Obstáculos:** el bache desequilibra si se pasa rápido; el hueco atasca el palet; las cajas del pasillo bloquean el paso.

### Puntuación

| Acción | Puntos |
|---|---|
| Palet bien colocado | +100 |
| Palet apilado encima de otro | +50 extra |
| Cada segundo que sobra | +10 |
| Llegar al destino | +200 |
| Batir el mejor tiempo por palet, al entregar | +200 |
| Caja rota | -50 |

- El total nunca baja de 0.
- Romper cajas no elimina. Si se rompe un palet entero, sale otro igual.
- De una a tres estrellas al final: una por terminar, otra por no romper ninguna caja y otra por ir rápido.

### Marcadores

Tiempo arriba a la izquierda, palets arriba en el centro, estado de la carga arriba a la derecha y botones en las esquinas de abajo, como en `docs/referencia_nivel1.jpg`. Los puntos y el dinero van debajo del tiempo, y las cajas rotas y las caídas (de 3) al lado de los palets, cada uno con su icono. En el viaje: tiempo, metros que faltan, dinero, cajas rotas y km/h.

### Valores iniciales

Todos en `scripts/ajustes.gd`, junto con los límites y los puntos. Son para probar, no definitivos:

- Primer pedido: 5 palets y 120 segundos. Los demás con traspaleta, 6; con el toro, de 7 a 10
- Toro: 1.000 €. Golpe: 50 €. Llegar: 200 puntos
- Estrella por rapidez: que sobre al menos el 30 % del tiempo del pedido
