# Alex Trucker: diseño y progresión

Idea original del juego: Nacho Comeras. Progresión y desarrollo: Héctor Eduardo Oviedo.

Alex empieza como novato cargando el camión de otro y acaba con sus propios almacenes. Este es el diseño vigente. `diseno.md` es el documento original de Nacho: de ahí salen los diálogos y las pantallas de hielo. Si se contradicen, vale este.

Estados: **hecho**, comprobado en el juego el 27-12-2026; **a medias**; **pendiente**. Los números que ya están en el juego se cambian en `scripts/ajustes.gd` y en `datos/`; aquí van los importantes.

## Resumen

| Parte | Estado |
|---|---|
| Introducción, primer trayecto y accidente | Hecho |
| Parte 1: ciclo de pedidos | Hecho |
| Parte 1: tienda | Hecho, pero casi nada compensa: falta equilibrarla |
| Méritos y barra de meta | Hecho |
| Dejar al jefe y comprar el almacén pequeño | Hecho. Falta el fondo de la oficina |
| Puertas del muelle con otros camiones | Pendiente |
| Palets girados que hay que enderezar | Pendiente |
| Habilidad de Alex | A medias: el dato existe, pero nunca cambia |
| Parte 2, pequeño | A medias: camión nuevo y sala vacía |
| Parte 2, mediano, grande y puerto | Pendiente |
| Policía y camiones de la competencia | Pendiente |
| Pantallas de neveras y hielo de `diseno.md` | Pendiente |
| Montar el palet caja a caja | Pendiente |
| Online | Pendiente |

## Introducción

**Hecho.** Dura un par de minutos.

1. **En el patio.**
   - JEFE: "¡Ah, así que tú eres el nuevo recluta! ¡Pues ya era hora! Uno se me ha puesto malo y hay que llevar un pedido superurgente. El camión ya está cargado: solo tienes que llevarlo."
   - ALEX (pensando): "Vale, Alex, tranquilidad. Es solo conducir un camión... ¿Qué podría salir mal?"
2. **Trayecto corto.** Se aprende a acelerar, frenar y cambiar de carril.
3. **La lía.** Se cruza un animal, Alex frena, se abren las puertas y las cajas acaban por la carretera. Pasa siempre. El animal sale ileso.
4. **Bronca.**
   - JEFE: "¡Aaah! ¡Si es que eres un inútil! Ahora me vas a pagar todos los desperfectos hasta que recupere lo que he perdido."
   - Nace la deuda: 5.000 €.
   - JEFE: "Antes de que vuelvas a tocar un volante, necesito que demuestres que sabes cargar el camión sin hacer una torre de Pisa. Toma las llaves de la traspaleta. La carga está en el muelle 3. Y Alex... intenta que la mercancía llegue en una sola pieza, ¿vale?"

# Parte 1: empleado

Solo cargar y llevar. La meta es pagar la deuda y ahorrar para el almacén pequeño, en 15 a 20 pedidos. Aquí no hay almacenes propios, estanterías, baterías ni ayudante.

## El pedido

**Hecho.** Cargar, viajar a un destino al azar, descargar, cobrar y otro pedido más difícil. Se carga donde se acaba de descargar.

- El primero tiene 5 palets. Después, 6 con la traspaleta y de 7 a 10 con el toro.
- Suben los palets altos, los huecos, el largo del camino y el tráfico. A partir del pedido 11 ya casi no cambia nada.
- A la tercera caída de carga en un pedido, despido: se repite el pedido. Con un accidente grave, igual. Lo ganado se conserva.
- Si se acaba el tiempo, se repite solo esa parte y se pierde el mérito de llegar a tiempo.

## El muelle

**Hecho:**

- **Rampa:** única entrada al camión.
- **Suelo:** baches y huecos. El suelo es del almacén: sigue igual entre descargar y volver a cargar.
- **Placas:** 2 de madera y 1 de metal en cada almacén. La madera se rompe si pasa el toro.
- **Explicaciones:** cuatro carteles la primera vez. Se pueden saltar y volver a ver.

**Pendiente, decidido por Héctor:**

- **Las puertas de los lados del camión son de otros camiones, no pasos a otro muelle ni a otra sala.** Ahora parecen pasillos, el rótulo "MUELLE 3" está en la puerta de al lado y el puesto de flejes tapa una. Tienen que verse otros camiones o la persiana bajada, y el rótulo tiene que ir en la puerta del camión que se carga.

## Los palets

**Hecho:**

| Tipo | Cómo es |
|---|---|
| Estándar | Normal |
| Alto | Muy inestable. No se le puede poner nada encima |
| Pesado | Estable y lento. No puede ir encima de cajas. Viene ya precintado |

- **Equilibrio:** acelerones, giros y baches mueven la carga. Se corrige inclinando.
- **Apilar:** con la traspaleta no se puede. Con el toro, dos de alto. La retráctil y las demás máquinas que suben la carga también podrán, en la parte 2.
- **Cajas desordenadas:** los palets salen con las cajas sueltas y mal puestas. Se queda así: es parte del trabajo.
- **Flejes:** se precinta a mano o con la máquina. Un rollo da para 10 palets y el primero es de regalo. Un palet suelto se puede cargar, y hasta ponerle otro encima, pero por el camino se rompen cajas.

**Pendiente, decidido por Héctor:**

- **Palets mal colocados:** lo normal es que el palet vaya en su posición correcta. Algunos saldrán girados y habrá que darles la vuelta antes de cargarlos. Falta decidir con qué se giran y qué pasa si se cargan mal.

## Las cajas

**Hecho.** Antes de cada pedido se elige con cuáles se carga, entre las compradas. Cada tipo se compra una vez.

| Caja | En la carretera | Si cae suelta | Traspaleta |
|---|---|---|---|
| Cartón | Aguanta poco | Se rompen todas | Normal |
| Reforzado | La mitad de daño | La mitad | Normal |
| Plástico | Solo con golpes fuertes | Una de cada cuatro | Normal |
| Metálica | No se rompe | Ninguna | Al 75 % |

## El viaje

**Hecho:**

- Carretera por piezas en cualquier dirección, con tráfico, adelantamientos y baches.
- Frenazos, baches, golpes y curvas rápidas rompen cajas, sobre todo en los palets sueltos.
- Se cruzan personas y animales: en el pueblo, niños, abuelas, perros y gallinas; en el campo, vacas, ovejas y jabalíes. El gato y el alce esperan su dibujo.
- **A personas y animales nunca se les atropella:** se apartan, y el frenazo mueve la carga.
- Piquetes que cortan la carretera y obligan a buscar otro camino: uno desde el pedido 2 y dos desde el 7.
- Un golpe cuesta 50 € y suele romper una caja. De frente y rápido, fuera de tu carril, es accidente grave.
- Al llegar se abren las puertas y se ve cada palet.

**Fallo conocido:** al salirse al carril contrario, el camión no vuelve solo al suyo y puede acabar en un choque de frente.

**Pendiente:**

- Camiones de la competencia que cierran el paso.
- La policía da el alto. Parar cuesta tanto tiempo que no se llega; escapar permite llegar, pero la multa se suma a la deuda.

## El cobro y la deuda

**Hecho.** Se cobra una vez, al descargar. La rapidez cuenta solo en el viaje. La mitad del cobro va a la deuda, en cada viaje. Las multas que no se pueden pagar la aumentan. La primera vez, el jefe explica cada línea.

| Ejemplo | Euros |
|---|---|
| 5 palets entregados | +250 |
| Rapidez: te han sobrado 40 s | +80 |
| 3 cajas rotas | -60 |
| Total del viaje | 270 |
| Pago de la deuda (la mitad) | -135 |
| Para ti | 135 |
| Deuda pendiente | 4.865 |

Cada palet paga 50 € en el primer pedido y 3 € más en cada uno, hasta 120 €.

## La tienda

**Hecho.** Cada ficha dice para qué sirve, si se puede comprar y, si no, por qué. Siempre pide confirmar.

| Producto | Precio | Qué hace |
|---|---|---|
| Rollo de fleje | 40 € | 10 palets precintados |
| Máquina de flejes | 500 € | Precinta sola y más rápido |
| Cartón reforzado | 600 € | Se rompe la mitad |
| Herramientas | 700 € | Arregla baches y huecos para siempre |
| Plástico | 900 € | Solo se rompe con golpes fuertes |
| Toro | 1.100 € | Apila: más palets por pedido |
| Metálica | 1.800 € | No se rompe, pero pesa |
| Almacén pequeño | 3.000 € | Fin de la parte 1. Pide la deuda pagada |

Camión y muelle no se venden: el camión lo regala el jefe y cada almacén trae sus puertas.

## Méritos y meta

**Hecho:**

- Tres méritos posibles por pedido: a tiempo, sin roturas y con todo precintado.
- A los 6, 14, 24 y 36 se abren pedidos que pagan un 10, 20, 30 y 40 % más por palet.
- Una barra, en el cobro y en la tienda, enseña lo siguiente que conseguir y cuánto falta.

## Habilidad

**A medias.** Multiplica lo que se mueve la carga, pero vale siempre 1. La idea es que suba al trabajar bien. Por decidir: cuánto, y si como mucho reduce el balanceo a la mitad.

## Dejar al jefe

**Hecho**, con el fondo de la introducción en lugar de la oficina.

- Se pierde lo comprado: cajas, flejes, herramientas y máquinas. Se queda en su almacén.
- Se conservan el dinero que sobra, los méritos y la habilidad. Se avisa antes de confirmar.
- El jefe se despide con el texto de `diseno.md`, sin la parte de Suiza, y regala el camión nuevo.

# Parte 2: por tu cuenta

Etapas, por orden. Al pasar de una a otra no se pierde nada.

| Etapa | Qué trae | Estado |
|---|---|---|
| Pequeño | Camión propio, guardar palets, estanterías, ayudante, elevadora, toro y baterías | A medias: camión y sala vacía |
| Mediano | Retráctil, retractiladora, más pisos y varios pedidos a la vez | Pendiente |
| Grande | Trilateral, lateral y envíos en avión | Pendiente |
| Puerto | Contenedores y envíos en barco | Pendiente |

**Hecho:** el camión nuevo mueve menos la carga. Se carga siempre en el muelle propio, que no tiene baches ni huecos, y la vuelta es automática. La sala se puede recorrer, pero no sirve para nada todavía.

Todo lo que sigue está **pendiente**. Los números son para empezar a probar.

## Almacenes

Cada almacén es una sala para guardar, vista desde arriba y unida al muelle. El camión se carga en el muelle.

| Almacén | Estanterías | Camiones a la vez en el muelle |
|---|---|---|
| Pequeño | 4 | 1 |
| Mediano | 12 | 2 |
| Grande | 24 | 4 |

- La escala es la misma en los tres. En el grande, la cámara sigue a Alex.
- **Guardar palets:** los clientes pagan en cada viaje por cada palet guardado. Con más sitio se aceptan pedidos más grandes y varios a la vez.

## Estanterías

- Una en cada rectángulo amarillo completo, de 2 palets de ancho.
- Se compran por pisos, que se montan unos encima de otros, hasta 5.
- Si una estantería alta tapa a Alex, se vuelve medio transparente.

## Máquinas

| Máquina | Alturas | Energía | Cómo es |
|---|---|---|---|
| Traspaleta | Solo suelo | Se enchufa | La de siempre |
| Elevadora | 2 | Se enchufa | Barata y lenta. Alex va andando |
| Toro | 3 | Se enchufa | Necesita pasillo ancho |
| Lateral | 3 | Batería | Se mueve de lado. Para tubos y tablones, que no caben en un palet normal |
| Retráctil | 4 | Batería | Gira en menos sitio |
| Trilateral | 5 | Batería | Coge a los dos lados sin girar: caben más estanterías |

**Retractiladora:** envuelve el palet en film mientras se sigue trabajando y protege más que los flejes. Un rollo da para 20 palets.

## Baterías

- Todas las máquinas eléctricas gastan batería, y se ve en pantalla.
- Hay una zona con cargadores, baterías cargadas (luz verde) y gastadas (luz roja). Se pueden comprar de repuesto.
- Las de lateral, retráctil y trilateral se cambian con el toro: sin él no se pueden comprar.
- A cero, la máquina va muy lenta, pero no se para: así nunca se bloquea la partida.

## Ayudante

Precinta los palets que se dejan en los flejes y recoge las cajas del suelo. Cobra un poco en cada viaje.

## Avión y barco

- **Avión:** palets mucho más grandes, asegurados con red. Son los pedidos que mejor pagan.
- **Barco:** contenedores, desde el puerto.

## Por decidir

- Cuánto paga cada palet guardado y de dónde salen.
- Si el suelo cuenta como primera altura.
- Si el protector de estanterías es decorado o se compra.
- Si el mediano y el grande piden algo más que dinero.
- Por dónde se pasa del muelle a la sala. Ahora, por los dos lados.

# Ideas sin fecha

- **Las pantallas 3 y 4 de `diseno.md`:** neveras, carretera helada y curling. Conectadas con los pedidos. Ya están sus imágenes: 35, 36 y 37.
- **Montar el palet caja a caja**, como un puzle, en una cuadrícula de casillas de 10 cm:

| Palet | Casillas |
|---|---|
| Europeo | 12 x 8 |
| Americano | 12 x 10 |
| Aéreo | 31 x 24 |

| Caja | Casillas | Por capa en europeo | Por capa en americano |
|---|---|---|---|
| Grande | 6 x 4 | 4 | 5 |
| Mediana | 4 x 3 | 8 | 10 |
| Pequeña | 3 x 2 | 16 | 20 |

- **Días de trabajo**, con varias tareas en cada uno.
- **Trabajadores con sueldo:** al principio conviene trabajar uno mismo; a la larga, gestionar.
- **Clientes** que llaman más si se trabaja bien y menos si se tarda.
- **Online:** clasificación o jugar con otros, por decidir.
