# Alex Trucker: contexto para Claude Code

Arcade 2D en pixel art, en Godot 4.7 con GDScript. Antes de empezar, lee `docs/progresion.md`: es el diseño vigente y dice qué está hecho. `docs/diseno.md` es el original de Nacho Comeras; si se contradicen, vale `progresion.md`.

El aspecto lo mandan `arte_original/01_alex_ficha.jpg`, `arte_original/02_jefe_ficha.jpg` y `docs/referencia_nivel1.jpg`. Si contradicen a los documentos en el aspecto o en la vista, valen las imágenes.

## Reglas de trabajo

- Responde en español, claro y directo.
- Parte del diseño de Héctor. No añadas personajes, mecánicas, historia ni diálogos que no estén en los documentos. Si falta algo, pregunta.
- Trabaja solo en lo que se pide. No adelantes otras partes.
- No uses gráficos provisionales de formas simples. Si falta una imagen, di cuál y su nombre de archivo.
- Ejecuta el proyecto y corrige los errores antes de decir que algo funciona. Di qué has probado y qué no.
- No borres ningún archivo que no hayas creado en esa misma sesión sin preguntar.
- Pide permiso antes de hacer commit o push.
- Al terminar algo, actualiza `docs/progresion.md` y `docs/CAMBIOS.md`; con imágenes nuevas, también `docs/imagenes.md`.

## Por dónde vamos

- La parte 1 (empleado) se juega entera. De la parte 2 solo están el camión nuevo y la sala pequeña vacía.
- No construyas nada más de la parte 2, ni online, hasta que Héctor lo pida.
- Decidido y sin hacer: las puertas junto al camión son de otros camiones, no pasos; y habrá palets girados que enderezar. Está en `docs/progresion.md`.
- Problemas conocidos: el camión no vuelve solo a su carril, casi ninguna compra de la tienda compensa, la habilidad no cambia nunca y salir al menú a mitad del viaje borra los daños.

## Decisiones vigentes

**Aspecto**
- Vista cenital de tres cuartos en todo el juego, como un RPG de 16 bits.
- Alex y el jefe, como en sus fichas. La gorra va lisa: el escudo del Real Zaragoza es una marca registrada.
- Diálogos en bocadillo, con cara y placa. Alex a la derecha; los demás, a la izquierda. Sin voces.

**Controles**
- Primero móvil, en horizontal. Todo se maneja con táctil y con teclado.
- El camión va hacia el lado de la pantalla que se pulsa.
- Antes de cada parte salen el objetivo y los controles, y el tiempo no corre.

**Reglas del juego**
- A personas y animales nunca se les atropella.
- Un solo cobro por pedido, al descargar. La rapidez cuenta solo en el viaje.
- La mitad del cobro va a la deuda, en cada viaje.
- Se carga donde se descargó. Con almacén propio, siempre en el suyo.
- El suelo es del almacén, no del pedido. Lo arreglado con cemento es para siempre.
- Con la traspaleta no se apila. Con el toro, dos palets de alto.
- Con traspaleta se tiene que poder acabar cualquier pedido.
- La parte 1 dura de 15 a 20 pedidos.
- Al dejar al jefe se pierde lo comprado. Se conservan dinero, méritos y habilidad.

## Créditos

La pantalla de créditos lleva este texto exacto, un botón para volver y el aviso de licencia de Godot. No lo quites ni lo cambies sin preguntar.

```
ALEX TRUCKER

Idea original y autor
Nacho Comeras

Creador del juego, coautor del diseño y desarrollo
Héctor Eduardo Oviedo

Hecho con Godot Engine
```

## Estructura

| Carpeta | Qué hay |
|---|---|
| `escenas/`, `scripts/` | Una escena y un script por pantalla |
| `datos/` | Cajas, palets, placas, vehículos, recorridos y productos (`.tres`) |
| `assets/` | Lo que usa el juego, ya preparado |
| `arte_original/` | Imágenes tal como llegan. No se modifican |
| `herramientas/` | Scripts de Python que preparan imágenes, carretera y audio |
| `docs/` | Diseño, cambios, imágenes y textos para Leonardo |
| `music/`, `sounds/`, `build/` | No se suben al repositorio |

Scripts que hay que conocer:

- `ajustes.gd`: todos los valores para equilibrar. Los precios están en `datos/productos/`.
- `guardado.gd`: único sitio que lee y escribe partidas. Un dato nuevo va en `POR_DEFECTO`. Si cambia de significado, sube `VERSION` y conviértelo en `_migrar()`.
- `partida.gd`: el ciclo, el cobro, los méritos y dejar al jefe. `Partida.propio()` dice si Alex ya tiene almacén.
- `pedido.gd`: inventa cada pedido con su número y una semilla. Si cambia, cambian los pedidos a medias de las partidas guardadas.
- `almacen.gd` y `pantalla_1.gd`, que hereda de él: cargar, descargar y la sala propia.
- `trayecto.gd` y `viaje.gd`, que hereda de él: la carretera.
- `carga_viaje.gd`: el daño de la carga en la carretera.
- `sonido.gd`: todo el audio pasa por aquí.

Un producto se puede comprar con `disponible = true`, que se pone cuando ya hace algo. `parte` dice en qué parte se vende; con -1 no sale.

## Godot

- Renderizador Compatibility. Base de 1280x720, `canvas_items`, `expand`. Filtro de texturas Linear.
- Interfaz anclada a los bordes, respetando la zona segura del móvil. Botones táctiles de 96x96 px como mínimo.
- Al cambiar una pieza de carretera, compruébala en `escenas/prueba_carretera.tscn`. La leyenda de los mapas está en `scripts/recorrido.gd`.

**Web**
- Exportar: `godot --headless --path . --export-release Web build/web/index.html`. El zip lleva `index.html` en la raíz.
- Sin hilos, para itch.io y móviles.
- Los canales de sonido van en `default_bus_layout.tres`: creados desde código, la web se queda muda.
- `experimental_virtual_keyboard` tiene que seguir activado: sin él no sale el teclado del móvil.

## Imágenes

Cuáles hay, dónde se usan y cuáles faltan: `docs/imagenes.md`.

1. El original va a `arte_original/`, nunca a `assets/`: engordaría la versión web.
2. Un script de `herramientas/` lo recorta, le quita el fondo y lo reduce.
3. El resultado va a `assets/`. El contorno y el tamaño de píxel deben parecer iguales en todo el juego.
