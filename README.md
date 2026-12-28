# Alex Trucker

![Menú principal](docs/capturas/menu.png)

Alex tiene 24 años y es su primer día de camionero. La lía en el primer viaje y el jefe se lo cobra: hay que trabajar hasta pagar la deuda y, después, montárselo por su cuenta.

Es un arcade 2D en pixel art. Cargas el camión sin tirar los palets, conduces a contrarreloj, descargas, cobras y vuelta a empezar. Se juega en horizontal, con teclado o con pantalla táctil.

**Estado:** versión de prueba, en desarrollo. Si la pruebas, abre un [issue](https://github.com/HEO-80/Alex_Trucker/issues) y cuéntanos qué te ha gustado, qué no se entiende y dónde te has atascado.

| Precintar los palets | Buscar otro camino | Cobrar |
|---|---|---|
| ![Alex precinta un palet en el muelle](docs/capturas/flejes.png) | ![Un piquete corta la carretera](docs/capturas/carretera_cortada.png) | ![El recibo del pedido](docs/capturas/cobro.png) |

## Qué se puede jugar ya

La primera parte entera, en la que Alex trabaja para el jefe, y la entrada a su primer almacén.

1. **Cargar.** Tapa los huecos con las placas, precinta los palets y súbelos al camión por la rampa antes de que acabe el tiempo.
2. **Viajar.** Cada pedido tiene su camino. Los frenazos, los baches y las curvas rápidas rompen cajas. Se cruzan personas y animales, los piquetes cortan la carretera y hay atajos con hoyos.
3. **Descargar y cobrar.** La mitad de lo que ganas paga la deuda. El resto es tuyo.
4. **Mejorar.** En la tienda, desde la pausa y a partir del pedido 3, hay cajas más duras (se gastan), una máquina de flejes, herramientas, mejoras del camión, minimapa y el toro.
5. **Contestar al teléfono.** El jefe puede cambiar la entrega. Pero si la policía te ve con el móvil en la mano, te persigue.
6. **Jugar al reto.** En el pedido 4: ¿cuántas cajas puedes llevar en una torre? En él, Espacio o un toque suelta la caja e Intro o "¡ME PLANTO!" termina.
7. **Sorpresas.** Son 12 pedidos, cada uno con lo suyo: aparcar, tuberías, varios camiones, moto, policía, neveras, hielo y curling. Y entre uno y otro, un minijuego corto que va cambiando. Después empieza otra vuelta, más difícil.
8. **Dejar al jefe.** Con el pedido 12 hecho, la deuda pagada y 3.000 €, compras tu almacén y te llevas un camión nuevo.

Si la carga se te cae tres veces o tienes un accidente grave, repites el pedido, pero conservas lo ganado.

## Controles

| En el almacén | Móvil | PC |
|---|---|---|
| Moverse | Cruz de flechas o arrastrar el dedo | Flechas o WASD |
| Coger y soltar un palet | Botón Subir/Bajar | Espacio |
| Girar un palet cruzado | Botón Girar | R |
| Precintar un palet | Dejarlo en los flejes | Dejarlo en los flejes |
| Arreglar el suelo | Mantener el mismo botón | Mantener Espacio |
| Enderezar la carga | Mantener Inclinar y deslizar a los lados | Q / E |

| En la carretera | Móvil | PC |
|---|---|---|
| Ir hacia ese lado de la pantalla | Palanca redonda de la izquierda | Flechas, WASD o mantener el botón izquierdo del ratón |
| Frenar | Botón FRENAR | Espacio o botón derecho del ratón |
| Marcha atrás | Mantener FRENAR, ya parado | Mantener Espacio o el botón derecho, ya parado |
| Coger y colgar el teléfono | Botón verde y botón rojo | E y Q |
| Elegir respuesta | Tocarla | 1, 2 y 3 |

En Opciones se puede cambiar a "Conducir: volante", con izquierda y derecha del camión y pedales.

La pausa está arriba a la derecha, en Esc o en Start. Desde ella se vuelven a ver los controles.

**Con mando** (nombres de Xbox): palanca o cruceta para moverse y conducir, LT para frenar y dar marcha atrás, A para coger, soltar, frenar y aceptar, X para girar un palet, LB y RB para enderezar la carga, RB para coger el teléfono y LB para colgar, X, Y y B para contestar, Y para plantarse en la torre, B para volver en los menús y Start para la pausa.

## Abrirlo en Godot

Hace falta Godot 4.7.

1. Clona el repositorio:

   ```
   git clone https://github.com/HEO-80/Alex_Trucker.git
   ```

2. En Godot, pulsa **Importar** y elige `project.godot`.
3. Pulsa F5 para jugar. Con F1, o el botón PRUEBAS del menú, se entra directo en cualquier minijuego, sin tocar tu partida.

Para exportar a la web, con las plantillas de exportación instaladas:

```
mkdir -p build/web
godot --headless --path . --export-release Web build/web/index.html
```

Comprime el contenido de `build/web`, con `index.html` en la raíz del zip, y súbelo a itch.io como proyecto HTML.

Para pasar las pruebas automáticas:

```
godot --headless --path . res://pruebas/pruebas.tscn
```

## Progreso

| Parte | Estado |
|---|---|
| Menú, partidas, opciones, estadísticas y créditos | Hecho |
| Introducción, primer trayecto y accidente | Hecho |
| Cargar y descargar, con traspaleta y con toro | Hecho |
| Viaje con tráfico, animales y carreteras cortadas | Hecho |
| Cobro, deuda y méritos | Hecho |
| Tienda | Hecho |
| Dejar al jefe y comprar el almacén pequeño | Hecho |
| Trabajar en tu almacén: guardar palets, estanterías, ayudante y máquinas | A medias: solo la sala vacía y el camión nuevo |
| Almacén mediano, almacén grande y avión, puerto y barco | Pendiente |
| Llamadas y policía | Hecho |
| Varios camiones a la vez en el muelle | Hecho |
| Habilidad: llevar 2 y 3 palets con el toro | Hecho |
| Film y retractiladora | Hecho |
| Reto de La Torre | Hecho |
| Cambio de batería y almacén de las estanterías (en RETOS) | Hecho |
| La avería, El paquete urgente en moto y Marcha atrás | Hecho |
| Camiones de la competencia | Hecho |
| Neveras, carretera helada y curling | Hecho |

Más detalle:

- [Diseño y progresión](docs/progresion.md)
- [Cambios por fechas](docs/CAMBIOS.md)
- [Imágenes](docs/imagenes.md)

## Créditos

- **Idea original y autor:** Nacho Comeras
- **Creador del juego, coautor del diseño y desarrollo:** Héctor Eduardo Oviedo ([HEO-80](https://github.com/HEO-80))
- **Imágenes:** generadas con IA y preparadas para el juego
- **Música:** bombinsound, zec53, nickpanek y alex-morgan
- **Sonidos:** audley_fergine, floraphonic, freesound_community, koiroylers, liecio, oxidvideos, pwlpl y spinopel
- **Fuente:** Jersey 20

Hecho con [Godot Engine](https://godotengine.org).
