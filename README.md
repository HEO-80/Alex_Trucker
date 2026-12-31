<div align="center">

# 🚚 Alex Trucker

**Carga el camión sin tirar los palets, conduce a contrarreloj, cobra y paga la deuda.**

[**▶ JUGAR GRATIS EN EL NAVEGADOR**](https://heo-80.itch.io/alex-trucker)

PC y móvil · teclado, mando o pantalla táctil · sin instalar nada

![Menú principal](docs/capturas/readme_menu.jpg)

</div>

Alex tiene 24 años y es su primer día de camionero. La lía en el primer viaje y el jefe se lo cobra: hay que trabajar hasta pagar la deuda y, después, montárselo por su cuenta.

Es un arcade 2D en pixel art, hecho con Godot. **Está en desarrollo:** si lo pruebas, abre un [issue](https://github.com/HEO-80/Alex_Trucker/issues) o deja un comentario en itch.io y cuéntanos qué te ha gustado, qué no se entiende y dónde te has atascado.

## Cómo es

| Carga el camión | Salva la carretera |
|---|---|
| ![Alex lleva un palet con el toro](docs/capturas/readme_toro.jpg) | ![El camión entre tractores y un jabalí](docs/capturas/readme_carretera.jpg) |
| Precinta los palets, esquiva los agujeros y mantén el equilibrio. | Curvas rápidas, frenazos y baches rompen cajas. Y se cruza de todo. |
| **Vacía y llena varios camiones** | **Contesta al móvil, si te atreves** |
| ![Muelle con tres camiones y palets numerados](docs/capturas/readme_muelle.jpg) | ![Llamada entrante mientras se conduce](docs/capturas/readme_movil.jpg) |
| Cada palet lleva escrito a qué camión va, y cada camión tiene su tiempo. | El jefe puede cambiar la entrega. Si te ve la policía, te persigue. |

### Y entre pedido y pedido, de todo

| El paquete urgente | La Torre | La avería |
|---|---|---|
| ![Alex salta una rampa en moto](docs/capturas/readme_moto.jpg) | ![Torre de ocho cajas junto al toro](docs/capturas/readme_torre.jpg) | ![Puzle de tuberías](docs/capturas/readme_averia.jpg) |
| **Carretera helada** | **Curling de neveras** | **El almacén** |
| ![El camión derrapa en la nieve](docs/capturas/readme_helada.jpg) | ![Una nevera apunta a las dianas](docs/capturas/readme_curling.jpg) | ![Estanterías con palets por preparar](docs/capturas/readme_estanterias.jpg) |

## Qué se puede jugar ya

La primera parte entera, en la que Alex trabaja para el jefe, y la entrada a su primer almacén.

1. **Cargar.** Tapa los huecos con las placas, precinta los palets y súbelos al camión por la rampa antes de que acabe el tiempo. Alex anda por la nave, se sube y se baja de las máquinas y las deja donde quiere.
2. **Viajar.** Cada pedido tiene su camino, con tráfico, animales, piquetes y atajos de tierra, más cortos pero con hoyos.
3. **Descargar y cobrar.** La mitad de lo que ganas paga la deuda. El resto es tuyo.
4. **Mejorar.** En la tienda hay traspaleta eléctrica, dos toros, cajas más duras, herramientas, minimapa y mejoras del camión.
5. **Sorpresas.** Son 12 pedidos, cada uno con lo suyo: una avería, aparcar marcha atrás, la torre, la policía, la moto, el muelle lleno, la competencia, las neveras, el hielo y el curling. Entre uno y otro, un minijuego corto. Después empieza otra vuelta, más difícil.
6. **Dejar al jefe.** Con el pedido 12 hecho, la deuda pagada y 3.000 €, compras tu almacén y te llevas un camión nuevo.

![La tienda, con máquinas y cajas](docs/capturas/readme_tienda.jpg)

Si la carga se te cae tres veces o tienes un accidente grave, repites el pedido, pero conservas lo ganado.

## Lo último

- Alex, el toro y las traspaletas, nuevos: salen de modelos 3D y giran en 64 direcciones.
- Alex se baja de las máquinas, anda por la nave y cambia la batería del toro.
- Las traspaletas se llevan tirando de ellas, y hay una eléctrica que apila.
- Los camiones llegan poco a poco: uno, dos y hasta tres a la vez.
- Bosque alrededor de la carretera y tiempos más ajustados.
- Teclado en pantalla para el mando y el móvil, y borrar partidas.

La lista completa está en [Cambios por fechas](docs/CAMBIOS.md).

## Controles

| En el almacén | Móvil | Teclado | Mando (Xbox) |
|---|---|---|---|
| Moverse | Palanca de la izquierda o arrastrar el dedo | Flechas o WASD | Palanca o cruceta |
| Subir las palas | Botón Subir/Bajar | Espacio | A |
| Bajar las palas | Botón Subir/Bajar | X | B |
| Subirse y bajarse de la máquina | Botón Bajarse | F | Y |
| Girar un palet cruzado | Botón Girar | R | X |
| Enderezar la carga | Mantener Inclinar y deslizar | Q / E | LB / RB |
| Ir despacio | Palanca a medias | Mantener C | Palanca a medias |

Para precintar un palet, basta con dejarlo en los flejes.

| En la carretera | Móvil | Teclado y ratón | Mando (Xbox) |
|---|---|---|---|
| Ir hacia ese lado de la pantalla | Palanca de la izquierda | Flechas, WASD o botón izquierdo | Palanca o cruceta |
| Acelerar | Botón ACELERAR | Al pulsar hacia un lado | Al mover la palanca |
| Frenar; ya parado, marcha atrás | Botón FRENAR | Espacio o botón derecho | LT |
| Coger y colgar el teléfono | Botón verde y botón rojo | E y Q | RB y LB |
| Elegir respuesta | Tocarla | 1, 2 y 3 | X, Y y B |

La pausa está arriba a la derecha, en Esc o en Start, y desde ella se vuelven a ver los controles. En Opciones se puede cambiar a "Conducir: volante".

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
| Trabajar en tu propio almacén, con ayudante y más máquinas | A medias: solo la sala vacía y el camión nuevo |
| Almacén mediano, almacén grande y avión, puerto y barco | Pendiente |
| Llamadas y policía | Hecho |
| Varios camiones a la vez en el muelle | Hecho |
| Habilidad: llevar 2 y 3 palets con el toro | Hecho |
| Film y retractiladora | Hecho |
| Reto de La Torre | Hecho |
| Alex a pie y cambio de batería | Hecho |
| Trabajos del almacén: descargar, guardar, preparar y traer palets | Hecho |
| Almacén de las estanterías, niveles 1 y 2 (en RETOS) | Hecho |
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
