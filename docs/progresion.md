# Alex Trucker: progresión y economía

Idea original del juego: Nacho Comeras. Progresión y desarrollo: Héctor Eduardo Oviedo.

Alex empieza como novato cargando el camión de otro y acaba con su propio almacén. Este documento recoge cómo crece el juego. Lo marcado como **(propuesta)** está por confirmar con Héctor.

## Introducción

Dura un par de minutos. Sustituye a la escena inicial de `diseno.md`.

1. **Oficina o patio.**
   - JEFE: "¡Ah, así que tú eres el nuevo recluta! ¡Pues ya era hora! Uno se me ha puesto malo y hay que llevar un pedido superurgente. El camión ya está cargado: solo tienes que llevarlo."
   - ALEX (pensando): "Vale, Alex, tranquilidad. Es solo conducir un camión... ¿Qué podría salir mal?"
2. **Trayecto corto.** El jugador aprende a acelerar, frenar y cambiar de carril.
3. **La lía.** Cuando ya controla el camión, se cruza un animal. Alex frena, se abren las puertas y las cajas acaban por toda la carretera. Pasa siempre, haga lo que haga el jugador. El animal sale ileso.
4. **Bronca.**
   - JEFE: "¡Aaah! ¡Si es que eres un inútil! Ahora me vas a pagar todos los desperfectos hasta que recupere lo que he perdido."
   - Aparece la deuda en pantalla: 5.000 € **(propuesta)**.
   - JEFE: "Antes de que vuelvas a tocar un volante, necesito que demuestres que sabes cargar el camión sin hacer una torre de Pisa. Toma las llaves de la traspaleta. La carga está en el muelle 3. Y Alex... intenta que la mercancía llegue en una sola pieza, ¿vale?"
5. Empieza la pantalla 1.

## La deuda

- Parte de lo que gana Alex va a pagar la deuda.
- Los desperfectos y las multas la aumentan.
- Al pagarla entera, puede ahorrar para su propio camión.

## Los viajes

La carretera se ve en cenital de tres cuartos. Cada recorrido se monta con piezas (rectas, curvas, cruces y rotondas, de 2 y de 4 carriles) y puede ir en cualquier dirección. La cámara sigue al camión y se adelanta un poco hacia donde va, para ver venir los obstáculos. Los viajes empiezan cortos y se alargan, sin llegar a hacerse pesados.

| Viaje | Qué aparece |
|---|---|
| Cortos | Tráfico, baches, aprender a adelantar |
| Medios | Piquetes que cortan el paso |
| Largos | Camiones de la competencia que cierran el paso; hay que adelantar en dirección contraria |
| Contrarreloj | La policía da el alto. Parar cuesta tanto tiempo que no se llega; escapar permite llegar, pero la multa se suma a la deuda |

**Se cruzan según la zona:**

- Ciudad: abuelas, niños, perros
- Pueblo: abuelas, niños, gallinas
- Campo y montaña: ovejas, vacas, jabalíes

**Regla:** a personas y animales nunca se les atropella. Se esquivan o se frena; si el camión llega demasiado cerca, se apartan de un salto y protestan. El riesgo está en que el frenazo o el volantazo mueven la carga y rompen cajas. A los coches, camiones y policía sí se les puede embestir, con daños que se pagan.

## El ciclo del juego

**Hecho ya:** cargar, viajar a un destino al azar, descargar, cobrar y otro pedido más difícil, sin fin. El toro se compra en la tienda. A la tercera caída de carga, despido; con un accidente grave, game over: se repite el pedido y se conserva lo ganado. Faltan elegir palet, ordenar cajas y los flejes.

1. Llega un pedido: qué cajas, cuántas y en qué va (camión o avión).
2. Alex elige el palet y ordena las cajas para que quepan todas las posibles.
3. Asegura la carga con flejes.
4. La mueve y la carga sin que se caiga.
5. Cobra según cantidad, tiempo, espacio aprovechado y cajas rotas.
6. Gasta el dinero en mejoras y pasa al siguiente pedido.

Objetivo constante: **la mayor cantidad posible, en el menor tiempo y espacio.**

## Habilidad

- Alex gana habilidad al trabajar bien.
- Cuanta más tiene, menos se mueve el medidor de equilibrio y menos se le caen las cajas.
- **(propuesta)** Sube con cada palet entregado sin caídas. Nunca quita el riesgo del todo: como mucho, reduce el balanceo a la mitad.

## Cajas

Cuatro tipos, cada vez más duros. Al principio solo está el primero; los demás se compran. Si se carga demasiado peso encima, las de abajo se rompen.

| Tipo (nombres: propuesta) | Aguante |
|---|---|
| 1. Cartón simple | Poco: se rompe con peso o al caer |
| 2. Cartón reforzado | Medio |
| 3. Plástico | Alto: solo se rompe en caídas fuertes |
| 4. Metálica | No se rompe |

Si la carga cae sin flejes, las cajas se esparcen por el suelo y hay que recogerlas.

## Medidas

Todo encaja en una cuadrícula en la que cada casilla son 10 cm. Las medidas ya vienen configuradas; el jugador decide cómo colocar y girar las cajas.

| Palet | Casillas | Va en |
|---|---|---|
| Europeo (120 x 80 cm) | 12 x 8 | Camión |
| Americano (120 x 100 cm aprox.) | 12 x 10 | Camión |
| Aéreo (318 x 244 cm aprox.) | 31 x 24 | Avión |

| Caja | Casillas | Por capa en europeo | Por capa en americano |
|---|---|---|---|
| Grande (60 x 40 cm) | 6 x 4 | 4 | 5 |
| Mediana (40 x 30 cm) | 4 x 3 | 8 | 10 |
| Pequeña (30 x 20 cm) | 3 x 2 | 16 | 20 |

Esas cantidades llenan la capa entera. En el americano, la grande y la mediana solo llegan al máximo si se giran algunas: ahí está el puzle.

## Flejes

- **A mano:** sujetan la carga y evitan que las cajas se esparzan si se cae. Cuestan tiempo y dinero.
- **Máquina de flejes:** hace lo mismo mucho más rápido. Se compra.

## Ayudante y herramientas

- **Ayudante:** se contrata y ayuda a poner flejes, ordenar cajas y demás tareas. Tiene un coste.
- **Herramientas de almacén:** se compran y mejoran el trabajo. La lista está por decidir.

## Dinero

- Todo tiene coste y producción: cajas, flejes, ayudante, máquinas.
- Cuanto más contento está el jefe, más paga.
- **(propuesta)** El jefe se contenta con entregas a tiempo, palets bien llenos y pocas roturas.
- Es dinero del juego, no dinero real.

## De empleado a jefe

1. Trabaja para el jefe
2. Su propio camión
3. Su propio almacén
4. Su propio muelle
5. Su propio hangar, para la carga aérea

El orden de los pasos 2 a 5 es **(propuesta)**.

## Del jefe a tu almacén (ideas de Héctor, 26-12-2026)

Todavía sin programar. Los números y lo marcado como **(propuesta)** están por decidir.

### Primera etapa: con el jefe

- El juego va por días. En cada día da tiempo a hacer varias cosas que dan dinero: cargar, llevar el camión o las dos.
- La deuda se descuenta cada cierto tiempo de lo que se va ganando.
- Con lo que queda se compran mejoras en la tienda.
- Al final se tiene todo y la deuda desaparece. Entonces se puede comprar un almacén.

### Segunda etapa: tu propio almacén

- Se empieza de cero: lo comprado antes era del otro jefe.
- Hay que volver a comprar el toro, los palets, el precinto y lo demás.
- Se puede contratar a alguien y pagarle un sueldo para que haga el trabajo.
- Al principio el sueldo se come casi todo el beneficio y conviene trabajar uno mismo. A la larga sale mejor gestionar.
- Cada uno elige: trabajar, gestionar o las dos cosas.

### Para qué sirve cada mejora

- Tener menos accidentes
- Ir más rápido
- Que los trabajadores estén más contentos

### Los clientes

Cuanto mejor y más rápido se trabaja, más llaman. Si se tarda, llaman menos.

### Por decidir

- Cuánto dura un día y cuánto se descuenta de la deuda
- Cuánto cobra un trabajador y cómo de bien trabaja
- Qué hace cada producto de la tienda

## Puntuación por pedido

Suma: cajas entregadas, espacio aprovechado del palet (en %), tiempo que sobra y capas bien completas. Resta: cajas rotas. De una a tres estrellas.

## Menús

- **Compra:** cajas, flejes, máquinas, herramientas, ayudante y, después, camión, almacén, muelle y hangar.
- **Estadísticas:** cajas movidas, rotas, dinero ganado, mejor aprovechamiento, mejor tiempo y habilidad.
- **Online:** por decidir si es una clasificación o jugar con otros a la vez.

## Fases

Cada fase se prueba y tiene que ser divertida antes de empezar la siguiente.

1. **Mover y cargar:** menú, introducción con el primer trayecto y pantalla 1 (traspaleta y toro).
2. **Montar el palet:** tipos y medidas de cajas y palets, peso, roturas, cajas esparcidas y flejes a mano.
3. **Dinero y viajes:** cobrar, pagar la deuda, viajes con tráfico, piquetes, competencia y policía, menú de compra, habilidad, humor del jefe, estadísticas y guardado.
4. **Ayuda:** máquina de flejes, ayudante y herramientas.
5. **Resto de la historia:** pantallas 2, 3 y 4 de `diseno.md`, conectadas con los pedidos.
6. **Negocio propio:** camión, almacén, muelle, hangar y palets aéreos.
7. **Online.**
