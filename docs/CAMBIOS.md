# Cambios

Qué se ha incorporado, por fechas. Salen de git y de la fecha de los archivos. Lo que pone "falta que Héctor lo pruebe" está hecho, pero solo lo ha probado un bot.

## 31-12-2026, falta que Héctor lo pruebe

- Arreglado: en el muelle lleno, un cartel de ayuda a medias paraba a los demás camiones y faltaba un palet que no llegaba a salir
- Los camiones llegan poco a poco: primero uno, en los pedidos 4 y 5 dos a la vez, y los tres en el 7. Las partidas que ya iban por el 5 siguen con su orden
- Menos tiempo para todo: cargar, descargar, trabajos del almacén y viajes. En un viaje normal sobran unos 10 segundos
- El juego apunta lo que se tarda en cada cosa: ESTADÍSTICAS, botón TIEMPOS
- Cobro: sin propinas, 1 € por segundo que sobra en vez de 2, y 15 € menos por caja rota en vez de 10. El fijo por viaje sube a 530 € para que a Alex le quede lo mismo
- Con cajas rotas, el jefe pregunta cómo ha sido y dice que se lo descuenta del sueldo
- Las herramientas dan 2 arreglos, a pie, y luego se compra más material por 60 €. Hay 2 agujeros en el almacén pequeño y 2 en el mediano. Nada de eso es obligatorio
- Antes de cada minijuego el jefe dice por qué toca. La primera vez no se puede saltar, y en la primera tubería no hay mecánico salvo que se derrame
- Las partidas se borran desde la lista, con confirmación
- Teclado en pantalla para el nombre, con el mando y con el dedo
- Bosque alrededor de la carretera
- La batería de la traspaleta eléctrica dura lo mismo que la del toro
- Móvil, en la carretera: botones de ACELERAR y FRENAR. La palanca solo dice hacia dónde se va, y da igual cuánto se empuje
- Móvil, en el almacén, las estanterías y La Torre: la misma palanca en vez de la cruz de flechas, en cualquier ángulo. A medias, despacio
- Tuberías: se pueden girar hasta 2 tubos por tablero, con el botón GIRAR, la R o la X del mando. Si se devuelve uno a como estaba, se recupera el giro
- Entre pedidos ya no hay que mover más palets: se carga, se descarga y toca un minijuego de verdad, por turnos: neveras, tuberías, La Torre o el paquete urgente. Los trabajos del almacén quedan solo en PRUEBAS. Una partida que tuviera uno pendiente lo cambia por un minijuego
- Minijuego nuevo de neveras: se descargan 4 de un camión y luego se lanzan al almacén, como en el curling
- La tienda sale desde el primer cobro, no desde el pedido 3
- CÓMO SE JUEGA: capturas de la carretera con los mandos nuevos
- README nuevo, con capturas de ahora y el enlace para jugar en itch.io

## 30-12-2026, falta que Héctor lo pruebe

- Las dos traspaletas se llevan detrás, con Alex tirando de ellas, y se empujan solo para meterlas. Ya no giran en el sitio: hace falta espacio para maniobrar. En las estanterías y en La Torre siguen como antes
- Hay 3 segundos más por palet con las traspaletas, y 15 más para las tres estrellas de la batería
- Un botón sube las palas y otro las baja: A y B en el mando, ESPACIO y X en el teclado. En el móvil sigue siendo uno
- Neveras: la cinta va el doble de rápida y llega una cada 15 segundos, en vez de cada 21. Ya no se meten debajo de la que se acaba de coger
- Cobro nuevo: 500 € fijos por viaje y menos por palet. A Alex le quedan unos 300 si va muy mal, 400 a 500 normal y hasta 900 o 1.000 con casi todas las mejoras
- La batería del toro ya no hay que encajarla justa: una luz verde dice cuándo se puede levantar o dejar, sin llegar al fondo, y se coloca sola. En rojo, si sigue enchufada
- Dentro del camión, el toro y las traspaletas se paran a la distancia de coger el palet y ya no quedan tapados por él
- Tienda: la lista baja y sube con lo que se señala, con la rueda o con el dedo, y dos flechas dicen si hay más filas
- Subirse y bajarse de las máquinas tiene su botón: Y en el mando y F en el teclado, también con carga
- Al acabar algo, SEGUIR es el primer botón y OTRA VEZ, el segundo
- El medidor de equilibrio enseña a los lados con qué se endereza, Q y E o LB y RB, y se enciende el que toca
- Las dos traspaletas y Alex, nuevos en todo el juego, también en la web: hechos en 3D como el toro, en 64 direcciones, y Alex a pie en 32. Giran sin torcerse ni fundirse. Los dibujos de antes están en `arte_original/traspaletas_antiguas/`
- Toro nuevo en todo el juego, también en la web: hecho en 3D y sacado en 64 direcciones con cel shading. Gira sin parpadear, sin torcerse ni fundirse. También se ve vacío desde cualquier lado y con la puerta de la batería abierta. Los dibujos de antes están en `arte_original/toro_antiguo/`
- Alex se baja de las máquinas y anda por la nave. Las máquinas se quedan donde se dejan, con su carga, y se guardan. A pie se cambia la batería, se precinta y se arreglan los huecos
- La partida nueva empieza a pie: hay que ir a la sala de máquinas a por la traspaleta. Al comprar el toro, un cartel manda a por él
- Cada pedido empieza con la última máquina que se usó
- La batería del toro se cambia en la sala de máquinas, maniobrando con la traspaleta, la eléctrica u otro toro: apagar, abrir, desenchufar, sacar, encajar la nueva, enchufar, cerrar y encender. Sustituye a la pantalla de antes, que ya está borrada con sus dibujos
- Las estrellas de la batería piden un tiempo distinto con cada máquina: 60 segundos con las traspaletas, 110 con el toro ágil y 120 con el barato
- Los letreros, las explicaciones del jefe, el botón "!" y las indicaciones cambian al momento al pasar del teclado al mando o al dedo, también con el juego parado
- Las explicaciones del jefe son de una frase y se saltan con SALTAR (ESC o B)
- Alex es el mismo a pie, empujando y sentado en el toro, con su barba
- El toro, las traspaletas y Alex ocupan 41 MB de memoria todos juntos, en vez de 117, sin perder calidad ni direcciones. Solo están en memoria en los almacenes, y solo los de las máquinas que se tienen
- En PRUEBAS, "RENDIMIENTO" enseña los fotogramas por segundo y la memoria, y sigue a la vista en todo el juego hasta que se apaga
- Ayudas en el momento: un letrero con la tecla y lo que hace encima de lo que se puede usar, y el jefe explica cada cosa la primera vez que toca, también cada paso de la batería. En la sala de máquinas ya no tapa las indicaciones el cartel de los palets y los flejes

## 29-12-2026, falta que Héctor lo pruebe

- Alex vuelve siempre al taller a cargar. La vuelta es automática, salvo si un cliente le da 4 palets: entonces se conduce, se aparca marcha atrás y se descargan
- Trabajos del almacén entre pedidos, poco a poco: descargar un camión en el almacén pequeño, guardar esos palets en las estanterías de atrás y sacarlos para un pedido, con el visto bueno del jefe
- Los palets se quedan donde se dejan, y los que se preparan son los que luego se cargan, con sus flejes y sus golpes
- En el primer pedido, el jefe presenta el almacén y explica para qué son los flejes
- En las estanterías del almacén de atrás ya se puede meter un palet
- En PRUEBAS, "Trabajos del almacén", para jugar cada uno suelto
- Tecla C: mantenida, las máquinas van a media velocidad, como con la palanca a medias. Solo en el muelle y los almacenes. Un cartel lo dice la primera vez que se coge carga alta
- Desde la segunda vuelta, antes del muelle lleno, un cartel avisa de que hay que apartar palets. Cuando se está llenando, "Muelle casi lleno" y una flecha hacia el almacén pequeño. Si se pierde por eso, la pantalla final lo dice
- Traspaleta eléctrica, a 400 €: va igual de rápida que la normal, se maneja mejor y pone palets encima de otros, hasta tres. Gasta batería y solo se carga en su plaza de la sala de máquinas: si no se deja allí, el siguiente pedido puede empezar con la normal
- Las dos traspaletas y Alex se ven en diagonal al girar y al ir en diagonal
- La ayuda de antes de cada pedido se encoge si no cabe en la pantalla

## 28-12-2026, falta que Héctor lo pruebe

- El jefe explica una vez los palets numerados, el almacén pequeño y la sala de máquinas
- La carga alta se cae más, sobre todo al girar con el toro. En recto y a medio mando, aguanta. Los palets bajos van igual
- Con el toro se apila más: tres bajos en el camión y hasta cuatro en el almacén. Con mucho equilibrio, Alex lleva cuatro juntos
- Con varios camiones, cada palet lleva escrito a dónde va: 1, 2, 3 o M (muelle), y solo entra en su camión. Lo que se descarga ya no se usa para cargar otro
- Lo que traen los demás camiones es de cartón: las cajas elegidas son solo las de Alex
- Más tiempo en el muelle lleno y al vaciar un camión, porque se mueven más palets
- Las explicaciones del muelle ya no tapan el camión de la izquierda: salen una vez abajo y después están en el botón "!" (I o SELECT). En PRUEBAS tampoco se repiten
- "Elige un trabajo" se maneja con mando y con teclado: izquierda y derecha pasan por los trabajos, y desde SALTAR se puede volver
- Las curvas en rojo, los frenazos y los sustos rompen una caja cada uno; un frenazo de más de un segundo, dos. A toques, nada
- Las cajas van por porcentajes: el plástico se rompe un 15 % menos y el camión va un 10 % más lento; la metálica, la mitad, pero frena y gira un 40 % peor
- La caja metálica rota se ve abollada
- La nave tiene cuatro salas: muelle, almacén pequeño (izquierda), sala de máquinas (derecha) y almacén mediano (abajo). Se vuelve por donde se ha entrado
- El almacén pequeño sirve para apartar palets: 16 en el suelo, y encima con el toro
- Las máquinas y las baterías están en la sala de máquinas, y ahí se cambia de una a otra
- Plano de la nave en la pausa. Al salir del juego, el almacén se queda como estaba
- Muelle lleno más difícil desde la segunda vuelta: hay que apartar palets
- Los minijuegos entre pedidos van en lista, sin repetir hasta que salen todos. Desde la segunda ronda se eligen, y siempre se pueden saltar
- Árboles también en el primer viaje, y el doble en todos
- La palanca y los botones de la carretera solo salen en pantallas táctiles
- Entre un pedido y el siguiente hay siempre un minijuego corto
- Vaciar un camión que llega ya no pasa en cada pedido: es uno de esos minijuegos
- La primera vuelta cambia de orden. Las partidas que la tienen a medias siguen con el suyo
- Cambio de batería del toro: se saca y se mete con otro toro. Hay que desenchufar antes, enchufar después y dejar la gastada cargando
- El almacén de las estanterías, niveles 1 y 2: preparar y guardar pedidos, con vista de frente. Solo en PRUEBAS y en RETOS
- Árboles y matorrales junto a la carretera: personas y animales salen de detrás de uno
- Los atajos son caminos de tierra, más cortos pero más lentos
- Motor y turbo, con su foto en la tienda
- Dos toros en la tienda: el de siempre, barato (600 €) y más difícil, y el ágil (1.000 €), que va hacia donde se pulsa, también de lado
- Los dos toros tienen dibujos en diagonal: giran sin saltos
- La palanca del móvil, con su dibujo
- Las herramientas pasan a la página MÁS COSAS de la tienda
- El camión pesa: con cajas metálicas, y cuanto más lleno, acelera, frena y gira peor
- Desde el pedido 3 llega un camión que hay que vaciar para cargar el de Alex: dos descargas y una carga por cobro
- Muelle lleno nuevo: van llegando camiones para vaciar o llenar, hasta tres a la vez, con su tiempo, su prisa y cola fuera. El que se va sin terminar no se cobra
- Por los lados entran palets y, si no hay sitio, se acumulan fuera
- El toro ya no va de lado: gira casi en el sitio y avanza por donde mira
- Dentro del camión se coge antes el palet más cercano a la puerta
- Un palet suelto que se cae se pierde: ni sale otra vez ni se cobra
- Paquetes de flejes (3) y de film (2), uno de cada por camión
- Menos tiempo para cargar y descargar, y menos dinero por palet
- Las cajas compradas se gastan: reforzado, 2 pedidos; plástico y metálica, 1. Son mucho más baratas, y a quien ya las tenía se le devuelve la diferencia
- Motor y turbo, con 3 niveles cada uno, y minimapa
- Atajos en la carretera, más cortos y con hoyos
- Si se choca con la policía, persigue y multa
- El camión va hacia donde se pulsa en la pantalla, mire hacia donde mire, en 360 grados
- En el móvil, palanca redonda y un botón grande de frenar. En el PC, flechas, WASD o ratón: izquierdo para ir y derecho para frenar. En el mando, palanca y LT
- El control de antes sigue en Opciones: "Conducir: volante"
- Cartel "Pulsa hacia donde quieres ir" la primera vez, y "Cómo se juega" al día
- Por su cuenta, el cliente llama para cambiar la entrega
- La segunda vuelta paga alrededor de un 30 % más por pedido que la primera, en vez de casi el doble
- La junta entre dos piezas de carretera ya no cuenta como hierba
- Apuntadas la parte 2, con personal, y la parte 3 con el final. Sin construir

## 27-12-2026, falta que Héctor lo pruebe

- El camión obedece siempre: ángulo libre, izquierda y derecha son las suyas y ya no sigue solo la carretera. Con pedales de acelerar y frenar, y marcha atrás
- Los dibujos del camión, el tráfico y la policía se inclinan hasta el ángulo real
- Campo a través: por la hierba al 60 % y con la carga moviéndose más. Los conos salen volando
- La policía gira peor que el camión y va lenta por la hierba: se la puede despistar
- Piezas del camión con 3 niveles, y dos nuevas: estabilidad y refrigeración. Quien ya tenía dirección, frenos o suspensión tiene el nivel 2
- Alex se lleva siempre al menos el 35 % de lo que paga el pedido. Golpes, multas y mecánico van a la deuda. Un golpe cuesta 25 € en vez de 50
- Más tiempo en los viajes. El accidente grave, solo de frente y casi a tope
- Con el muelle lleno, los flejes vuelven a 5 con cada camión
- 300 € de regalo, una sola vez, en las partidas que ya había
- Pista para tocar el camión en el menú PRUEBAS
- Medidor de giro y freno en el camión, y hoyos y piedras en la carretera además de baches
- Vueltas de 12 pedidos: ningún minijuego se repite hasta que han salido todos. Cada vuelta es más difícil y paga más
- La tienda enseña el próximo pedido y marca lo que ayuda en él. Cada producto dice dónde se nota
- Aviso al estrenar una mejora del camión
- La tienda se abre desde la pausa a partir del pedido 3, con todo parado. Ya no está en el menú
- Toro, dirección, frenos y suspensión se montan al volver al almacén
- "Cómo se juega" en el menú y en la pausa. El menú dice CONTINUAR si hay partida
- Material limitado en cada pedido: 5 flejes, 4 de film desde el pedido 5, 2 tablas y 1 placa. Ya no se compra, y se devuelve el dinero de los rollos
- Las tablas y la placa se vuelven a coger y se cambian de sitio
- Cada caja rota cuesta 10 € en vez de 20, con tope en la mitad de lo que pagan los palets. Sueltos, los palets aguantan más
- El mecánico habla y, en la carretera, llega con su furgoneta
- Grietas, hoyos con tierra y con agua, y piedras, con sus dibujos
- El toro ya no lo presta el jefe
- El jefe avisa de qué pasa en cada pedido
- Tubería rota en el almacén
- Tienda: página del camión, con dirección, frenos y suspensión
- Marcha atrás: meter el camión de culo en el muelle en los pedidos 2, 5, 8 y 11, y como reto con cuatro patios
- El paquete urgente: el pedido 7 es una contrarreloj en moto, con récord y silueta. Sustituye al muelle lleno de ese pedido
- En la moto: una montaña que se puede subir para tirarse desde la cima
- En la moto: caballitos, vueltas enteras, tirabuzones, y barro y agua que salpican
- La avería: puzle de tubos para arreglar el toro, el motor o el frío del camión, o pagar al mecánico
- Botón RETOS en el menú, con La Torre, La avería, El paquete urgente y Marcha atrás, y sus récords
- El jefe llama siempre que cambia la entrega, aunque haya un coche pegado todo el rato
- En el pedido 1 no se descuentan las cajas rotas
- Menú de PRUEBAS: se entra directo en 18 minijuegos, con una partida aparte. Botón en el menú y F1. Solo en Godot y en el APK de pruebas
- La explicación del jefe en el primer cobro se quedaba parada con el ratón, el dedo o Intro
- El botón elegido se ve en amarillo, y en la lista de partidas se da la vuelta al llegar al final
- Se juega entero con mando. Los carteles dicen el botón del mando o la tecla, según lo que se use
- El botón COBRAR no hacía nada en el almacén: arreglado, con su prueba automática
- En el contrarreloj la carretera se despeja durante la persecución: a veces no había forma de escapar
- Al repetir un viaje perdido ya no se vuelven a cobrar sus golpes y multas
- Palets cruzados desde el pedido 3: se giran con Girar o la R. Cargados así ocupan el doble y se mueven más en el viaje
- Pruebas automáticas de guardado, dinero, cobro, pedidos, carga y apilar, en `pruebas/`
- Menos marcadores a la vez, un solo cartel y el móvil espera a un rato sin tráfico ni cruces
- La parte 1 pasa a 14 pedidos, cada uno con algo suyo: contrarreloj con la policía, camiones de la competencia, neveras por la cinta, carretera helada y curling
- Tienda más barata, y cada compra hace que se cobre más en todos los pedidos
- Gato y alce en la carretera, oficina del jefe en la despedida y "Continuará" con los créditos
- El viaje a medias se guarda: salir al menú ya no borra los daños ni evita a la policía
- Llamadas de teléfono: jefe, novia, amigos, vecina y vendedores
- Cambios de entrega: obras, volver más tarde y otra dirección
- Policía: patrullas, persecución, multas y fugas
- Móvil bueno, manos libres y contestador en la tienda
- Excusas cuando le echan la bronca a Alex
- Ánimo de Alex
- Muelles: tres camiones fuera, rampas iguales y marcadores más pequeños
- El palet se precinta solo al dejarlo en los flejes
- Las placas se cogen desde todo el estante, se gastan al ponerlas y se compran más
- El toro corre más, gira mejor y derrapa
- Reto de La Torre
- El camión vuelve solo a su carril
- Versión web con pantalla de carga y aviso de girar el móvil. APK de pruebas para Android
- F9 oculta los marcadores en la versión de pruebas
- Muelle lleno: varios camiones que vaciar y llenar en el mismo pedido
- Equilibrio de Alex: con el toro, 2 y 3 palets juntos
- Film transparente y retractiladora, a la izquierda del muelle
- Primer vídeo para TikTok, hecho con `herramientas/videos/`

## 27-12-2026

**Carga**
- Palets con las cajas sueltas o precintadas, y cajas rotas contadas en cada palet
- Zona de flejes: a mano o con la máquina. El rollo se gasta
- Rampa como única entrada al camión
- Placas de madera y de metal para baches y huecos
- Herramientas para arreglar el suelo con cemento
- Cuatro clases de caja, a elegir antes de cada pedido
- Explicaciones la primera vez, con cartel y flecha

**Carretera**
- La carga sufre con frenazos, baches, golpes y curvas rápidas, y se ve en pantalla
- Personas y animales que se cruzan. Nunca se les atropella
- Carreteras cortadas por piquetes, con otros caminos
- Al llegar se abren las puertas y se ve cada palet
- Cuatro segundos sin recibir otro golpe después de un choque
- Un choque en tu propio carril ya no es game over, tampoco al abrirse un poco en una curva

**Dinero y progreso**
- Un solo cobro por pedido, línea a línea. La primera vez lo explica el jefe
- La deuda se descuenta en cada viaje
- Tienda con cajas, fleje, máquina de flejes, herramientas y toro
- Méritos que abren pedidos mejor pagados
- Barra con lo siguiente que conseguir
- Final de la parte 1: comprar el almacén pequeño, despedida del jefe y camión nuevo
- Almacén pequeño, vacío, unido a su muelle

**Dificultad**
- Más tiempo por palet
- Los huecos ya no salen tan juntos que cierren el paso

**Documentos**
- README, progresión y CLAUDE.md, rehechos. Nuevos: este y `docs/imagenes.md`
- Imágenes originales 24 a 33 y 35 a 38, en `arte_original/`

## 26-12-2026

**Arregla el sonido en la versión web** (22:35)
- Los canales de sonido pasan a `default_bus_layout.tres`

**Controles del móvil** (22:20)
- Cruz de flechas en el almacén y botones algo transparentes

**Primera versión jugable** (22:18)
- Menú, créditos, opciones, estadísticas y hasta cuatro partidas
- Introducción, primer trayecto, accidente y deuda
- Cargar y descargar con traspaleta y con toro, con equilibrio y apilado
- Pedidos sin fin, con palets, obstáculos y caminos distintos
- Carretera por piezas, tráfico, adelantamientos, golpes y accidentes
- Música y sonidos
- Exportación para la web
