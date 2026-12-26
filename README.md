# Alex Trucker

![Menú principal](docs/capturas/menu.png)

Arcade 2D en pixel art sobre un camionero novato que la lía el primer día y tiene que pagar los destrozos trabajando: cargar el camión sin tirar los palets, conducir a contrarreloj, descargar, cobrar y vuelta a empezar.

Hecho con Godot 4.7. Se juega con teclado o con pantalla táctil, en horizontal.

**Estado:** versión de prueba, en desarrollo. Buscamos opiniones: abre un [issue](https://github.com/HEO-80/Alex_Trucker/issues) y cuéntanos qué te ha gustado, qué no se entiende y dónde te has atascado.

| | |
|---|---|
| ![Introducción](docs/capturas/intro.png) | ![Cargando el camión con el toro](docs/capturas/carga.png) |
| ![Adelantando en la carretera](docs/capturas/viaje.png) | ![Tienda](docs/capturas/tienda.png) |

## Cómo se juega

1. **Introducción:** el jefe te da un pedido urgente. El viaje acaba mal y sale la deuda.
2. **Cargar:** mete todos los palets en el camión antes de que acabe el tiempo.
3. **Viajar:** lleva el camión a un destino que cambia en cada pedido.
4. **Descargar:** deja los palets en su zona.
5. **Cobrar:** la mitad de lo que ganas paga la deuda. El resto es tuyo.
6. **Otro pedido:** más palets, más obstáculos, caminos más largos y menos tiempo. No tiene fin.

### Reglas

- **Equilibrio:** los acelerones, los giros bruscos y los baches mueven la carga. Cuanto más alta, peor. Se corrige inclinando hacia el lado contrario.
- **Apilar:** hace falta el toro, que se compra en la tienda. Como mucho, dos palets de alto. Los pesados van abajo, y encima de una torre no se pone nada.
- **Avisos:** en los dos primeros pedidos con el toro, el juego avisa de lo que se va a caer. Después, ya no.
- **Despido:** si la carga se cae tres veces en un pedido, hay que repetirlo.
- **Carretera:** puedes adelantar y salirte del camino, pero en la hierba vas más lento. Un golpe a un coche cuesta 50 € y una caja. Un choque fuerte es game over y se repite el pedido.
- **Lo ganado se conserva** aunque te despidan o tengas un accidente.

### Puntos

| Acción | Puntos |
|---|---|
| Palet bien colocado | +100 |
| Palet apilado encima de otro | +50 extra |
| Cada segundo que sobra | +10 |
| Llegar al destino | +200 |
| Batir tu mejor tiempo por palet | +200 |
| Caja rota | -50 |

Cada pedido da de una a tres estrellas: por terminarlo, por no romper cajas y por ir rápido.

### Controles

| En el almacén | Móvil | PC |
|---|---|---|
| Moverse | Cruz de flechas o arrastrar el dedo | Flechas o WASD |
| Subir y bajar la horquilla | Botón Subir/Bajar | Espacio |
| Inclinar la carga | Botón Inclinar, deslizando a los lados | Q / E |

| En la carretera | Móvil | PC |
|---|---|---|
| Ir hacia un lado de la pantalla | Cruz de flechas | Flechas o WASD |
| Adelantar | Dos flechas a la vez | Dos flechas a la vez |
| Frenar | Botón FRENAR | Espacio |
| Marcha atrás | Flecha contraria | Flecha contraria |

La pausa está en el botón de arriba a la derecha o en Esc. Desde ella se pueden volver a ver los controles.

### Partidas

Cada partida lleva tu nombre y se guarda sola. Al seguirla, continúas donde lo dejaste con tus puntos y tu dinero. Caben cuatro. En la web se guardan en el navegador: si borras sus datos, se pierden.

## Qué hay hecho y qué viene

**Hecho**

- Introducción, primer trayecto, accidente y deuda
- Pedidos sin fin con palets, obstáculos y caminos distintos
- Traspaleta y toro, con equilibrio y apilado
- Tráfico, adelantamientos, golpes y accidentes
- Dinero, tienda, estadísticas y partidas guardadas

**Ideas para lo siguiente**

- Días de trabajo, con la deuda descontándose cada cierto tiempo
- Más mejoras en la tienda: cajas más duras, flejes, herramientas y ayudante
- Al pagar la deuda, comprar tu propio almacén y empezar de cero como jefe
- Contratar trabajadores: al principio sale mejor trabajar tú y, a la larga, gestionar
- Clientes que llaman más si trabajas bien y menos si tardas
- Piquetes, camiones de la competencia y policía en la carretera
- Las pantallas de neveras y hielo de la historia

El detalle está en [`docs/progresion.md`](docs/progresion.md).

## Abrir el proyecto

1. Clona el repositorio:

   ```
   git clone https://github.com/HEO-80/Alex_Trucker.git
   ```

2. Abre Godot 4.7, pulsa **Importar** y elige `project.godot`.
3. Pulsa F5 para jugar.

### Exportar para la web

Con las plantillas de exportación de Godot instaladas:

```
mkdir -p build/web
godot --headless --path . --export-release Web build/web/index.html
```

Comprime el contenido de `build/web`, con `index.html` en la raíz del zip, y súbelo a itch.io como proyecto HTML.

## Cómo está organizado

| Carpeta | Qué hay |
|---|---|
| `escenas/` y `scripts/` | Una escena y un script por pantalla. Los valores para ajustar el juego están en `scripts/ajustes.gd` |
| `datos/` | Cajas, palets, vehículos, recorridos y productos, como recursos de Godot |
| `assets/` | Imágenes, música y sonidos listos para el juego |
| `arte_original/` e `img/` | Imágenes de partida |
| `herramientas/` | Scripts de Python que preparan las imágenes y el audio |
| `docs/` | Diseño, progresión y prompts de las imágenes |

Los archivos originales de música y sonidos no están en el repositorio. Para jugar o exportar no hacen falta.

## Créditos

- **Idea original y autor:** Nacho Comeras
- **Creador del juego, coautor del diseño y desarrollo:** Héctor Eduardo Oviedo ([HEO-80](https://github.com/HEO-80))
- **Imágenes:** generadas con IA y preparadas para el juego
- **Música:** bombinsound, zec53, nickpanek y alex-morgan
- **Sonidos:** audley_fergine, floraphonic, freesound_community, koiroylers, liecio, oxidvideos, pwlpl y spinopel
- **Fuente:** Jersey 20

Hecho con [Godot Engine](https://godotengine.org).
