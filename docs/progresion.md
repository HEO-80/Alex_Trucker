# Alex Trucker: diseño y progresión

Idea original del juego: Nacho Comeras. Progresión y desarrollo: Héctor Eduardo Oviedo.

Alex empieza como novato cargando el camión de otro y acaba con sus propios almacenes. Este es el diseño vigente. `diseno.md` es el documento original de Nacho: de ahí salen los diálogos y las pantallas de hielo. Si se contradicen, vale este.

Estados: **hecho**, comprobado en el juego el 27-12-2026; **a medias**; **pendiente**. Los números que ya están en el juego se cambian en `scripts/ajustes.gd` y en `datos/`; aquí van los importantes.

## Resumen

| Parte | Estado |
|---|---|
| Introducción, primer trayecto y accidente | Hecho |
| Parte 1: ciclo de pedidos | Hecho |
| Parte 1: tienda | Hecho. Comprar compensa |
| Vueltas de 12 pedidos: ningún minijuego se repite hasta que han salido todos | Hecho |
| Llamadas, cambios de entrega, excusas y policía | Hecho |
| Novia, amigos y ánimo de Alex | Hecho |
| Reto de La Torre | Hecho |
| La avería, puzle de tubos | Hecho |
| El paquete urgente, en moto | Hecho |
| Marcha atrás, aparcar en el muelle | Hecho |
| Mejoras del camión en la tienda | Hecho |
| Alex a pie: bajarse, andar y cambiar de máquina | Hecho. Falta que Héctor lo pruebe |
| Cambio de batería del toro, a pie y con cualquier máquina | Hecho. Falta que Héctor lo pruebe |
| El almacén de las estanterías, niveles 1 y 2 | Hecho, solo en PRUEBAS y RETOS. Falta que Héctor lo pruebe |
| El almacén de las estanterías, niveles 3 y 4 | Pendiente, parte 2 |
| Árboles, matorrales y caminos de tierra | Hecho. Falta que Héctor lo pruebe |
| Versión web | Hecho. Falta probarla en un móvil de verdad |
| Versión Android | A medias: APK de pruebas sin instalar. Falta la clave de firma |
| Méritos y barra de meta | Hecho |
| Dejar al jefe y comprar el almacén pequeño | Hecho |
| Puertas del muelle con otros camiones | Hecho |
| Palets cruzados que hay que enderezar | Hecho |
| Habilidad de equilibrio: 2, 3 y 4 palets juntos con el toro | Hecho |
| Muelle lleno: vaciar y llenar varios camiones | Hecho |
| La nave: antesala, sala de máquinas y almacén mediano | Hecho. Falta que Héctor la pruebe |
| Traspaleta eléctrica | Hecho. Falta que Héctor la pruebe |
| Giro sin saltos de toros y traspaletas | Hecho, con los dibujos en 3D. Falta que Héctor lo pruebe |
| Traspaletas y Alex sacados de un modelo 3D | Hecho: son los del juego, también el Alex del toro. Los de antes están en `arte_original/traspaletas_antiguas/`. Falta que Héctor lo pruebe |
| Toro en 64 direcciones, sacado de un modelo 3D | Hecho: es el toro del juego. Los de antes están en `arte_original/toro_antiguo/` |
| Trabajos del almacén: descargar, guardar, preparar y traer palets | Hecho. Falta que Héctor los pruebe |
| Tres sitios de descarga distintos, cada uno con su minijuego | Pendiente. Ahora es siempre el mismo |
| Film transparente y retractiladora | Hecho |
| Parte 2, pequeño | A medias: camión nuevo y sala vacía |
| Parte 2: personal, mediano, grande y puerto | Pendiente |
| Parte 3 y final | Pendiente |
| Camiones de la competencia | Hecho, versión sencilla |
| Neveras, carretera helada y curling | Hecho, versión sencilla |
| Mando | Hecho. Falta probarlo a mano |
| Menú de PRUEBAS, con los minijuegos. No sale en lo que se publica | Hecho |
| Final: "Continuará" y pedidos sueltos | Hecho |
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

Solo cargar y llevar. La meta es pagar la deuda y ahorrar para el almacén pequeño, en 12 pedidos. Aquí no hay almacenes propios, estanterías, baterías ni ayudante.

## Las vueltas de 12 pedidos

**Hecho.** Cada pedido trae un minijuego y **ninguno se repite hasta que han salido todos**. Se carga y se conduce igual que siempre, salvo en el de la moto, que sustituye a la carga y al viaje. El reparto está en `scripts/vueltas.gd` y los valores, en `scripts/ajustes.gd`.

| Pedido | Primera vuelta |
|---|---|
| 1 | Introducción, primer trayecto y traspaleta |
| 2 | La avería: la tubería |
| 3 | Marcha atrás. Primera llamada y primeros palets cruzados |
| 4 | La Torre. Dos camiones a la vez: vaciar el 1 y cargar el 2 |
| 5 | Contrarreloj con la policía: si se para, no se llega a tiempo. Mientras persigue, no hay tráfico. Otra vez dos camiones |
| 6 | El paquete urgente, en moto |
| 7 | Muelle lleno, con los tres |
| 8 | Piquete y el jefe cambia la entrega |
| 9 | Camiones de la competencia |
| 10 | Neveras por la cinta. Si se llena, la primera se cae |
| 11 | Carretera helada: derrapes, placas de hielo, nieve y camiones aparcados |
| 12 | Curling y despedida del jefe |

- **Los camiones, poco a poco:** primero se descarga y se carga uno; en el 4 y el 5, dos a la vez (`DOS_CAMIONES`); en el 7, los tres. Las partidas que ya iban por el 5 siguen con el orden de antes.
- **Segunda vuelta y siguientes:** salen todos otra vez, en otro orden, con el jefe o por su cuenta. La primera de una vuelta nunca es la última de la anterior. Neveras, hielo y curling van seguidos. El pedido 1 se repite como un pedido normal con más palets y carretera más larga.
- **Más difícil en cada vuelta**, hasta la cuarta, que es el tope: menos sitio al aparcar, más tubos, más palets en el muelle, menos tiempo en la moto y en la torre, más piquetes, más competencia, neveras más rápidas, más hielo y más golpes a la carga.
- **Paga más:** la segunda vuelta, alrededor de un 30 % más por pedido que la primera con las mismas compras. El viaje y los palets pagan un 30 % más en la segunda, un 45 % en la tercera y un 60 % desde la cuarta.
- **Llamadas y animales** salen en cualquier viaje. No cuentan como minijuego.
- **El jefe avisa** al volver al almacén de qué pasa hoy, desde el pedido 2. Frases en `datos/encargos.json`. Por su cuenta no avisa.
- **Partidas de antes:** siguen con los minijuegos que les falten y luego empiezan otra vuelta.
- **Curling:** se apunta, se elige la fuerza y se lanza cada nevera hacia tres dianas de 20, 30 y 50 puntos. Cada punto es 1 €. Nunca se pierde.
- **Neveras:** llega una cada 15 segundos, o cada 12 con el toro, y la cinta corre el doble que antes. No se precintan. Con la traspaleta son 6 y con el toro, 10, apiladas.

## Entre un pedido y el siguiente

**Hecho. Falta que Héctor lo pruebe.** El ritmo es siempre carga, descarga y minijuego. Nunca es mover más palets: eso ya es la rutina. Es `cortos.gd`.

- **La lista** (`CORTOS` en `ajustes.gd`): neveras, tuberías, La Torre y el paquete urgente. La batería se cambia cuando toca, como parte de la rutina.
- **Neveras:** llega un camión con 4 (`NEVERAS_CORTO`). Se descargan delante y después se lanzan al almacén, como en el curling. Si se sale entre medias, se sigue por el curling.
- **Por rondas:** ninguno se repite hasta que han salido los que se puede. La primera ronda sale en orden; desde la segunda se elige, si hay más de uno.
- Si el pedido ya trae uno propio, cuenta como jugado. Los de los dos pedidos siguientes se guardan para entonces. Nunca dos iguales seguidos.
- Después del paquete urgente se carga directamente: ya va en lugar de una carga.
- **Siempre dice por qué toca:** el jefe lo explica antes. Frases en `datos/encargos.json`, con `corto_` delante. Por su cuenta, lo dice el cuadro.
- **Saltar:** solo si ya ha salido alguna vez. No quita nada.
- **Estanterías:** desactivado con `corto_estanterias` en `ajustes.gd`, hasta que Héctor lo juegue.
- Se pueden repetir o dejar mal: el pedido sigue. Si sale bien, 20 € al cobrar.

### Los trabajos del almacén

**Fuera de la partida:** Héctor no quiere más carga y descarga entre pedidos. Siguen hechos y se juegan en PRUEBAS. Son `trabajo.gd` y `existencias.gd`:

| Trabajo | Qué se hace |
|---|---|
| Descargar | Sacar los palets de un camión y dejarlos en el almacén pequeño |
| Guardar | Llevarlos del almacén pequeño a las estanterías del almacén de atrás. Uno por estantería, abajo |
| Preparar | Sacar de las estanterías lo que pide el pedido y ponerlo en el muelle. El jefe da el visto bueno y se cargan esos mismos |
| Traer | Un cliente da 4 palets: viaje corto de vuelta, marcha atrás y al almacén pequeño |

- **Se recuerda** dónde queda cada palet, con sus flejes y sus cajas rotas. Lo que no toca ese día se ve en su sitio y no se coge.
- Al cargar, los palets preparados pasan a tener las cajas elegidas.
- Un palet perdido no tiene castigo ni despido. Si se acaba el tiempo, se repite o lo termina otro.
- El tiempo es `TRABAJO_BASE` más `TRABAJO_PALET` por palet. A un bot torpe con la traspaleta le sobran entre 34 y 63 segundos.
- Antes del muelle lleno, el almacén pequeño se vacía. Después se quedan hasta 6 palets de los que se apartaron.
- Con el toro, en las estanterías se entra por detrás: de frente no cabe entre dos filas.

## El pedido

**Hecho.** Cargar, viajar a un destino al azar, descargar, cobrar y otro pedido más difícil. Se descarga en el almacén del cliente y se carga siempre en el taller. La vuelta es automática, salvo si se traen palets.

- El primero tiene 5 palets. Después, 6 con la traspaleta y de 7 a 10 con el toro.
- Suben los palets altos, los huecos, el largo del camino y el tráfico. 
- A la tercera caída de carga en un pedido, despido: se repite el pedido. Con un accidente grave, igual. Lo ganado se conserva.
- Si se acaba el tiempo, se repite solo esa parte y se pierde el mérito de llegar a tiempo.

## El muelle

**Hecho:**

- **Camiones:** hay tres, fuera, con la trasera pegada a su puerta. El de Alex es el del centro, abierto. Los de los lados son de otros, y a veces hay una persiana bajada.
- **Rampa:** única entrada al camión. Empieza en la pared y mide lo mismo que las de los lados.
- **Suelo:** baches y huecos. El suelo es del almacén: el del taller es siempre el mismo y el de cada cliente, otro.
- **Material de cada pedido:** 5 flejes, 4 de film desde el pedido 5, 2 tablas de madera y 1 placa de metal. Se repone al volver al almacén. Lo que sobra no se acumula. En cada camión se puede comprar un paquete de 3 flejes más y otro de 2 de film más, a 20 € cada uno. Al empezar sale un aviso corto: "6 palets, 5 flejes".
- **Placas:** se ponen, se vuelven a coger y se cambian de sitio las veces que haga falta. La madera se rompe si pasa el toro, y no hay otra hasta el siguiente pedido.
- **Film:** zona a la izquierda, con candado hasta el pedido 5.
- **Un pedido, un cobro:** se carga, se lleva y se descarga. Cuando toca como minijuego, antes hay que vaciar un camión que llega (4 palets con traspaleta, 6 con toro) y dejar lo suyo en el muelle. El de Alex se carga con los que ya hay en el suelo. Es `camiones.gd`.
- **Muelle lleno:** una vez por vuelta. Van llegando camiones, unos para vaciar y otros para llenar, y puede haber tres a la vez: todos de descarga, todos de carga o mezclados (`MUELLE_CAMIONES`). Los que no tienen puerta hacen cola.
  - Cada uno tiene su tiempo, escrito en la rampa. Los que ponen "¡PRISA!" esperan menos de la mitad y pagan el doble: 24 € por palet en vez de 12.
  - Si se acaba su tiempo, se va y no se cobra. No es perder: el pedido solo pide terminar el camión de Alex, que está en el centro y no se va. A veces antes hay que vaciar otro en esa puerta.
  - Desde la segunda vuelta empieza con 5 o 6 palets en el suelo y primero hay que vaciar: sin apartar no caben. Ver La nave.
  - Por los pasos de abajo entran palets, uno cada 5 segundos si hay sitio. Si no, se acumulan fuera y lo pone: "FUERA, 4 PALETS".
  - Los flejes vuelven a 5 con cada camión terminado.
- **Palets numerados:** si hay más de un camión, cada palet lleva escrito a dónde va: 1, 2 o 3, su camión; M, se queda en el muelle. El 2 es el de Alex, en amarillo. La rampa dice el número del camión y un palet solo entra en el suyo. Lo que se saca de un camión nunca va a otro.
  - Las cajas elegidas son solo las de Alex. Las de los demás camiones son de cartón.
  - Si un camión se va sin terminar, los suyos que queden fuera pasan a llevar una M.
- **Explicaciones:** salen una sola vez, en la barra de abajo, sin tapar los camiones. Después se leen con el botón "!", junto a la pausa (I en el teclado, SELECT en el mando), que para el juego. Ahí también se saltan. Desde Opciones se vuelven a ver.

## La nave

**Hecho.** Cuatro salas unidas. Se vuelve siempre por donde se ha entrado, también con un palet. Es `nave.gd`.

| Sala | Dónde | Para qué |
|---|---|---|
| Muelle | En el centro, con los camiones arriba | Todo lo de un pedido normal |
| Almacén pequeño, la antesala | Izquierda | Apartar palets: 4 zonas de 4, 16 en el suelo. Con el toro, de dos en dos |
| Sala de máquinas | Derecha | Cambiar de máquina y cambiar la batería |
| Almacén mediano | Abajo, con dos entradas | 12 estanterías, de la A a la L. De momento solo se recorre: guardar y preparar pedidos ahí está pendiente |

- La primera vez que hay varios camiones, y al entrar por primera vez en el almacén pequeño y en la sala de máquinas, el jefe lo explica con el juego parado. Sin jefe, sale abajo.
- El tiempo corre en todas las salas. La cámara sigue a Alex.
- La antesala no hace falta en un pedido normal ni en el primer muelle lleno. En los siguientes, en la práctica, sí. Un número en su paso dice cuántos palets hay.
- Desde la segunda vuelta, un cartel lo avisa una vez, antes de empezar. Con un solo sitio libre o ninguno sale "Muelle casi lleno" y una flecha hacia la izquierda. Al perder con tres o más palets de la M sin apartar, la pantalla final dice el motivo y qué hacer.
- Fuera del muelle, un marcador dice qué piden los camiones. La pausa enseña un plano con los palets y con Alex.
- Al salir del juego se guarda todo, en la sala que sea (`nave_guardada.gd`). Al acabar el pedido se recogen los palets que sobren, sin perder dinero.
- No se puede dejar un palet delante de un paso ni en el pasillo de abajo del muelle.

**Muelle lleno, con los palets numerados.** Segundos hasta tener listo el camión de Alex. Lo juega un bot torpe, que reacciona medio segundo tarde y roza a menudo (`pruebas/comparar_muelle.tscn`). Una o dos partidas de cada:

| Vuelta | Máquina | Cómo | Tarda | Tiempo que da |
|---|---|---|---|---|
| 1 | Traspaleta | Todo en el muelle | 355 | 473 |
| 1 | Traspaleta | Apartando | 376 | 455 |
| 2 | Traspaleta | Apartando | 593 a 601, uno perdido | 735 |
| 2 | Toro ágil | Apartando | 589 a 684, ninguno o uno perdido | 949 |
| 3 | Traspaleta | Apartando | 575, con 2 perdidos | 853 |
| 4 | Traspaleta | Apartando | 613 a 653, con 2 perdidos | 931 |

Las de 1 apartando, 3 y 4 son de antes de que las traspaletas giraran como las de verdad.

Desde la segunda vuelta, el bot que no usa la antesala se queda sin sitio y no acaba: lo que se descarga ya no se carga en otro camión y no cabe todo en el muelle.

**Más adelante, sin construir:** una parte de la antesala podría ser para material.

## Los palets

**Hecho:**

| Tipo | Cómo es |
|---|---|
| Estándar | Normal |
| Alto | Muy inestable. No se le puede poner nada encima |
| Pesado | Estable y lento. No puede ir encima de cajas. Viene ya precintado |

- **Equilibrio:** acelerones, giros y baches mueven la carga. Se corrige inclinando.
- **Carga alta:** cuanto más alta, más se mueve, sobre todo al girar. Con el mando a tope, un giro tira unas cajas altas o dos o más palets sin flejes; a medias, aguantan. En recto se aguanta siempre, y con cuatro hay que frenar suave. Con flejes o film se mueve un 40 % menos. Un palet bajo va como siempre. Los valores son `ALTURA_RECTO` y `ALTURA_GIRO`, y se miden con `pruebas/medir_equilibrio.tscn`.
- **Despacio:** con la C mantenida, todas las máquinas van a la mitad, con un cambio suave. Es lo mismo que la palanca a medias.
- **Apilar:** con la traspaleta normal, nunca. Con el toro, en el camión caben tres bajos, o uno bajo y uno de cajas altas. En el almacén, hasta cuatro bajos, o dos y uno de cajas altas, para cuando falta sitio. Encima de unas cajas altas, nada. En la parte 2 también podrán la elevadora, la retráctil y, en los pasillos, la trilateral.
- **Cómo se llevan las traspaletas:** detrás de Alex, con las púas hacia atrás, tirando de ellas. Si se pulsa hacia donde apuntan las púas, Alex se da la vuelta y las empuja, para meterlas en un palet. No giran en el sitio: hay que coger espacio y maniobrar. Solo en la nave: en las estanterías y en La Torre siguen como antes. Los valores son `TIMON_*`, en `ajustes.gd`.
- **Las palas:** A las sube y B las baja; en el teclado, ESPACIO y X. En el móvil, el mismo botón hace las dos cosas.
- **Traspaleta eléctrica (400 €):** a la velocidad de la normal, pero acelera, frena y gira mejor. Lleva un palet y lo deja encima de otro: hasta tres bajos, o uno bajo y uno de cajas altas. Su batería dura 360 s moviéndose; a cero va muy lenta. Se carga sola en su plaza de la sala de máquinas, en 150 s, o entera de un pedido a otro si se dejó allí. Si no, el pedido empieza con la normal.
- **Varios palets juntos:** ver Habilidad.
- **Cajas desordenadas:** los palets salen con las cajas sueltas y mal puestas. Se queda así: es parte del trabajo.
- **Toro ágil:** cuesta más, carga lo mismo y es más fácil. Va hacia donde se pulsa, también de lado, y derrapa si se gira lanzado, como el primero que tuvo el juego. Se puede comprar sin tener el barato. Con los dos, se usa el ágil.
- **Toro barato:** algo más rápido que la traspaleta. Gira casi en el sitio, en cualquier ángulo, pero nunca va de lado: avanza y retrocede por donde mira. Después de dejar un palet hay que dar marcha atrás para sacar la horquilla antes de girar.
- **Lo que se cae se pierde:** un palet suelto que se cae ni sale otra vez ni se cobra. Uno precintado se levanta, con las cajas rotas que lleve. Las neveras que se caen también se pierden.
- **Dentro del camión** solo se coge el palet más cercano a la puerta. Para llegar al del fondo hay que sacar antes el de delante. Dejarlos sigue igual.
- **Tiempo:** justo. En un camión lleno, 375 segundos para cargar 10 palets con el toro y 220 para descargarlos.
- **Flejes:** se deja el palet en su sitio y se precinta solo: 4 segundos, o 0,7 con la máquina. Hay 5 por pedido. Un palet suelto se puede cargar, y hasta ponerle otro encima, pero por el camino se rompen cajas.
- **Cruzados:** desde el pedido 3, algún palet del suelo viene cruzado, siempre uno por lo menos. Se coge y se gira 90 grados con Girar o la R. Cargado así ocupa 2x2 casillas en vez de 2x1, no se apila y en el viaje se mueve un 60 % más.
- **Film:** segundo sitio para precintar, a la vez que los flejes. A mano tarda 6 segundos; con la retractiladora, 1,5. Hay 4 por pedido. En la carretera protege más del doble que los flejes. Un palet puede llevar los dos, y gasta uno de cada.
- **Los altos** son los que más se mueven sueltos: conviene precintarlos primero, y el juego lo dice cuando quedan pocos flejes.

## Las cajas

**Hecho.** Antes de cada pedido se elige con cuáles se carga, entre las compradas. Cada tipo se compra una vez.

| Caja | No se rompe | El camión, respecto a llevar cartón | Si cae suelta | Traspaleta |
|---|---|---|---|---|
| Cartón | 0 % | Igual | Se rompen todas | Normal |
| Reforzado | 8 % | Igual | La mitad | Normal |
| Plástico | 15 % | 10 % más lento, y frena y gira un 10 % peor | Una de cada cuatro | Normal |
| Metálica | 50 % | 20 % más lento, acelera un 35 % peor, y frena y gira un 40 % peor | Ninguna | Al 75 % |

**Peso.** Lo que quitan el plástico y el metal se nota del todo desde 6 palets; con menos, en proporción. Con cualquier caja, además, cuanto más lleno va el camión, peor acelera, frena y gira. Lo compensan las piezas de la tienda. Está en `Partida.lastre()` y en `LASTRE`, en `ajustes.gd`.

Los palets grises pesan 1,4 veces más. Los valores son `PESO_...` en `ajustes.gd`.

## El viaje

**Hecho:**

- Carretera por piezas en cualquier dirección, con tráfico, adelantamientos y baches.
- En la calzada hay hoyos, hoyos con agua, que además frenan, y piedras. Despacio no pasa nada. Las grietas son decorado.
- **Medidor del camión**, detrás de él: GIRO marca cuánto tira la carga hacia un lado y enciende hasta donde llegaría girando a tope a esa velocidad. FRENO se llena al frenar. En rojo, se rompen cajas.
- **El camión va hacia donde se pulsa en la pantalla**, mire hacia donde mire. Lleva el morro hasta ahí por el lado más corto, haciendo la curva, y a la vez acelera. Al soltar, se queda en el ángulo que lleve y pierde velocidad. Con el freno, parado, marcha atrás. Nada lo lleva por la carretera.
- **Se mueve en 360 grados.** Las 8 direcciones son solo las que se pueden pulsar con las flechas. Con la palanca del móvil, la del mando o el ratón va en el ángulo exacto. La palanca del mando, cuanto más se empuja, más acelera.
- **En el móvil, la palanca solo dirige.** Para avanzar se mantiene ACELERAR y para parar, FRENAR. En el almacén la palanca sustituye a la cruz de flechas, y a medias se va despacio.
- **Si le falta mucho por girar, afloja solo** hasta 160 de los 280 px/s, para que la curva no sea enorme.
- **En Opciones** se puede poner "Volante": izquierda y derecha del camión, con pedales de acelerar y frenar.
- **Es viejo:** tarda en girar y en coger velocidad, da un tirón al arrancar y frena largo. Si no se pulsa nada, se va muy poco a poco a la derecha. Las piezas de la tienda lo quitan.
- **Campo a través:** se sale y se entra por donde se quiera. Por la hierba va al 60 % y la carga se mueve más. Paran los edificios, las vallas, el piquete, los camiones aparcados y los troncos de los árboles. Los matorrales, no.
- **Bosque** a los lados, con claros: árboles y matorrales juntos hasta donde alcanza la vista. Personas y animales salen siempre de detrás de un matorral. En la carretera nevada no hay.
- **Qué rompe cajas:**
  - Curva con el medidor en rojo: una por curva.
  - Susto, si se echa encima de una persona o un animal: una.
  - Frenazo que llega al rojo: una. Si se frena más de un segundo sin soltar, dos.
  - Frenar a toques: ninguna.
  - Choque: al menos una.
  - Hoyos y campo: se van sumando hasta que se rompe una.
- La caja que le toca se salva según el tipo y según vaya atada: flejes, 30 %; film, 40 %; las dos cosas, 55 %. Le toca antes a un palet suelto. Los grises no se rompen.
- Medido con un bot, sin tráfico, 6 palets de cartón sueltos y el pedido 2: a tope, 7 rotas; con cuidado, ninguna. Con metálicas se llega en 60 a 64 s, de 131.
- Se cruzan personas y animales: en el pueblo, niños, abuelas, perros gatos y gallinas; en el campo, vacas, ovejas, jabalíes y alces. En la carretera helada, solo alces.
- **A personas y animales nunca se les atropella:** se apartan, y el frenazo mueve la carga.
- Piquetes que cortan la carretera y obligan a buscar otro camino, solo en su pedido de cada vuelta: uno, dos o tres.
- **Atajos:** desde el pedido 2, la carretera a veces da un rodeo y otra, de frente, lo ataja. Es un camino de tierra: más corto, pero se va al 78 % y está lleno de hoyos. Un cartel avisa antes. En los largos hay dos; con nieve o piquete, ninguno.
- **Chocar con la policía:** la patrulla sale detrás. Si se para, multa de 100 €; huyendo, el doble si alcanza.
- Un golpe suma 25 € a la deuda y puede romper cajas. De frente y casi a tope, fuera de tu carril, es accidente grave.
- Al llegar se abren las puertas y se ve cada palet.

- El viaje a medias se guarda: al salir y volver siguen el sitio, el tiempo, los daños, el tráfico, la policía y las llamadas.

## Las llamadas

**Hecho.** Desde el pedido 3, una por viaje, o dos en los largos. Quién llama, frases, respuestas y efectos están en `datos/llamadas.json`, para añadir más sin tocar código. Cualquier pedido se puede acabar sin coger ninguna.

- **Cuándo suena:** con la carretera despejada, sin tráfico cerca ni cruces. Si el jefe tiene que cambiar la entrega y no se despeja, llama igual al cabo de un rato. No suena en la contrarreloj, en la helada ni en el curling.
- **Móvil viejo:** pone "Llamada entrante", llame quien llame. El bueno enseña nombre y cara.
- **Hablando con el móvil en la mano** se conduce peor y la policía puede verlo. Con manos libres, no.

| Quién | Qué pasa |
|---|---|
| Jefe | Avisa de piquetes y de cambios de entrega. Llama dos veces. No cogerlo cuesta 60 € y 2 méritos |
| Cliente | Sustituye al jefe en los cambios de entrega cuando Alex va por su cuenta. Llama dos veces y no cogerlo cuesta lo mismo, sin excusas. Sale con la silueta de desconocido |
| Novia | Tres corazones. Contestar bien da uno y no cogerlo o contestar mal lo quita. A cero, corta y no vuelve a llamar |
| Amigos | Fiestas: 20 € y Alex se anima. Tras tres plantones seguidos dejan de llamar |
| Vecina | La gotera: 40 € ahora u 80 al cobrar |
| Vendedores | A veces la oferta es de verdad: 20 % de descuento, hasta el siguiente pedido. También, flejes a mitad de precio |

**Cambios de entrega**, una vez por vuelta, en su pedido. Si se coge al jefe, o al cliente, el destino nuevo se marca. Si no, se pierde tiempo y dinero:

- **Obras:** la carga se deja en el almacén de al lado.
- **Volver más tarde:** se espera en un aparcamiento sin gastar tiempo.
- **Cambio de dirección:** otro destino, con el tiempo justo para llegar.

**Ánimo:** contento, la carga se mueve un poco menos; triste, un poco más. Se ve en su cara.

**Repetir un viaje:** si se acaba el tiempo, los golpes y multas de ese intento no se cobran. Con un accidente grave, solo se paga el último golpe.

**Excusas:** cuando le echan la bronca, Alex elige entre tres. La buena deja el castigo a la mitad y la mala lo sube. Repetir la misma dos veces seguidas con la misma persona no cuela.

**Contestador:** si no se coge, apunta el mensaje. El jefe se enfada menos, la novia perdona la primera, las invitaciones se guardan y solo pasan las ofertas buenas. Se apaga en Opciones. Coger la llamada sigue saliendo mejor.

## La policía

**Hecho.** Hay patrullas en el tráfico. Si una ve a Alex hablando con el móvil en la mano, lo persigue. Colgar antes de la sirena lo evita.

- En recta corre más que el camión, pero gira peor y por la hierba va lenta: atajando campo a través se la despista.
- **Parar:** multa y tiempo perdido. La multa va a la deuda. Por su cuenta, al cobro.
- **Escapar:** hay que aguantar unos segundos fuera de su vista. No pasa nada.
- **Que lo alcancen huyendo:** multa doble y más tiempo.
- **Embestirla:** 100 € y la carga se mueve.

## El reto de La Torre

**Hecho.** Se ofrece una vez por vuelta, al empezar su pedido, y se puede decir que no. Después queda en el menú, para el récord y sin dinero.

1. **Apilar:** se sueltan cajas sobre un palet, tan centradas como se pueda. Sin límite. Desde la tercera, uno se planta cuando quiere.
2. **Llevarla** de A a B en 60 segundos, sin que se caiga. Con el toro hay además un paso estrecho.

Solo cuentan las cajas que llegan. El premio es su número al cuadrado, en euros: 10 cajas, 100 €; 14, 196 €. Solo se cobra el primer intento. No quita nada. Traspaleta y toro tienen cada uno su récord.

## La avería

Un puzle de tubos. Se descubren las tapas, se cambian piezas de sitio y el líquido tiene que ir de la válvula al manómetro. Si llega a una pieza que no conecta, a una tapada o a un borde, se derrama.

Una por vuelta: en la primera, la tubería del almacén. Después se turnan la tubería, el motor del camión, en pleno viaje, y el hidráulico del toro, si se tiene. La del frío solo está en PRUEBAS y en RETOS.

- Avisa antes con ruido o humo. El tiempo del pedido se para. Salir al menú no la quita.
- Arreglarla da 1 mérito. Soltar el líquido antes de tiempo da además 25 € al cobrar.
- La primera tubería hay que arreglarla: el mecánico solo se ofrece si se derrama.
- El mecánico cuesta 150 €, que se suman a la deuda. En la carretera llega en su furgoneta y aparca detrás.
- Con las herramientas, el líquido tarda 12 s más en salir.
- Se pueden tener girados hasta 2 tubos por tablero (`TUBOS_GIRADOS`), con GIRAR (R, o X en el mando). Su casilla se ve en amarillo. Al devolver uno a como estaba, se recupera ese giro.
- Todos los tableros tienen solución sin girar ninguno, y girar no la quita.
- Los tubos amarillos corren el doble y los azules, la mitad. Las barreras no se mueven.

| Dificultad | Tablero | Vuelta | El líquido sale a los |
|---|---|---|---|
| Fácil | 4x4 | 1 | 28 s |
| Media | 5x5, con barreras | 2 | 38 s |
| Difícil | 6x6, con barreras y tubos rápidos | 3 y siguientes | 50 s |

## El paquete urgente

El jefe manda a Alex en moto por el campo con un paquete. No hay que cargar ni descargar.

- 90 segundos en la primera vuelta y hasta 8 menos después. Vista de lado, con cuestas, rampas, troncos, rocas, barro y agua. El recorrido es siempre el mismo.
- En el aire se inclina la moto. Caer con las dos ruedas da un empujón de velocidad; caer torcido, unos 3 segundos en el suelo.
- En cuatro sitios hay dos caminos: por la rampa, rápido, se va por arriba. Despacio, por la hondonada. Con el bot, 85 s por abajo y 72 por arriba.
- El tercero es una montaña: se sube, se salta el barranco de la cima y se baja por la ladera. Por abajo se pasa por delante, entre barro.
- **Cabra loca:** caballito inclinando atrás en el suelo (si se pasa, se cae); vuelta entera dejando pulsado inclinar en el aire; tirabuzón frenando en el aire. Hay cuatro rampas grandes para hacerlo. A una rueda se pasa por encima de troncos y rocas. Paga 15 € por pirueta y 2 por segundo de caballito, hasta 120.
- El paquete se rompe al tercer golpe. Ovejas y gallinas se apartan solas.
- Se cobran 260 €, 4 por segundo que sobra, 45 por cada golpe evitado (hasta dos) y 3 por salto bien caído. Hasta 2 méritos.
- Si se rompe o no se llega, se repite o se entrega así y se cobran 90 €.
- Se guarda la mejor carrera y al repetir sale su silueta.

## Marcha atrás

Una vez por vuelta, al llegar al destino, hay que meter el camión de culo en el muelle. En los demás se aparca solo.

| Vuelta | Patio | Ayuda de líneas | Maniobras del bot |
|---|---|---|---|
| 1 | Vacío | Sí | 1 |
| 2 | Camiones a los lados y conos | Sí | 1 |
| 3 | Coche azul y palets en medio | No | 1 |
| 4 | Plaza justa con barreras, y el jefe mirando | No | 3 |

- Una maniobra es un cambio de marcha. Entrar y dar marcha atrás una vez es aparcar a la primera.
- Marcha atrás pita, más deprisa cuanto más cerca hay algo. El obrero solo dice lo que es verdad.
- Vale si queda dentro de las líneas, recto y pegado. Tres estrellas: sin golpes, recto, en menos de 75 segundos y con 1, 1, 2 o 3 maniobras.
- Cada roce cuesta 15 € y mueve la carga. Que lo aparque otro cuesta 30 €. Las dos cosas salen en el recibo.
- Desde la quinta maniobra los obreros se ríen.
- Si se sale a medias, se vuelve a la entrada, pero siguen los golpes y las maniobras.

## Alex a pie

Alex se baja de la máquina y anda por la nave. Va más rápido que cualquier traspaleta.

- **Subirse y bajarse:** Y en el mando, F en el teclado y, en el móvil, el botón BAJARSE. Solo se baja con la máquina parada, fuera del camión y con sitio al lado. Con carga, igual.
- **Usar:** X en el mando, C en el teclado. Lo que se puede usar lleva un borde amarillo.
- **Ayudas:** encima de lo que se puede tocar, coger o dejar sale un letrero con la tecla y lo que hace: APAGAR, ABRIR, DESENCHUFAR, LEVANTAR... En el móvil, el botón lleva ese mismo nombre. La primera vez que toca cada cosa, el jefe la explica con el juego parado y dice con qué botón: subirse, coger y dejar, descargar y cada paso de la batería. En la sala de máquinas, el botón "!" enseña los pasos del cambio. Las frases están en `scripts/lecciones.gd`.
- **Las máquinas se quedan donde se dejan**, con su carga y su horquilla, también al cambiar de sala o salir de la partida. Estorban. En la rampa, el camión no sale hasta que se quitan.
- **A pie se hace:** cambiar la batería, precintar con flejes o film (en la mitad de tiempo que solo) y arreglar baches y huecos con las herramientas. Los palets y las placas, solo con máquina.
- **Nunca se queda encerrado:** si una máquina tapa un paso, Alex pasa por donde quepa y se puede subir a ella.
- **Cada pedido empieza** con la última máquina usada, y las demás, en su plaza. Si hay toro y no se empieza con él, hay 15 segundos más; si además su batería está baja, otros 15.
- **La primera vez de todas** empieza a pie: el jefe le manda a la sala de máquinas a por la traspaleta y el tiempo espera. Al comprar un toro o la eléctrica, un cartel le manda a por ellos.
- La eléctrica solo se carga si se deja en su plaza. Dura lo mismo que la del toro.
- **Arreglar el suelo** nunca es obligatorio y se hace a pie. Las herramientas dan 2 arreglos (`ARREGLOS`); después se compra más material por 60 €. Además de los del muelle, hay 2 agujeros en el almacén pequeño y 2 en el pasillo del mediano (`Nave.AGUJEROS`), y no hace falta taparlos.
- En el almacén de las estanterías y en La Torre todavía no se baja.

## El cambio de batería

La batería del toro dura unos dos pedidos moviéndose y avisa al 20 %. Se cambia en la sala de máquinas, a pie y con otra máquina, maniobrando igual que al cargar un camión. Mientras se cambia, el tiempo del pedido se para si Alex está en esa sala. A cero, el toro va al 30 %, pero nunca se bloquea nada. La primera vez toca en el pedido siguiente a comprar el toro.

1. Se deja el toro en su recuadro, mirando hacia arriba, y Alex se baja.
2. A pie, con X (C en teclado): apagar el toro, abrir la puerta y desenchufar la batería.
3. Con otra máquina, se levanta la batería por la derecha del toro y se baja en el sitio libre, debajo de un cargador.
4. A pie: enchufar la gastada a su cargador y desenchufar la cargada, la de la luz verde.
5. Con la máquina, se levanta la cargada y se mete en el toro hasta que sale la luz verde. No hace falta llegar al fondo: al bajarla se coloca sola.
6. A pie: enchufarla, cerrar la puerta y encender el toro.

- **Con qué:** la traspaleta normal, la eléctrica u otro toro, si se tiene. La mecánica es la de cada una: las traspaletas necesitan sitio para girar; el toro es largo y cuesta más.
- **La luz:** con las púas debajo de una batería, o con ella donde se puede dejar, se ilumina el sitio en verde, como con los palets. En rojo, si aún está enchufada.
- **Fallos:** desenchufar o levantar con algo conectado (chispazo, 5 segundos), encender sin enchufar, con la puerta abierta o con una sin carga, y acabar sin dejar la gastada cargando. Si no se deja cargando, la próxima vez no hay ninguna llena y hay que esperar 30 segundos.
- **Estrellas:** tres, sin fallos y a tiempo; la batería dura entonces un 50 % más. Dos, con un fallo o más despacio. El tiempo depende de la máquina: 75 y 110 segundos con las traspaletas, 110 y 165 con el toro ágil, y 120 y 180 con el barato. Un bot sin fallos tarda 53, 87 y 105. Se cobran 10, 20 o 30 € y 1 mérito. No cuenta en la vuelta de 12.
- Se puede dejar a medias y salir de la partida: todo sigue donde estaba.
- Suelto, entre pedidos, en RETOS y en PRUEBAS, se juega en la misma sala, sin palets.

## El almacén de las estanterías

De momento, solo en PRUEBAS y en RETOS. Falta unirlo al paso lateral del muelle y a la vuelta de pedidos, cuando Héctor lo haya jugado.

- Cada estantería tiene su letra en el suelo y cada sitio es letra y altura: "C-1". La 0 es el suelo.
- **Preparar:** llevar a la SALIDA los palets de la hoja. **Guardar:** poner cada palet de la ENTRADA en su ubicación.
- Desde arriba se mueve la máquina. Delante de una estantería, el botón la enseña de frente: se centra la horquilla, se sube y se entra despacio.
- Torcido, a mala altura o deprisa, golpe. Deprisa se rompe además una caja.
- Coger un palet equivocado no avisa: se ve al entregarlo. Descuenta 15 € y hay que devolverlo.
- Paga 25 € por palet y un 10 % más por cada pedido seguido sin fallos, hasta un 50 %. En RETOS no se cobra.
- Tres estrellas: sin errores ni golpes, en 110 s en el nivel 1 y 210 en el 2.

| Nivel | Sala | Estanterías | Alturas | Palets | Máquina | Estado |
|---|---|---|---|---|---|---|
| 1 | Pequeña | 4 | 0 | 3 | Traspaleta | Hecho |
| 2 | Pequeña | 4 | 0 y 1 | 5 | Traspaleta y toro, aparcados en la esquina | Hecho |
| 3 | Mediana | 12 | 0 a 2 | Por decidir | Retráctil | Parte 2 |
| 4 | Grande, pasillos estrechos | 24 | 0 a 3 | Por decidir | Trilateral | Parte 2 |

Hasta dónde llega cada máquina: traspaleta, 0; elevadora, 0 y 1; toro, 0 a 2, con pasillo ancho; retráctil, 0 a 3, gira en menos sitio; trilateral, 0 a 3, coge a los dos lados sin girar. Más arriba avisa: "Con esta no llegas".

Más adelante: huecos ocupados, etiquetas parecidas (C-1 y G-1), dos pedidos a la vez y pedidos con prisa.

## Los retos

Botón RETOS del menú. Cada uno sale cuando ya se ha jugado una vez; el almacén de las estanterías, siempre. Cuentan para el récord, pero no dan dinero ni méritos.

## Cómo se juega

**Hecho.** Ocho páginas con capturas del juego, en el menú y en la pausa. Se pasan con el dedo, con las flechas o con los botones. No sale solo.

## El cobro y la deuda

**Hecho.** Se cobra una vez, al descargar. La rapidez cuenta solo en el viaje. La mitad del cobro va a la deuda, en cada viaje. Golpes, multas y mecánico van a la deuda, no al bolsillo. Pase lo que pase, Alex se lleva al menos el 35 % de lo que paga el pedido. La primera vez, el jefe explica cada línea. En el pedido 1 las cajas rotas no se descuentan, porque los flejes se explican en el 2.

| Ejemplo, desde el pedido 2 | Euros |
|---|---|
| Viaje hecho | +500 |
| 5 palets entregados | +248 |
| Rapidez: te han sobrado 40 s | +80 |
| 3 cajas rotas | -30 |
| Total del viaje | 798 |
| Pago de la deuda (la mitad) | -399 |
| Para ti | 399 |
| Deuda pendiente | 4.601 |

Cada viaje paga 530 € fijos, y cada palet, 48 € en el primer pedido y 1,50 € más en cada uno de la primera vuelta. En las demás, 48 € más lo de la vuelta, que cuenta también para los 530. Cada segundo que sobra del viaje, 1 €. Las propinas están quitadas de momento (`CON_PROPINAS`).

Lo que le queda a Alex en la primera vuelta, después de pagar la deuda, por cálculo:

| Cómo va | Le quedan por viaje |
|---|---|
| Muy mal: pierde un palet, 6 cajas rotas y sin prisa | 344 a 381 € |
| Normal, sin comprar nada | 397 a 483 € |
| Con toro, las dos máquinas de precintar y tres piezas | 483 a 699 € |
| Con todo comprado | 582 a 925 € |

Si se rompen cajas, el jefe pregunta cómo ha sido, Alex se excusa y el jefe dice que se lo descuenta del sueldo. Cada caja rota descuenta 15 €, y entre todas nunca más de la mitad de lo que pagan los palets: siempre se cobra algo.

**De antes de cambiar los pagos el 30-12-2026.** Medido con el bot el 28-12-2026, jugando cada pedido por separado y sumando:

| Cómo se juega | Pedido en el que llega para el almacén |
|---|---|
| Comprando toro, máquina de flejes, reforzado siempre y una pieza de suspensión, dirección, frenos y motor | 13 |
| Sin comprar nada | Alrededor del 15, por cálculo |

En los 12 primeros, comprando, gana 9.246 €. El toro llega al acabar el pedido 4.

**Conduciendo mal** (medido antes de bajar los pagos), con un bot que reacciona medio segundo tarde y roza a menudo. Compró una pieza tras el pedido 2 y el toro tras el 5:

| Pedido | Paga el viaje | Queda en el bolsillo |
|---|---|---|
| 1 | 254 € | 127 € |
| 2 | 326 € | 163 € |
| 3 | 395 € | 197 € |
| 4 | 477 € | 238 € |
| 5 | 515 € | 282 € |
| 6 | 494 € | 247 € |
| 7 | 873 € | 436 € |
| 8 | 961 € | 480 € |
| 9 | 1.238 € | 619 € |
| 10 | 1.234 € | 617 € |
| 11 | 1.457 € | 728 € |
| 12 | 1.558 € | 779 € |

## Los tiempos

**Hecho. Falta que Héctor los pruebe.** Cada cosa tiene su propio reloj, que empieza de cero: descargar, cada trabajo del almacén, cargar y el viaje. Lo que sobra de uno no pasa al siguiente. Medido el 31-12-2026 con el bot torpe:

| Qué | Tarda | Hay |
|---|---|---|
| Cargar 6 palets con la traspaleta | 171 a 198 s | 226 s |
| Descargar 6 donde el cliente, con la traspaleta | 102 a 117 s | 140 s |
| Dos camiones, con la traspaleta | 263 a 267 s | 314 s |
| Muelle lleno, con la traspaleta | 437 s | 480 s |
| Viajes de la primera vuelta, con cuidado y sin tráfico | 35 a 65 s | 14 o 15 s más |

**Lo que tarda Héctor** se apunta solo en `user://tiempos.csv` (`tiempos.gd`) y se ve en ESTADÍSTICAS, con el botón TIEMPOS: veces, mejor, media, última y lo que da el juego. Sirve para ajustarlos.

## La tienda

**Dónde está.** Desde el primer cobro, después de cada uno y en la pausa. Si no se ha entrado al cobrar, el jefe la enseña al empezar el pedido 2, con una flecha y dos carteles. Lo que aún no se puede comprar dice por qué: falta dinero o se abre en otro pedido. En la introducción y en los retos sueltos no hay.

- Mientras está abierta se para todo. Al cerrarla se sigue donde se estaba, con cuenta atrás de 3 segundos en la carretera y en los minijuegos.
- **Al momento** funcionan la máquina de flejes, la retractiladora, las herramientas, el móvil bueno, el manos libres y el contestador. **Al volver al almacén**, las piezas del camión y el toro. **En el pedido siguiente**, las cajas.
- El manos libres comprado con la policía detrás no salva de esa llamada.
- El almacén solo se compra entre dos pedidos.

**Hecho.** Cada ficha dice para qué sirve, si se puede comprar y, si no, por qué. Siempre pide confirmar. Arriba sale el próximo pedido y qué ayuda en él, y esos productos llevan el borde amarillo. Al estrenar una mejora del camión, el viaje empieza con un aviso. Casi todo lo comprado hace que cada pedido pague más; las cajas, solo si se usan.

| Producto | Precio | Qué hace | Paga más |
|---|---|---|---|
| Retractiladora | 300 € | Envuelve sola y más rápido. Gasta film | 8 % |
| Móvil bueno | 300 € | Enseña quién llama | 4 % |
| Contestador | 350 € | Apunta los mensajes | 4 % |
| Manos libres | 450 € | Hablar sin perder control ni policía | 6 % |
| Máquina de flejes | 250 € | Precinta sola y más rápido | 8 % |
| Cartón reforzado | 40 €, dura 2 pedidos | Se rompe un 8 % menos | 8 % |
| Herramientas | 250 € | Arregla baches y huecos para siempre | 5 %, y 30 € por arreglo |
| Plástico | 60 €, dura 1 pedido | Se rompe un 15 % menos. El camión va un 10 % más lento | 16 % |
| Toro | 600 € | Apila: más palets por pedido. No va de lado: cuesta manejarlo | Más palets |
| Toro ágil | 1.000 € | Apila igual y va hacia donde se pulsa, también de lado | Más palets |
| Metálica | 90 €, dura 1 pedido | Se rompe la mitad. Frena y gira un 40 % peor | 25 % |
| Dirección, 3 niveles | 90, 220 y 420 € | Deja de irse a la derecha y gira más cerrado | 2 % por nivel |
| Frenos, 3 niveles | 90, 220 y 420 € | Frena antes | 2 % por nivel |
| Suspensión, 3 niveles | 90, 220 y 420 € | Hoyos y campo mueven menos la carga | 3 % por nivel |
| Estabilidad, 3 niveles | 90, 220 y 420 € | Las curvas mueven menos la carga | 2 % por nivel |
| Refrigeración, 3 niveles | 90, 220 y 420 € | Las neveras aguantan más | 2 % por nivel |
| Motor, 3 niveles | 120, 260 y 450 € | Corre un 4, 8 y 12 % más | 2 % por nivel |
| Turbo, 3 niveles | 120, 260 y 450 € | Coge velocidad un 30, 60 y 100 % antes | 2 % por nivel |
| Minimapa | 250 € | Enseña la carretera que viene, los atajos, los cortes y la policía | - |
| Almacén pequeño | 3.000 € | Fin de la parte 1. Pide el pedido 12 hecho y la deuda pagada |  |

**Con y sin la mejora**, medido en el juego. Lo de los flejes es de antes de cambiar cómo se rompen las cajas:

| Mejora | Dónde se nota | Sin | Con |
|---|---|---|---|
| Dirección, al 3 | Girar 90 grados por el campo | 1,18 s | 0,88 s |
|  | Lo que se va solo en 4 segundos | 1,7 grados | 0 |
| Frenos, al 3 | Frenar del todo desde la velocidad máxima | 148 px | 91 px |
| Suspensión, al 3 | Lo que le llega a la carga de un hoyo o del campo | 100 % | 40 % |
| Estabilidad, al 3 | Lo que aguanta la carga en las curvas | 100 % | 150 % |
| Refrigeración, al 3 | Lo que les llega a las neveras | 100 % | 45 % |
| Flejes | Cajas rotas, viaje corto, yendo rápido | 2 | 0 |
| Flejes | Cajas rotas, viaje largo, yendo rápido | 18 | 0 |
| Flejes | Cajas rotas, viaje largo, con cuidado | 8 | 0 |
| Herramientas | Antes de que salga el líquido, fácil | 28 s | 40 s |
| Toro | Muelle lleno de antes, tiempo que sobra. Sin medir con el nuevo | 71 s | 156 s |

Camión y muelle no se venden: el camión lo regala el jefe y cada almacén trae sus puertas.

## Méritos y meta

**Hecho:**

- Tres méritos posibles por pedido: a tiempo, sin roturas y con todo precintado.
- A los 6, 14, 24 y 36 se abren pedidos que pagan un 10, 20, 30 y 40 % más por palet.
- Una barra, en el cobro y en la tienda, enseña lo siguiente que conseguir y cuánto falta.

## Habilidad

**Hecho.** Es el equilibrio de Alex, y se ve en estadísticas.

- Sube 1 por cada palet cargado y por cada palet descargado. Baja 3 con cada caída.
- **Con 30 puntos** lleva 2 palets juntos; **con 90**, 3; **con 180**, 4. Cada nivel quita un 10 % del balanceo.
- Solo con máquinas que suben la carga: ahora, el toro. Con la traspaleta normal, siempre de uno en uno, aunque los puntos también suben.
- Con un palet cogido, se pulsa delante de otro y se suma. Se dejan de uno en uno, empezando por arriba.
- Varios juntos se mueven más, y bastante más si van sin flejes ni film. Si se caen, caen todos, pero cuenta como una caída.
- Los pesados van abajo y las torres arriba. Dos torres juntas, no.

## Dejar al jefe

**Hecho**, en la oficina del jefe. Después se ve el almacén de Alex, vacío, con "Continuará" y los créditos, y se puede seguir jugando.

- Se pierde lo comprado: cajas, flejes, placas, herramientas y máquinas. Se queda en su almacén. El móvil, el contestador y el manos libres son de Alex y se conservan.
- Se conservan el dinero que sobra, los méritos y la habilidad. Se avisa antes de confirmar.
- El jefe se despide con el texto de `diseno.md`, sin la parte de Suiza, y regala el camión nuevo.

# Parte 2: por tu cuenta, Alex empresario

**Pendiente**, salvo lo que se diga. La idea general, que manda sobre lo demás de esta parte:

- **La tienda cambia:** ya no se compran piezas sueltas. Se contrata gente y se amplía el negocio.
- **Alex puede seguir cargando y conduciendo** cuando quiera, y gana más si lo hace él. Contratar sirve para llevar varios pedidos a la vez.
- **Negocio:** varios almacenes, varios camiones y hangares para carga aérea.
- **Los minijuegos se reutilizan:** cuando algo falla, Alex tiene que ir a resolverlo en persona.

## Personal

Se contrata en este orden. Cada uno cobra un sueldo en cada ronda de pedidos. Los hay baratos que fallan y caros que cumplen.

| Orden | Quién | Qué hace |
|---|---|---|
| 1 | Mozo de almacén | Carga y precinta. También recoge las cajas del suelo |
| 2 | Secretaria | Coge las llamadas, filtra a los vendedores y organiza los pedidos |
| 3 | Primer camionero | Lleva un pedido |
| 4 y 5 | Segundo y tercer camionero | Más pedidos a la vez |

## Problemas nuevos

- Un camionero llama con una excusa y Alex decide si se la cree.
- Un cliente que no paga.
- Una huelga, con el piquete en su propia puerta.
- Un camión averiado.
- La competencia le quita clientes.
- Las nóminas.

## Etapas

Por orden. Al pasar de una a otra no se pierde nada.

| Etapa | Qué trae | Estado |
|---|---|---|
| Pequeño | Camión propio, guardar palets, estanterías, personal, elevadora, toro y baterías | A medias: camión y sala vacía |
| Mediano | Retráctil, más pisos y varios pedidos a la vez | Pendiente |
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

**Retractiladora:** ya se vende en la parte 1. Al dejar al jefe se pierde, como las demás máquinas.

## Baterías

- Todas las máquinas eléctricas gastan batería, y se ve en pantalla.
- Hay una zona con cargadores, baterías cargadas (luz verde) y gastadas (luz roja). Se pueden comprar de repuesto.
- Las de lateral, retráctil y trilateral se cambian con el toro: sin él no se pueden comprar.
- A cero, la máquina va muy lenta, pero no se para: así nunca se bloquea la partida.

## Camioneros

Cómo puede ser cada uno. Mientras ellos conducen, Alex sigue trabajando en el almacén, y al volver traen un informe. Conducir uno mismo siempre gana más: pagar sirve para llevar varios pedidos a la vez.

| Quién | Cómo es |
|---|---|
| Conductor barato | Cobra poco, pero puede llegar tarde o romper cajas |
| Conductora profesional | Cobra bastante más y casi nunca falla |
| Alquiler de camión con conductor | Para un pedido suelto, si hay más pedidos que camiones |
| Camión que va solo | Carísimo, del final del juego. No cobra ni se equivoca, pero hay que cargarle la batería |

Imagen: `41_contestador_conductores.png`.

## Avión y barco

- **Avión:** desde un hangar, con palets mucho más grandes, asegurados con red. Son los pedidos que mejor pagan.
- **Barco:** contenedores, desde un puerto propio.
- Los envíos al extranjero son de la parte 3.

## Minijuegos nuevos

Para la segunda versión. **Pendientes**, sin construir ninguno.

| Minijuego | Cómo es |
|---|---|
| El motor | Avería del camión. Se quitan las piezas en el orden correcto, se cambia la rota y se vuelve a montar a contrarreloj. Se alterna con el puzle de tuberías |
| El código del muelle | Se llega de noche y la puerta pide clave. Cuadrícula de códigos de dos cifras: se elige uno de la fila marcada, después uno de la columna del elegido, y así, alternando, hasta formar la clave pedida antes de que acabe el tiempo. Con nombre y aspecto propios, sin copiar los de otro juego |
| El rebaño | Transportar ganado vivo, que ya sale en `diseno.md`. Hay que meter las ovejas en el camión sin que se escapen, moviendo a Alex alrededor para empujarlas hacia la rampa |
| El albarán | Comparar el papel con la carga que llega y encontrar los errores (cantidad, tipo de caja, destino) antes de firmar. Firmar algo mal cuesta dinero |
| Cambiar la rueda | Pinchazo en la carretera. Aflojar y apretar las tuercas en cruz, tocando en el momento justo |
| La cinta | Pasan paquetes por una cinta cada vez más rápido y se manda cada uno a su camión según el color |

## Por decidir

- Qué pasa en la parte 2 con las piezas del camión, las cajas y las máquinas que hoy se compran en la tienda.

- Cuánto paga cada palet guardado y de dónde salen.
- Si el suelo cuenta como primera altura.
- Si el protector de estanterías es decorado o se compra.
- Si el mediano y el grande piden algo más que dinero.

# Parte 3 y final

**Pendiente.**

- **Comprar la empresa de su antiguo jefe**, que pasa a trabajar para Alex.
- **Rutas internacionales:** Suiza, montaña y nieve, como dice `diseno.md`. Envíos en avión y en barco, con puerto propio.
- **Final:** un conductor se pone malo y llega un chico nuevo, nervioso. Alex, desde el despacho: "¡Ah, así que tú eres el nuevo recluta! ¡Pues ya era hora!". Es la primera frase del juego, dicha ahora por él.

# Ideas sin fecha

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
