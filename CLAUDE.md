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
- Llamadas, policía, excusas, muelles nuevos, muelle lleno, film, varios palets juntos, La Torre y las versiones web y Android están hechos y esperan a que Héctor los pruebe.
- Esperan también: dos camiones a la vez, el bosque, los tiempos nuevos, los agujeros de los almacenes, borrar partidas y el teclado en pantalla.
- También esperan su prueba: Alex a pie, el cambio de batería, el almacén de las estanterías (niveles 1 y 2, solo en PRUEBAS y RETOS), los matorrales y los caminos de tierra. Y además: el camión hacia donde se pulsa, el cliente que llama, las vueltas de 12 pedidos, neveras, carretera helada, curling, camiones de la competencia y palets cruzados.

## Decisiones vigentes

**Aspecto**
- Vista cenital de tres cuartos en todo el juego, como un RPG de 16 bits.
- Alex y el jefe, como en sus fichas. La gorra va lisa: el escudo del Real Zaragoza es una marca registrada.
- Diálogos en bocadillo, con cara y placa. Alex a la derecha; los demás, a la izquierda. Sin voces.

**Controles**
- Primero móvil, en horizontal. Todo se maneja con táctil, con teclado y con mando. La palanca solo se dibuja en pantallas táctiles. En el almacén, las estanterías y La Torre también es palanca, no cruz de flechas.
- El camión va hacia donde se pulsa en la pantalla, mire hacia donde mire, y nada lo lleva por el carril. Se mueve en 360 grados: 8 direcciones solo con las flechas; palanca, mando y ratón, el ángulo exacto. Con el dedo, la palanca solo dirige y se avanza con ACELERAR y se para con FRENAR; con teclas, mando y ratón, apuntar ya acelera. El modo "Volante" (izquierda y derecha del camión) está en Opciones. No vale para la moto ni para aparcar.
- Se puede ir campo a través, al 60 %. Es viejo: tarda en girar, arranca a tirones y frena largo. Solo se va a la derecha si no se pulsa nada.
- En el muelle y los almacenes, la C mantenida es ir a medias (`Ajustes.DESPACIO`). El camión y la moto no la usan.
- Antes de cada parte salen el objetivo y los controles, y el tiempo no corre.

**Reglas del juego**
- A personas y animales nunca se les atropella.
- Un solo cobro por pedido, al descargar. Se carga, se lleva y se descarga; vaciar además un camión que llega es un minijuego corto, no algo de cada pedido. La rapidez cuenta solo en el viaje.
- La mitad del cobro va a la deuda, en cada viaje. Alex se lleva siempre al menos el 35 % de lo que paga el pedido (`MINIMO_BOLSILLO`). Golpes, multas y mecánico van a la deuda, nunca al bolsillo.
- Las piezas del camión tienen 3 niveles: en `compras` salen una vez por nivel y se leen con `Partida.pieza()`.
- Se descarga donde el cliente y se carga siempre en el taller, o en el almacén propio. La vuelta es automática, salvo si se traen palets.
- Los trabajos del almacén (descargar, guardar, preparar y traer palets) no salen en la partida, solo en PRUEBAS.
- Las traspaletas se llevan detrás, tirando, y se empujan para meterlas. No giran en el sitio: hace falta espacio. En las estanterías y en La Torre, como antes, hasta que Héctor lo diga.
- A sube las palas y B las baja (ESPACIO y X en teclado). En el móvil, un solo botón.
- A Alex le quedan por viaje, pagada la deuda, unos 300 € si va muy mal, 400 a 500 normal y 900 a 1.000 con casi todas las mejoras. Lo mira una prueba.
- La batería se cambia en la sala de máquinas. Alex se baja de las máquinas y anda: Y (F en teclado) sube y baja, también con carga; X (C) usa. Las máquinas se quedan donde se dejan, con su carga, y estorban. Cada pedido empieza con la última que usó; la partida, a pie.
- Las puertas junto al camión son de otros camiones, que están fuera. No son pasos.
- El palet se precinta solo al dejarlo en los flejes. Con el muelle lleno, los flejes vuelven a 5 con cada camión.
- El material se repone en cada pedido (`Ajustes.MATERIAL`) y no se acumula. Se compra un paquete de flejes y otro de film por camión (`Ajustes.PAQUETE`).
- Un palet suelto que se cae se pierde: ni sale otra vez ni se cobra.
- Dentro del camión se coge primero el palet más cercano a la puerta. Las máquinas se paran a la distancia de cogerlo: no se meten en los palets (`topa()`).
- Al acabar algo, SEGUIR es siempre el primer botón, y OTRA VEZ o REPETIR, el segundo.
- El medidor de equilibrio enseña a los lados las teclas o los botones que enderezan.
- En la tienda, la lista baja y sube con lo que se señala.
- La tienda se abre con el primer cobro (`PEDIDO_TIENDA`). Lo que no se puede comprar aún se ve, con su motivo.
- Hay dos toros. El barato gira casi en el sitio, pero nunca avanza de lado. El ágil, más caro, va hacia donde se pulsa, también de lado. `Partida.tiene("toro")` vale para los dos.
- La traspaleta eléctrica cuesta 400 €, va a la velocidad de la normal y apila hasta tres (`Ajustes.ALTURA_ELECTRICA`). Lleva un solo palet. Solo se carga en su plaza. En el muelle, lo que dependa de poder apilar pregunta a `eleva()`; `con_toro` es solo para los toros.
- Las herramientas dan 2 arreglos del suelo, siempre a pie y nunca obligatorios (`Ajustes.ARREGLOS`); después se compra material por 60 €. Los agujeros de los almacenes pequeño y mediano están en `Nave.AGUJEROS`, no en `huecos`: no piden placa.
- Sin propinas de momento (`Ajustes.CON_PROPINAS`).
- Cada cosa tiene su propio reloj, justo: en un viaje normal sobran unos 10 segundos.
- Los camiones llegan poco a poco: uno, dos a la vez en los pedidos 4 y 5 (`DOS_CAMIONES`) y los tres en el 7.
- Una explicación en pantalla nunca para a los camiones que llegan: faltarían palets.
- Las cajas compradas se gastan: reforzado, 2 pedidos; plástico y metálica, 1 (`Ajustes.CAJAS_USOS`).
- Si se choca con la policía, persigue y multa.
- Los atajos son opcionales: caminos de tierra, más cortos, más lentos y con hoyos.
- Personas y animales salen de detrás de un matorral.
- La batería del toro se cambia en la sala de máquinas, maniobrando como con un palet, con la traspaleta normal, la eléctrica u otro toro, nunca con rodillos. A pie se apaga, se abre la puerta y se desenchufa; al final se enchufa, se cierra y se enciende. No hay que ser exacto: una luz verde dice cuándo se puede levantar o dejar, sin llegar al fondo, y se coloca sola (`Ajustes.BATERIA_COGE` y `BATERIA_ENCAJA`). La gastada se deja enchufada a su cargador: si no, la próxima vez no hay ninguna cargada.
- En las estanterías, coger un palet equivocado no avisa: se ve al entregarlo.
- Todo el almacén lo pide en `Partida.material()`.
- Las placas y las tablas se recogen y se cambian de sitio. El toro rompe las de madera.
- Cualquier pedido se puede acabar sin coger el teléfono.
- El suelo es del almacén, no del pedido. Lo arreglado con cemento es para siempre.
- Con la traspaleta normal no se apila ni se llevan varios palets. Con el toro, en el camión caben tres bajos, o uno bajo y uno de cajas altas; en el almacén, cuatro bajos. Hasta 4 juntos, según el equilibrio de Alex. Encima de unas cajas altas, nada.
- La carga alta se cae al girar a tope; a medio mando aguanta. En recto se aguanta siempre, y con cuatro hay que frenar suave. Los palets bajos van bien. Más adelante, también elevadora, retráctil y trilateral.
- El film se abre en el pedido 5.
- Con varios camiones, cada palet lleva escrito a dónde va: 1, 2, 3 o M (muelle). Solo entra en el suyo y lo que se saca de un camión nunca va a otro. Las cajas elegidas son solo las de Alex; las demás, de cartón.
- Muelle lleno: el camión del centro es el de Alex. Los demás tienen su tiempo y, si se acaba, se van sin cobrarse: nunca se pierde el pedido por eso. Los palets que no caben esperan fuera.
- Una curva en rojo, un frenazo y un susto rompen una caja; un frenazo de más de un segundo, dos. A toques, nada. Todo va por porcentajes: `fragilidad` en `datos/cajas/`, y `ATADO_SALVA` y `LASTRE` en `ajustes.gd`.
- El camión cargado pesa: metálica mucho, plástico algo, reforzado casi nada.
- Con traspaleta se tiene que poder acabar cualquier pedido.
- El ritmo es carga, descarga y minijuego (`Cortos`): neveras con curling, tuberías, La Torre o el paquete urgente. Nunca más palets que mover. Van en lista y ninguno se repite hasta que han salido todos. La primera ronda sale en orden; después se elige. El jefe siempre dice por qué toca. Se puede saltar desde la segunda vez. Policía, llamadas y piquetes son del camión y no cuentan.
- Las estanterías entran en esa lista con `Ajustes.corto_estanterias`, cuando Héctor lo diga.
- La nave: camiones arriba, antesala a la izquierda, máquinas a la derecha y almacén mediano abajo. Se vuelve por donde se ha entrado. Lo de un pedido normal está en el muelle.
- La antesala no tiene estanterías: es para apartar palets. No es obligatoria, pero desde la segunda vuelta el muelle lleno sale mejor con ella.
- Cada vuelta son 12 pedidos y ningún minijuego se repite hasta que han salido todos (`PRIMERA_VUELTA` y `JUEGOS` en `ajustes.gd`). El almacén se compra al acabar el 12.
- La segunda vuelta paga un 30 % más por pedido que la primera.
- Cada vuelta es más difícil, con tope en la cuarta, y todo se tiene que poder ganar sin comprar nada.
- Comprar tiene que compensar: acabar antes que sin comprar nada.
- Un palet cruzado se gira con Girar o la R. Cargado así ocupa 2x2 y se mueve más.
- Solo los marcadores que hacen falta y un cartel cada vez. El móvil no suena con tráfico cerca ni en cruces; el jefe, o el cliente si Alex va por su cuenta, si cambia la entrega, acaba llamando aunque haya coches.
- En el pedido 1 no se descuentan las cajas rotas: los flejes se explican en el 2. Después, nunca más de la mitad de lo que pagan los palets.
- En las tuberías se pueden girar 2 tubos por tablero (`Ajustes.TUBOS_GIRADOS`), y todo tablero tiene que tener solución sin girar ninguno.
- Una avería por vuelta. Siempre se puede arreglar o pagar al mecánico, aunque sea sumándolo a la deuda. En la primera, el mecánico solo sale si se derrama.
- Al dejar al jefe se pierde lo comprado. Se conservan dinero, méritos, habilidad, móvil, contestador y manos libres.

## Créditos

La pantalla de créditos lleva este texto exacto, un botón para volver y el aviso de licencia de Godot. No lo quites ni lo cambies sin preguntar.

```
ALEX TRUCKER

Idea original y autor
Nacho Comeras

Creador del juego, coautor del diseño y desarrollo
Héctor Eduardo Oviedo

Hecho con Godot Engine
Imágenes creadas con IA
Música y sonidos: Pixabay
```

## Estructura

| Carpeta | Qué hay |
|---|---|
| `escenas/`, `scripts/` | Una escena y un script por pantalla |
| `datos/` | Cajas, palets, placas, vehículos, recorridos y productos (`.tres`) |
| `assets/` | Lo que usa el juego, ya preparado |
| `arte_original/` | Imágenes tal como llegan. No se modifican |
| `herramientas/` | Scripts de Python que preparan imágenes, carretera y audio |
| `pruebas/` | Pruebas automáticas. No van en la versión publicada |
| `docs/` | Diseño, cambios, imágenes y textos para Leonardo |
| `music/`, `sounds/`, `build/`, `videos/` | No se suben al repositorio |

Scripts que hay que conocer:

- `ajustes.gd`: todos los valores para equilibrar. Los precios están en `datos/productos/`.
- `viaje_guardado.gd`: el viaje a medias. Lo que cambie durante un viaje y deba seguir al volver se añade ahí, en `guardar()` y en `seguir()`.
- `guardado.gd`: único sitio que lee y escribe partidas. Un dato nuevo va en `POR_DEFECTO`. Si cambia de significado, sube `VERSION` y conviértelo en `_migrar()`.
- `partida.gd`: el ciclo, el cobro, los méritos y dejar al jefe. `Partida.propio()` dice si Alex ya tiene almacén.
- `pedido.gd`: inventa cada pedido con su número y una semilla. Si cambia, cambian los pedidos a medias de las partidas guardadas.
- `almacen.gd` y `pantalla_1.gd`, que hereda de él: cargar, descargar y la sala propia.
- `trayecto.gd` y `viaje.gd`, que hereda de él: la carretera.
- `llamadas.gd` lee `datos/llamadas.json`: frases, respuestas y excusas. `telefono.gd` es el móvil en pantalla, `eleccion.gd` las respuestas y `entrega.gd` los cambios de destino.
- `vista.gd`: coge el dibujo que más se parece al ángulo y lo inclina, hasta 22 grados. Camión, tráfico y patrulla.
- `minimapa.gd`: el mapa del viaje, si se ha comprado.
- `patrulla.gd` y `persecucion.gd`: la policía. Corre más en recta, gira peor y va lenta por la hierba.
- `pista.gd`: campo abierto para tocar el camión, solo en PRUEBAS.
- `toro.gd` (el ágil y el dibujo en 8 direcciones) y `toro_barato.gd`, que hereda de él.
- `dibujo_toro.gd`: el toro en 64 direcciones y por capas. No se tuerce ni se funde. Sale de `herramientas/modelos/toro.py`, que se ejecuta primero en Blender y luego en Python, y saca también los iconos.
- `dibujo_modelo.gd`: las dos traspaletas y Alex, empujando y a pie. Sale de `herramientas/modelos/traspaletas.py`. Alex está en `alex.py`, el mismo también para el toro, y lo común, en `taller.py`.
- `hoja_modelo.gd` y `calco.gd`: las hojas de `assets/modelos/`, con el número de cada color en vez del color, para que ocupen poco. Solo están en memoria mientras una escena las tiene (`HojaModelo.las_de()`). Todas juntas no pueden pasar de 50 MB: lo mira una prueba.
- `rendimiento.gd`: fotogramas y memoria en pantalla. Se enciende en PRUEBAS.
- `traspaleta_timon.gd`: cómo se mueven las dos traspaletas en la nave, con la rueda debajo del timón. Los valores, en `TIMON_*`.
- `electrica.gd`: la traspaleta eléctrica y su batería (`queda()`, `gastar()`, `cargar()`).
- `nave.gd` (las salas y los pasos, sin gráficos), `nave_guardada.gd` (el almacén a medias) y `plano_nave.gd` (el de la pausa). Las salas están en la misma escena, separadas hacia abajo.
- `cuadricula.gd`: las casillas del camión, al cargar y al llegar.
- `torre.gd`, que hereda de `almacen.gd`, `palet_torre.gd` y `foto_torre.gd`: el reto. La torre se calcula, sin física.
- `pantalla.gd`: F9 oculta los marcadores, solo en pruebas. Para el juego con el móvil en vertical.
- `camiones.gd`: los camiones que llegan al muelle, sus tiempos, la cola y los palets de los lados.
- `cinta.gd`: las neveras que llegan. `curling.gd`: la descarga del 12. `cobro.gd`: bronca, recibo y paso a la tienda, para los dos.
- `tuberias.gd`: el puzle de la avería, sin gráficos. `averia.gd`: se abre encima y para la escena. `Averia.toca()` dice si hay una en el pedido. `retos.gd`: los retos sueltos del menú.
- `cambio_bateria.gd` (las reglas, sin gráficos) y `bateria.gd`: el cambio de batería, dentro del almacén. Suelto es el trabajo "bateria" de `trabajo.gd`; con `suelto` no toca la partida. `Bateria.gastar()` y `Bateria.avisa()`, para el muelle.
- `alex_a_pie.gd`, que hereda de `traspaleta.gd`: Alex sin máquina ocupa `traspaleta`, con `maquina` vacío. Las paradas están en `_aparcadas` y lo que ocupan, en `_ocupan`; los palets que llevan no están en `palets`. `borde.gd` marca lo que se puede usar. Los bots, en `pruebas/bot_bateria.gd`.
- `estanterias.gd`, que hereda de `almacen.gd`, `estante_frontal.gd` (la vista de frente) y `pedido_estanterias.gd` (la hoja, los fallos y la paga). El bot está en `pruebas/bot_estanterias.gd`.
- `camion_reparto.gd`: `apuntar()` es el control normal y `conducir()`, el de volante, que además hace la física de los dos. `palanca.gd` es la del móvil.
- `medidor_camion.gd`: cuánto se puede girar y frenar sin que la carga sufra. Usa los mismos valores que el daño.
- `pista_moto.gd` (el recorrido), `motorista.gd` (la física, sin gráficos), `suelo_moto.gd` y `moto.gd`: el paquete urgente. Si cambia el recorrido, la prueba dice si los dos caminos siguen llegando.
- `patio.gd` (giros, choques y obrero, sin gráficos), `aparcar.gd` y `volante.gd`: marcha atrás. Los patios están en `Ajustes.APARCAR`; si cambia uno, hay que rehacer su plan en `pruebas/piloto_aparcar.gd`.
- `pausa.gd`: la pausa de toda la partida y la tienda encima del juego. Lo que funcione al momento de comprarlo se pone en `al_comprar()` de cada escena; lo que espera al almacén, en `Ajustes.SE_MONTA`.
- `como_se_juega.gd`: las páginas de ayuda. Sus capturas están en `assets/ayuda/`.
- `vueltas.gd`: qué minijuego toca en cada pedido, en qué vuelta va y qué ayuda en él.
- `cortos.gd` (la lista y las rondas, sin gráficos) y `corto.gd`, que lo presenta o deja elegir. Los minijuegos se juegan como en RETOS, y con `Cortos.activo` al acabar siguen con el pedido.
- `existencias.gd`: los palets guardados en la nave, sin gráficos. `trabajo.gd`, que hereda de `pantalla_1.gd`: los trabajos con ellos. `pruebas/comparar_trabajo.tscn` los juega con el bot torpe.
- `lecciones.gd`: lo que explica el jefe la primera vez que toca cada cosa, con su botón; solo si `Ayuda.automatica`. `letrero.gd`: la tecla y lo que hace, encima de lo que se puede usar.
- `encargo.gd`: lo que dice el jefe al volver al almacén, con las frases en `datos/encargos.json`.
- `carga_viaje.gd`: el daño de la carga en la carretera. `pruebas/comparar_viaje.tscn` hace un viaje con un bot y dice cuántas se rompen.
- `probar.gd` y `menu_pruebas.gd`: el menú de PRUEBAS (F1), solo en versiones de depuración que no sean web. Usa otra partida con `Guardado.apartar()`. Un minijuego nuevo se añade en `Probar.LISTA`; sus botones de pausa y de final pasan por `Probar.al_pausar()` y `Probar.al_acabar()`.
- `mando.gd`: los botones del mando y los nombres de tecla o botón de los carteles. No se escribe "ESPACIO" a mano: `Mando.tecla()`. Si se cambia de teclado a mando o dedo, avisa a los del grupo "mandos": un cartel nuevo se apunta con `Mando.al_cambiar()` o `Mando.rotular()`.
- `tiempos.gd`: apunta lo que tarda Héctor en cada cosa en `user://tiempos.csv`. Los bots y las pruebas no cuentan. Para ajustar tiempos, mira primero ese archivo.
- `teclado.gd`: el teclado en pantalla, con mando o dedo.
- `sonido.gd`: todo el audio pasa por aquí.

Un producto se puede comprar con `disponible = true`, que se pone cuando ya hace algo. `parte` dice en qué parte se vende; con -1 no sale.

## Godot

- Renderizador Compatibility. Base de 1280x720, `canvas_items`, `expand`. Filtro de texturas Linear.
- Interfaz anclada a los bordes, respetando la zona segura del móvil. Botones táctiles de 96x96 px como mínimo.
- Pruebas: `godot --headless --path . res://pruebas/pruebas.tscn`. Pásalas al tocar guardado, dinero, cobro, pedidos, apilar o la nave. Con `-- parte=1` (hasta 6) corre solo un grupo, y se pueden lanzar a la vez.
- El bot torpe es `pruebas/bot_muelle.gd`; `comparar_muelle.tscn` mide el muelle lleno o, con `pedido=N`, una carga normal; con `teclas=1` juega con teclado y la C, y con `teclas=2`, sin ella. Hay que lanzarlo con `--fixed-fps 60`.
- Al cambiar una pieza de carretera, compruébala en `escenas/prueba_carretera.tscn`. La leyenda de los mapas está en `scripts/recorrido.gd`.

**Web**
- Exportar: `godot --headless --path . --export-release Web build/web/index.html`. El zip lleva `index.html` en la raíz.
- Sin hilos, para itch.io y móviles.
- Los canales de sonido van en `default_bus_layout.tres`: creados desde código, la web se queda muda.
- La página es `herramientas/web/plantilla.html`: pantalla de carga y "Gira el móvil".
- `experimental_virtual_keyboard` tiene que seguir activado: sin él no sale el teclado del móvil.

**Android**
- Pruebas: `godot --headless --path . --export-debug Android build/android/alex_trucker_pruebas.apk`.
- La clave de firma va fuera del repositorio y sus contraseñas, en variables de entorno. No se suben nunca.

**Vídeos**
- `python herramientas/videos/videos.py 1 ruta/a/godot.exe` graba y monta en `videos/`, que no se sube. `comparar_toro.py` compara los dos toros.

## Imágenes

Cuáles hay, dónde se usan y cuáles faltan: `docs/imagenes.md`.

Al pedir una imagen, el texto para generarla va entero en la respuesta y no menciona otras imágenes ni nada del proyecto: el generador no las conoce.

1. El original va a `arte_original/`, nunca a `assets/`: engordaría la versión web.
2. Un script de `herramientas/` lo recorta, le quita el fondo y lo reduce.
3. El resultado va a `assets/`. El contorno y el tamaño de píxel deben parecer iguales en todo el juego.
