class_name Ajustes
## Todos los valores que se tocan para ajustar la dificultad.
## Velocidades en px/s sobre una pantalla de 1280x720.
## Lo propio de cada caja, palet o vehículo está en datos/.

# --- Primer trayecto ---
const RECORRIDO_INICIAL: Recorrido = preload("res://datos/recorridos/primer_trayecto.tres")
const CASILLA_SALIDA := Vector2i(1, 6)
const CASILLA_PRIMERA_CURVA := Vector2i(5, 6)
const CASILLA_ACCIDENTE := Vector2i(13, 1)
const CAMION_VELOCIDAD := 280.0
## Es un camión viejo: tarda en coger velocidad, frena largo, da un tirón al arrancar y se va
## un poco a la derecha. Las piezas de la tienda lo quitan
const CAMION_ACELERACION := 105.0
const CAMION_FRENADA := 260.0
const CAMION_TIRON := 0.4  ## Segundos que dura el tirón
const CAMION_SE_VA := 0.015  ## Radianes por segundo a tope de velocidad, sin tocar el volante
const CAMION_FINO := 1.35  ## Lo que acelera de más con todas las piezas al máximo
const CAMION_ROCE := 45.0  ## Lo que pierde al soltar el acelerador
const CAMION_MARCHA_ATRAS := 70.0
const CAMION_ESPERA_ATRAS := 0.35  ## Segundos parado antes de ir marcha atrás
const CAMION_CAMPO := 0.6  ## Parte de la velocidad que queda fuera de la carretera
const CAMION_FRENA_HIERBA := 180.0  ## Lo que lo frena la hierba al entrar
const CAMION_KMH := 90.0  ## Lo que marca a velocidad máxima
const CAMION_RADIO: Array[float] = [60.0, 190.0]  ## Px del círculo que hace con el volante a tope: despacio y a toda velocidad
const APUNTA_GIRO := 4.0  ## Apuntando: a partir de qué ángulo por girar va el volante a tope. 4: unos 15 grados
const APUNTA_VELOCIDAD := 160.0  ## A la que se queda mientras le falta mucho por girar
const APUNTA_AFLOJA := 170.0  ## Lo que baja al aflojar para girar. Más de 190 cuenta como frenazo
const CAMION_VOLANTE := 10.0  ## Lo rápido que llega el volante a tope: en una décima de segundo
const TRAFICO_VELOCIDAD_IDA := 140.0
const TRAFICO_VELOCIDAD_VUELTA := 170.0
## Dónde sale cada coche: [tipo, px desde el principio de su sentido]
const TRAFICO_IDA := [["azul", 3300.0], ["furgoneta", 6600.0]]
const TRAFICO_VUELTA := [["rojo", 3600.0], ["tractor", 5600.0], ["azul", 7600.0], ["furgoneta", 9300.0], ["rojo", 11300.0]]
const DEUDA_INICIAL := 5000

# --- Dinero (los precios de la tienda están en datos/productos/) ---
## Se cobra una vez por pedido, al entregarlo
## Pensado para que a Alex le queden, ya pagada la deuda, unos 400-500 por viaje sin mejoras, 300 si
## va muy mal y 900-1.000 con casi todas
const EUROS_VIAJE := 530.0  ## Fijo, por entregar el pedido
const EUROS_PALET := 48.0  ## Por cada palet entregado, en el primer pedido
const EUROS_PALET_PASO := 1.5  ## Lo que sube en cada pedido
const EUROS_PALET_MAX := 100.0
const EUROS_PALET_VUELTAS := 48.0  ## Desde la segunda vuelta ya no sube: es esto más lo de PAGA_VUELTA
## Lo que suma cada compra a lo que se paga por los palets, en todos los pedidos. De las
## cajas cuenta solo la que se usa
const MEJORAS := {
	"carton_reforzado": 0.08, "plastico": 0.16, "metalica": 0.25,
	"maquina_flejes": 0.08, "herramientas": 0.05, "retractiladora": 0.08,
	"direccion": 0.02, "frenos": 0.02, "suspension": 0.03, "estabilidad": 0.02, "refrigeracion": 0.02, "motor": 0.02, "turbo": 0.02,  # por nivel
	"movil_bueno": 0.04, "contestador": 0.04, "manos_libres": 0.06,
}
const EUROS_ARREGLO := 30.0  ## Por cada bache o hueco arreglado con las herramientas
const ARREGLOS := 2  ## Los que se pueden hacer con las herramientas. Después hay que comprar más material
const EUROS_CEMENTO := 60  ## Lo que cuesta ese material
const EUROS_SEGUNDO := 1.0  ## Por cada segundo que sobra en el viaje
const PEDIDO_SIN_DESCUENTO := 1  ## Hasta este pedido, las cajas rotas no se cobran
const EUROS_COMPENSA := 300.0  ## Lo que se dio una sola vez a las partidas anteriores al camión que obedece
const EUROS_CAJA_ROTA := 15.0  ## Lo que se descuenta por cada una
const ROTAS_MUCHAS := 4  ## Desde estas, el jefe pregunta cómo ha roto tantas
const ROTAS_TOPE := 0.5  ## Por muchas que se rompan, no se descuenta más que esta parte de lo que pagan los palets
const MULTA_CHOQUE := 25.0  ## Euros por cada golpe a un coche. Van a la deuda
const SEGUNDOS_GUARDAR := 4.0  ## Cada cuánto se guarda el viaje a medias
const SEGUNDOS_SIN_CHOQUE := 4.0  ## Después de un golpe no se puede recibir otro
const CHOQUE_GRAVE := 430.0  ## Px/s entre los dos: a partir de aquí, game over. Solo de frente y casi a tope
const PARTE_DEUDA := 0.5  ## Fracción del cobro que va a pagar la deuda
const MINIMO_BOLSILLO := 0.35  ## De lo que paga un pedido, lo que se lleva Alex como poco, haya pasado lo que haya pasado

# --- Méritos: uno por entregar a tiempo, otro sin roturas y otro con todo precintado ---
const MERITOS_NIVEL: Array[int] = [0, 6, 14, 24, 36]  ## Los que abren cada nivel de pedidos
const MERITOS_PAGA: Array[float] = [1.0, 1.1, 1.2, 1.3, 1.4]  ## Por cuánto se paga cada palet

# --- Almacén ---
const TRASPALETA: TipoVehiculo = preload("res://datos/vehiculos/traspaleta.tres")
const TORO: TipoVehiculo = preload("res://datos/vehiculos/toro.tres")
## Los palets del primer pedido, de izquierda a derecha
const PALETS_PRUEBA_1: Array[TipoPalet] = [
	preload("res://datos/palets/estandar.tres"),
	preload("res://datos/palets/alto.tres"),
	preload("res://datos/palets/pesado.tres"),
	preload("res://datos/palets/alto.tres"),
	preload("res://datos/palets/estandar.tres"),
]
## Las placas que hay. Se ponen, se recogen y se cambian de sitio las veces que haga falta
const PLACAS: Array[TipoPalet] = [
	preload("res://datos/placas/madera.tres"),
	preload("res://datos/placas/metal.tres"),
]
const SEPARA_HUECOS := 170.0  ## Px. Más juntos cerrarían el paso a la traspaleta
const SITIOS_ALMACEN := 6  ## Palets que caben en fila en el suelo

# --- Flejes ---
const SEGUNDOS_PRECINTO := 4.0  ## Con el puesto de flejes. Empieza solo al dejar el palet
const SEGUNDOS_ENFLEJADORA := 0.7  ## La máquina, sola
## Lo que hay en el almacén para cada pedido. Se repone al volver; lo que sobra no se acumula
const MATERIAL := {"flejes": 5, "film": 4, "placa_madera": 2, "placa_metal": 1}
const PEDIDO_FILM := 5  ## En el que se abre el film
## Lo que trae cada paquete de la tienda. Uno de cada por camión, y solo mientras se carga
const PAQUETE := {"fleje": ["flejes", 3], "film": ["film", 2]}
const AVISO_MATERIAL := 4.0  ## Segundos que dura el aviso de "6 palets, 5 flejes"
## Lo que costaban los rollos y las placas, para devolverlo en las partidas que los tenían
const DEVOLVER := {"flejes": [10, 40.0], "film": [20, 80.0], "placa_madera": 15.0, "placa_metal": 40.0}
# --- Film: otro sitio para precintar, a la vez que los flejes ---
const SEGUNDOS_FILM := 6.0  ## A mano. Empieza solo al dejar el palet
const SEGUNDOS_RETRACTILADORA := 1.5
const FILM_AGUANTA := 0.04  ## Lo que le llega a uno con film. Con flejes, PRECINTADO_AGUANTA
const DOBLE_AGUANTA := 0.02  ## Con flejes y film

const ROTAS_CAIDA_PRECINTADO := 1  ## Cajas que se rompen si cae un palet precintado
const PEDIDO_TIENDA := 2  ## Desde este hay tienda: en cuanto se cobra el primero
const SE_MONTA: Array[String] = ["electrica", "toro", "toro_agil", "direccion", "frenos", "suspension", "estabilidad", "refrigeracion", "motor", "turbo"]  ## Lo que espera a volver al almacén
const PEDIDO_FLEJES := 2  ## En el que se aprende a precintar

# --- El almacén de las estanterías ---
## Por nivel. Los de 12 y 24 estanterías son de la parte 2: ver docs/progresion.md
const ESTANTERIAS := {
	1: {"letras": 4, "alturas": 1, "palets": 3, "maquinas": ["traspaleta"], "segundos": 110.0},
	2: {"letras": 4, "alturas": 2, "palets": 5, "maquinas": ["traspaleta", "toro"], "segundos": 210.0},
}
const LLEGA := {"traspaleta": 0, "toro": 2}  ## Hasta qué altura sube cada máquina
const ESTANTERIA_EUROS := 25.0  ## Por palet
const ESTANTERIA_ERROR := 15.0  ## Lo que descuenta cada equivocado
const ESTANTERIA_RACHA := 0.1  ## Lo que paga de más por cada pedido seguido sin fallos
const ESTANTERIA_RACHA_MAX := 5
# De frente. Lo que se entra va de 0, fuera, a 1, dentro del todo
const ESTANTE_LADO := 130.0  ## Px por segundo al centrar
const ESTANTE_SUBE := 0.55  ## Alturas por segundo
const ESTANTE_CORRE := 0.9  ## Lo más rápido que entra
const ESTANTE_ARRANCA := 0.45
const ESTANTE_FRENA := 1.2
const ESTANTE_SALE := 1.3
const ESTANTE_SUAVE := 0.5  ## Más deprisa que esto, al llegar da un golpe y se rompe una caja
const ESTANTE_TOCA := 0.35  ## Donde la horquilla llega a la estantería
const ESTANTE_CENTRO := 24.0  ## Px que se puede apartar del centro
const ESTANTE_ALTURA := 0.08  ## Y de la altura justa

# --- La batería del toro ---
const ELECTRICA: TipoVehiculo = preload("res://datos/vehiculos/electrica.tres")
const ELECTRICA_DURA := 450.0  ## Segundos moviéndose, lo mismo que la del toro
const ELECTRICA_CARGA := 150.0  ## Aparcada en su plaza, lo que tarda en llenarse
const ALTURA_ELECTRICA := 3  ## Hasta dónde apila en el almacén
const GIRO_ELECTRICA := 0.5  ## Lo que se mueve la carga alta al girar
const BATERIA_DURA := 450.0  ## Segundos moviéndose: unos dos pedidos
const BATERIA_AVISO := 0.2  ## Desde aquí avisa y se puede cambiar
const BATERIA_LENTO := 0.3  ## A cero, lo que queda de velocidad
const BATERIA_PREMIO := 1.5  ## Con tres estrellas, dura esto
const BATERIA_CHISPAZO := 5.0  ## Segundos que se pierden
const BATERIA_ENCAJA := Vector2(46, 26)  ## Lo que se puede apartar de su sitio en el toro, a lo largo y a lo ancho: se coloca sola
const BATERIA_COGE := Vector2(50, 26)  ## Y lo mismo para levantar cualquiera de las dos
const BATERIA_CARGA := 30.0  ## Si la última se quedó sin enchufar, lo que tarda en haber una llena
## Para cada estrella, como mucho, según con qué se mueven las baterías: el toro maniobra peor en ese
## hueco. Un bot sin fallos tarda 47 con las traspaletas, 87 con el ágil y 95 con el otro
const BATERIA_SEGUNDOS := {"traspaleta": {3: 75.0, 2: 110.0}, "electrica": {3: 75.0, 2: 110.0}, "toro_agil": {3: 110.0, 2: 165.0}, "toro": {3: 120.0, 2: 180.0}}
const BATERIA_FALLOS := {3: 0, 2: 1}
const BATERIA_EUROS := {1: 10.0, 2: 20.0, 3: 30.0}  ## Al cobrar, por estrellas
const BATERIA_MERITOS := 1
const ALEX: TipoVehiculo = preload("res://datos/vehiculos/alex.tres")
const A_PIE_SEGUNDOS := 15.0  ## De más si se empieza sin el toro teniéndolo: ir a por él y volver
const A_PIE_CERCA := 40.0  ## Px a los que alcanza una máquina
const A_PIE_AYUDA := 2.0  ## Precintando él, se tarda la mitad

# --- Herramientas ---
const SEGUNDOS_CEMENTO := 3.0  ## Arreglar un bache o un hueco, con el botón pulsado

# --- La carga en la carretera ---
## Cada sacudida se suma al palet y, al llegar a 1, se rompe una caja. Se multiplica por
## la inestabilidad del palet, así las torres sufren más.
const PRECINTADO_AGUANTA := 0.1  ## Lo que le llega a uno precintado
const PEDIDO_CRUZADOS := 3  ## Desde este pedido, algún palet viene cruzado
const CASILLAS_CRUZADO := Vector2i(2, 2)  ## Lo que ocupa en el camión. Recto, 2x1
const CRUZADO_MENEO := 1.6  ## Lo que se mueve de más en el viaje
const SUELTO_AGUANTA := 0.3  ## Lo que le llega a uno suelto
const SUELTO_APILADO := 1.5  ## Suelto, con otro palet encima o debajo
const FRENADA_SUAVE := 120.0  ## Px/s que se pueden perder de un frenazo sin que se mueva nada
const FRENAZO_LARGO := 1.0  ## Segundos frenando sin soltar que rompen otra caja
const CURVA_CALMA := 0.4  ## Segundos fuera del rojo para que otra curva cuente aparte
## Una curva en rojo, un frenazo o un susto rompen una caja. Las buenas y lo atado la salvan a
## veces: en tanto por uno, la probabilidad de que no se rompa. La de cada caja es 1 - su
## `fragilidad`, en datos/cajas/: cartón 0, reforzado 8, plástico 15 y metálica 50 %.
const ATADO_SALVA := {"flejes": 0.3, "film": 0.4, "doble": 0.55}
const GIRO_SUAVE := 250.0  ## Lo que puede tirar la carga hacia un lado sin moverse: velocidad por radianes/s
const DANO_CAMPO := 0.1  ## Por segundo por la hierba, a la velocidad de la carretera
const DANO_BACHE := 0.3  ## Al pasarlo a velocidad máxima
const VELOCIDAD_BACHE_CARRETERA := 150.0  ## Más despacio no pasa nada
## Lo que hay en la carretera: imagen, cuánto daña comparado con un bache, aviso y por cuánto frena
const BACHES := [["hoyo", 1.2, "¡HOYO!", 1.0], ["hoyo_agua", 1.0, "¡HOYO CON AGUA!", 0.6], ["piedras", 1.1, "¡PIEDRAS!", 1.0]]
const GRIETAS := ["grieta_larga", "grieta_ancha", "grieta_red"]  ## Solo decorado
const HUECO_GRIETAS := 750.0  ## Px entre grietas
const DANO_GOLPE := 0.5  ## Por cada 100 px/s del choque, además de la caja segura
# Mejoras del camión, de la tienda. Multiplican lo de siempre
## Cada pieza tiene tres niveles: el primer número es sin ella
const PIEZAS: Array[String] = ["direccion", "frenos", "suspension", "estabilidad", "refrigeracion", "motor", "turbo"]
## Peso de la carga: 1 es un camión lleno, de 10 palets, a 6 toneladas
const PESO_CAJA := {"carton": 0.5, "carton_reforzado": 0.55, "plastico": 0.8, "metalica": 1.4}
const PESO_PESADO := 1.4  ## Los palets grises, por esto
const PESO_KILOS := 6000.0
const PESO_ACELERA := 0.45  ## Cuánto menos acelera, frena y gira por cada unidad de peso
const PESO_FRENA := 0.3
const PESO_GIRA := 0.25
const PESO_CORRE := 0.05
## Lo que pierde el camión lleno con las cajas que más pesan, respecto a llevar cartón
const LASTRE := {"plastico": {"corre": 0.1, "acelera": 0.1, "frena": 0.1, "gira": 0.1}, "metalica": {"corre": 0.2, "acelera": 0.35, "frena": 0.4, "gira": 0.4}}
const LASTRE_LLENO := 6.0  ## Palets con los que ya se nota del todo
const PESO_AVISO := 0.6  ## Desde aquí lo dice al salir
const PIEZAS_FINO := 5  ## Con estas primeras al máximo, el camión viejo deja de dar tirones
const MOTOR_VELOCIDAD: Array[float] = [1.0, 1.04, 1.08, 1.12]  ## Corre más. Con el 3 va casi como la policía
const TURBO_ACELERA: Array[float] = [1.0, 1.3, 1.6, 2.0]  ## Coge velocidad antes
const NIVELES_PIEZA := 3
const DIRECCION_RADIO: Array[float] = [1.0, 0.9, 0.82, 0.74]  ## Gira más cerrado
const DIRECCION_SE_VA: Array[float] = [1.0, 0.5, 0.2, 0.0]  ## Lo que se va a la derecha
## Lo que se dice al empezar el viaje siguiente a comprarlas
const ESTRENOS := {"direccion": "DIRECCIÓN NUEVA: GIRA MÁS CERRADO", "frenos": "FRENOS NUEVOS: EL CAMIÓN PARA ANTES", "suspension": "SUSPENSIÓN NUEVA: LOS HOYOS ROMPEN MENOS",
	"estabilidad": "ESTABILIDAD NUEVA: LAS CURVAS ROMPEN MENOS", "refrigeracion": "REFRIGERACIÓN NUEVA: LAS NEVERAS AGUANTAN MÁS",
	"motor": "MOTOR NUEVO: EL CAMIÓN CORRE MÁS", "turbo": "TURBO NUEVO: COGE VELOCIDAD ANTES"}
## Pedidos que dura cada tipo de caja comprada
const CAJAS_USOS := {"carton_reforzado": 2, "plastico": 1, "metalica": 1}
const CAJAS_ANTES := {"carton_reforzado": 200.0, "plastico": 450.0, "metalica": 800.0}  ## Lo que costaban cuando eran para siempre
const DIRECCION_VOLANTE: Array[float] = [1.0, 1.15, 1.3, 1.4]  ## Marcha atrás, el volante
const FRENOS_FRENADA: Array[float] = [1.0, 1.2, 1.4, 1.6]
const POLICIA_FRENAZO: Array[float] = [0.6, 1.0, 1.4, 1.8]  ## Segundos que se pasa de largo la patrulla si se frena en seco
const DIRECCION_AGARRE: Array[float] = [1.0, 1.2, 1.4, 1.6]  ## Derrapa menos en el hielo
const FRENOS_AGUANTA: Array[float] = [1.0, 1.2, 1.4, 1.6]  ## Lo que se puede frenar de golpe sin que se mueva la carga
const SUSPENSION_BACHE: Array[float] = [1.0, 0.8, 0.6, 0.4]  ## Lo que le llega de un hoyo o del campo
const ESTABILIDAD_CURVA: Array[float] = [1.0, 1.15, 1.3, 1.5]  ## Lo que aguanta de más en las curvas
const REFRIGERACION: Array[float] = [1.0, 0.8, 0.6, 0.45]  ## Lo que les llega a las neveras
const SUSPENSION_NUEVA := 0.7  ## Lo que le llega a la carga con el camión nuevo
const VELOCIDAD_SUSTO := 90.0  ## Más despacio, el que cruza se aparta y no pasa nada
const SUSTO_FRENA := 0.3  ## Fracción de velocidad con la que se queda
const HUECO_CRUCES := 2300.0  ## Px entre personas o animales que cruzan, al principio
const HUECO_CRUCES_MIN := 1300.0
const SEGUNDOS_PIQUETE := 6.0  ## Más, por cada una, para buscar otro camino
const HUECO_BACHES := 1500.0  ## Px entre baches de la carretera, al principio
const HUECO_BACHES_MIN := 800.0

# --- El móvil (las frases están en datos/llamadas.json) ---
const PEDIDO_LLAMADAS := 3  ## Desde este pedido llaman en la carretera
const LLAMADAS_DOS := 28  ## Casillas de camino desde las que puede haber dos llamadas
const LLAMADA_DE_FRENTE := 700.0  ## No suena con un coche de frente más cerca que esto, en px
const LLAMADA_INSISTE := 1500.0  ## Px después de los que el jefe llama aunque haya tráfico, si cambia la entrega
const LLAMADA_AL_LADO := 380.0  ## Ni con otro al lado
const SEGUNDOS_TIMBRE := 7.0  ## Lo que suena si no se coge
const LETRAS_LLAMADA := 32.0  ## Por segundo, mientras hablan
const SEGUNDOS_LEER := 1.8  ## Al acabar de hablar, antes de que se cuelgue solo
const SEGUNDOS_CONTESTAR := 12.0  ## Para elegir una respuesta
const GIRO_HABLANDO := 0.6  ## Cuánto gira el camión con el móvil en la mano
const CON_PROPINAS := false  ## Quitadas de momento, hasta que Héctor lo diga
const PROPINA := 60.0
const SEGUNDOS_PROPINA := 30.0  ## Los que tienen que sobrar
const FONTANERO_YA := 40.0
const FONTANERO_TARDE := 80.0  ## Se descuenta al cobrar
const EUROS_FIESTA := 20.0
const DESCUENTO_TIENDA := 0.2  ## En la próxima compra
const DESCUENTO_FLEJE := 0.5
const CORAZONES := 3  ## Los de la novia
const AMIGO_AGUANTA := 3  ## Veces seguidas sin cogerle antes de que deje de llamar

# --- El jefe cambia la entrega ---
const SEGUNDOS_OTRA_LLAMADA := 6.0  ## Lo que tarda en llamar por segunda vez
const PLANTON_EUROS := 60.0  ## Por no coger al jefe, al cobrar
const PLANTON_MERITOS := 2
const PLANTON_SEGUNDOS := 20.0  ## Por llegar donde no era

# --- Excusas. Cuánto queda de la consecuencia según la que se dé ---
const EXCUSA := {"buena": 0.5, "normal": 1.0, "mala": 1.25}
const SEGUNDOS_EXCUSA := 9.0  ## Para elegir una conduciendo. Si no se elige, normal
const RETRASO_EUROS := 40.0  ## Al cobrar, si se agotó el tiempo alguna vez en el pedido

# --- Contestador automático ---
const SEGUNDOS_CONTESTADOR := 6.0  ## Desde que deja de sonar hasta que se lee el mensaje
const CONTESTADOR_EUROS := 20.0  ## El jefe se enfada menos que con un plantón
const CONTESTADOR_MERITOS := 1
const HOLGURA_CAMBIO := 1.6  ## El tiempo justo para el destino nuevo: lo que se tarda a tope, por esto

# --- Policía ---
const PATRULLAS := 0.2  ## Qué parte del tráfico es de la policía
const POLICIA_AVISO := 1250.0  ## Px a los que sale el aviso de que hay una patrulla
const POLICIA_VE := 340.0  ## Px a los que ve el móvil en la mano
const SEGUNDOS_VISTO := 0.5  ## Lo que tarda en darse cuenta
const SEGUNDOS_DECIDIR := 6.0  ## Para parar por las buenas. Después, es huir
const POLICIA_VELOCIDAD := 315.0
const POLICIA_CAMPO := 115.0  ## Por la hierba. El camión va a 168
const POLICIA_RADIO: Array[float] = [80.0, 280.0]  ## Como CAMION_RADIO: gira peor
const POLICIA_VELOCIDAD_LEJOS := 235.0  ## Cuando ya no ve el camión
const POLICIA_PIERDE := 600.0  ## Px a los que lo pierde de vista
const SEGUNDOS_FUGA := 4.0  ## Los que hay que aguantar sin que lo vea
const POLICIA_ATURDIDA := 1.2  ## Segundos parada si se la embiste
const EMBESTIDA_EUROS := 100.0  ## Lo que cuesta el golpe en el camión
const POLICIA_DESPISTE := 2.2  ## Segundos que pierde si se la esquiva
const POLICIA_EMBISTE := 90.0  ## Px/s de más con los que un golpe cuenta como embestida
const GOLPE_POLICIA_VENTAJA := 2.0  ## Segundos que tarda en salir detrás si le da un golpe
const MULTA_MOVIL := 100.0
const MULTA_SEGUNDOS := 15.0  ## Lo que se pierde parado. Huyendo, el doble de todo

# --- Ánimo de Alex: multiplica lo que se mueve la carga ---
const MENEO_CONTENTO := 0.9
const MENEO_TRISTE := 1.12
const PEDIDOS_TRISTE := 2  ## Los que dura

# --- Las vueltas: ningún minijuego se repite hasta que han salido todos (vueltas.gd) ---
const PRIMERA_VUELTA: Array[String] = ["almacen", "averia", "aparcar", "torre", "contrarreloj", "moto", "muelle", "cambio", "rivales",
	"neveras", "helada", "curling"]
## Los de la primera vuelta con dos camiones a la vez: uno que vaciar y el nuestro. Antes, de uno en uno;
## después, el muelle lleno
const DOS_CAMIONES: Array[int] = [4, 5]
## El de la versión 10: el muelle lleno, en el 5
const PRIMERA_VUELTA_10: Array[String] = ["almacen", "averia", "aparcar", "torre", "muelle", "contrarreloj", "moto", "cambio", "rivales",
	"neveras", "helada", "curling"]
## El orden de antes, para las partidas que van por la primera vuelta
const PRIMERA_VUELTA_ANTES: Array[String] = ["almacen", "aparcar", "averia", "muelle", "torre", "moto", "contrarreloj", "cambio", "rivales",
	"neveras", "helada", "curling"]
## Los minijuegos de entre dos pedidos, en su orden. Nada de mover más palets: eso ya es cargar y
## descargar. Ver cortos.gd
const CORTOS: Array[String] = ["neveras", "tuberia", "torre", "moto", "estanterias"]
const NEVERAS_CORTO := 4  ## Las que se descargan y luego se lanzan
static var corto_estanterias := false  ## El almacén de estanterías entra en la lista. Hasta que Héctor lo juegue, no
# Los trabajos del almacén, que solo están en PRUEBAS: ver existencias.gd y trabajo.gd
const TRAER_PALETS := 4  ## Los que da el cliente para la vuelta
const CAMINO_VUELTA := 14  ## Casillas de la vuelta al taller, cuando se conduce
const EXISTENCIAS_HUECO := 8  ## Sitios libres que tiene que haber en el almacén pequeño para que llegue otro camión
const EXISTENCIAS_SOBRAN := 6  ## De los apartados en un muelle lleno, los que se quedan
const PREPARAR_MIN := 2  ## Palets que tiene que haber que sacar para que merezca la pena
const PREPARAR_MAX: Array[int] = [4, 6]  ## Con traspaleta y con toro
const TRABAJO_BASE := 30.0  ## Segundos
const TRABAJO_PALET := {"neveras": 26.0, "descargar": 32.0, "traer": 32.0, "guardar": 42.0, "preparar": 40.0}  ## Más por cada uno
const CORTO_EUROS := 20.0  ## Al cobrar, por el minijuego corto de entre dos pedidos, si sale bien
## Cómo se llama cada uno en la tienda y los productos que se notan en él
const JUEGOS := {
	"almacen": {"nombre": "carga normal", "ayudan": ["electrica", "toro", "maquina_flejes", "suspension", "estabilidad"]},
	"aparcar": {"nombre": "aparcar marcha atrás", "ayudan": ["direccion"]},
	"averia": {"nombre": "una avería", "ayudan": ["herramientas"]},
	"muelle": {"nombre": "muelle lleno", "ayudan": ["electrica", "toro", "maquina_flejes"]},
	"torre": {"nombre": "el reto de la torre", "ayudan": ["toro"]},
	"moto": {"nombre": "un paquete urgente en moto", "ayudan": []},
	"contrarreloj": {"nombre": "contrarreloj con la policía", "ayudan": ["motor", "turbo", "direccion", "frenos"]},
	"cambio": {"nombre": "carretera cortada y llamada del jefe", "ayudan": ["minimapa", "manos_libres", "contestador"]},
	"rivales": {"nombre": "camiones de la competencia", "ayudan": ["turbo", "direccion", "estabilidad"]},
	"neveras": {"nombre": "neveras por la cinta", "ayudan": ["toro", "suspension", "refrigeracion"]},
	"helada": {"nombre": "carretera helada", "ayudan": ["direccion", "frenos", "refrigeracion"]},
	"curling": {"nombre": "curling de neveras", "ayudan": ["direccion", "frenos", "refrigeracion"]},
}
const VUELTA_TOPE := 3  ## Desde la cuarta vuelta ya no se pone más difícil
const PAGA_VUELTA: Array[float] = [0.0, 0.3, 0.45, 0.6]  ## Lo que paga de más cada vuelta
## Lo difícil de cada uno en la primera vuelta, la segunda, la tercera y las demás
const PATIOS: Array[int] = [2, 5, 8, 11]  ## De APARCAR
const NIVEL_AVERIA: Array[int] = [0, 1, 2, 2]  ## De AVERIAS
const CAMION_TIERRA := 0.78  ## Lo que corre por el camino de tierra de los atajos
const HUECO_ARBOLES := 112.0  ## Px entre árbol y árbol dentro de un bosque. En los claros, muchos menos
const BOSQUE_ANCHO := 1150.0  ## Px a cada lado de la ruta en los que hay plantas: más lejos no se ve
const BOSQUE_CLAROS := 0.2  ## Fuera del bosque, qué parte de los sitios lleva una planta
const PEDIDO_ATAJOS := 2  ## Desde este hay atajos
const ATAJOS_LARGO := 26  ## Casillas de camino desde las que hay dos
const HOYOS_ATAJO: Array[float] = [0.2, 0.42, 0.6, 0.8]  ## Dónde, de 0 a 1: ahorra camino, pero está lleno
const PIQUETES: Array[int] = [1, 2, 3, 3]
const MOTO_MENOS: Array[float] = [0.0, 3.0, 6.0, 8.0]  ## Segundos menos para llegar
const TORRE_MENOS: Array[float] = [0.0, 5.0, 10.0, 14.0]
const TORRE_CORRE: Array[float] = [1.0, 1.06, 1.12, 1.16]  ## Lo rápida que va la caja
const HOLGURA_CONTRARRELOJ: Array[float] = [1.35, 1.33, 1.31, 1.3]
const RIVALES: Array = [[0.25, 0.45, 0.65], [0.2, 0.36, 0.52, 0.68], [0.18, 0.31, 0.44, 0.57, 0.7], [0.18, 0.31, 0.44, 0.57, 0.7]]  ## En qué parte del camino está cada camión
const NEVERAS_PRISA: Array[float] = [1.0, 0.94, 0.88, 0.84]  ## Por lo que se multiplica lo que tarda en llegar otra
const HIELO_JUNTAS: Array[float] = [1.0, 0.85, 0.72, 0.62]  ## Y la distancia entre placas y montículos
const CURLING_BARRA: Array[float] = [1.5, 1.3, 1.15, 1.0]  ## Segundos que tarda la barra en llenarse
const CRUZADOS_VUELTA: Array[float] = [0.2, 0.35, 0.5, 0.6]  ## Palets cruzados en la carga normal
const MENEO_VUELTA: Array[float] = [1.0, 1.1, 1.2, 1.3]  ## Lo que sufre la carga en la carretera
# Contrarreloj
const ALTO_POLICIA := 0.35  ## En qué parte del camino da el alto
# Los camiones de la competencia
const RIVAL_VELOCIDAD := 195.0
const RIVAL_LATERAL := 62.0  ## Px/s a los que se cambia de carril para cerrar el paso
const RIVAL_CIERRA := 4.0  ## Segundos cerrando y, después, segundos despistado
const RIVAL_DESPISTE := 3.0
# Neveras
const NEVERAS_COLA := 4  ## Las que caben en la cinta. Si llega otra, la primera se cae
const SEGUNDOS_NEVERA := 15.0  ## Cada cuánto llega una
const SEGUNDOS_NEVERA_TORO := 12.0
# Carretera helada
const HIELO_AGARRE := 6.0  ## Lo rápido que el camión va hacia donde mira. Menos: derrapa más
const HIELO_AGARRE_PLACA := 0.9  ## Encima de una placa de hielo
const HIELO_FRENADA := 0.55
const HIELO_MENEO := 1.25  ## Lo que se mueve la carga de más
const HIELO_HOLGURA := 1.2  ## Más tiempo que en una normal
const HIELO_PLACAS := 1500.0  ## Px entre placas de hielo
const HIELO_NIEVE := 3400.0  ## Px entre montículos, que casi paran el camión
const HIELO_APARCADOS := 4300.0  ## Px entre camiones aparcados
const DANO_NIEVE := 0.5
const CAMINO_CURLING := 20  ## Casillas del último viaje
# Curling
const CURLING_EUROS := 1.0  ## Por punto
const CURLING_ROCE := 0.2  ## Lo que pierde de velocidad por segundo
const CURLING_FUERZA := 0.68  ## Velocidad con la barra llena, en largos de nave por segundo
const CURLING_APUNTAR := 0.5  ## Radianes a cada lado

# --- Pedidos: cada vez más difíciles ---
const MAS_RAPIDO := 0.95  ## El tiempo se multiplica por esto en cada pedido, hasta su mínimo
const SEGUNDOS_BASE := 20.0
const SEGUNDOS_PALET := 22.0
const SEGUNDOS_PALET_MIN := 20.0
const SEGUNDOS_PALET_TORO := 14.0  ## Con el toro se va más deprisa
const SEGUNDOS_PLACAS := 20.0  ## Más, al cargar, para preparar el suelo
const SEGUNDOS_FLEJES := 11.0  ## Más por palet, al cargar, para llevarlo a precintar
## Equilibrio de Alex: sube con cada palet que deja en su sitio y baja si se le cae uno
const EQUILIBRIO_NIVELES := [30.0, 90.0, 180.0]  ## Con el primero lleva 2 palets juntos; con el segundo, 3; con el último, 4
const EQUILIBRIO_POR_CAIDA := 3.0  ## Lo que baja con cada caída
const EQUILIBRIO_CALMA := 0.1  ## Lo que se mueve menos la carga por cada nivel
const JUNTOS_VELOCIDAD := 0.9  ## Lo que queda de velocidad por cada palet de más
## Muelle lleno: pedidos con camiones que vaciar y camiones que llenar a la vez
## Por vuelta, qué camiones llegan además del nuestro. Ver Camiones.lista()
const MUELLE_CAMIONES := [
	[["D", "D!"]],
	[["D^", "D", "D!", "C"], ["D", "D^", "D!", "C!"]],
	[["D^", "D!", "D", "D", "C"], ["D", "D^", "D!", "C!", "D"]],
	[["D^", "D!", "D", "D", "C", "C!"], ["D", "D^", "D!", "D", "C!", "C"]],
]
const MUELLE_SACAR: Array[int] = [4, 5]  ## Palets que trae cada uno: con traspaleta y con toro
const MUELLE_METER: Array[int] = [3, 4]  ## Y los que pide
const MUELLE_SUELO: Array[int] = [3, 5, 6, 6]  ## Los que ya hay en el suelo al empezar, por vuelta. Desde la segunda, sin apartar no caben
const MUELLE_SEGUNDOS: Array[float] = [12.0, 26.0]  ## Por cada palet de los demás: al sacar y al meter
const MUELLE_APARTAR: Array[float] = [16.0, 22.0, 22.0, 22.0]  ## Y por cada uno que se saca, por vuelta: hay que buscarle sitio
const MUELLE_LLENO_FLEJES := 16.0  ## Más por palet nuestro: la mitad llega ya con flejes
const CAMION_BASE := 40.0  ## Lo que espera un camión con prisa: esto, más lo de cada palet
const CAMION_PALET := 26.0
const CAMION_SIN_PRISA: Array[float] = [2.2, 2.9, 2.9, 2.9]  ## Los demás esperan por esto, según la vuelta
const CAMION_CADA := 40.0  ## Segundos entre camión y camión
const LADO_CADA := 5.0  ## Y entre palet y palet, por los lados
## En los demás pedidos: el camión que hay que vaciar para cargar el nuestro
const PEDIDO_VACIAR := 3  ## Desde este puede tocar vaciar un camión: ver cortos.gd
const VACIAR_ANTES: Array[int] = [4, 6]  ## Con traspaleta y con toro
const VACIAR_SEGUNDOS := 22.0  ## Más por cada uno: hay que entrar a por él y dejarlo en el muelle
const MUELLE_LLENO_EUROS := 12  ## Por cada palet sacado o metido para otro camión
const PALETS_TRASPALETA := 6  ## Desde el segundo pedido. Más no caben sin apilar
const PALETS_TORO_MIN := 7
const PALETS_TORO_MAX := 10
## Largo del camino, en casillas
const CAMINO_BASE := 12
const CAMINO_PASO := 2  ## Lo que crece en cada pedido
const CAMINO_MAX := 34
## Tiempo del viaje: lo que se tarda a tope, por esto. Con cuidado se tarda 1,2 y, con tráfico, 1,26:
## yendo bien tienen que sobrar unos 10 segundos
const HOLGURA_VIAJE := 1.5
const HOLGURA_VIAJE_MIN := 1.35
const SEGUNDOS_RIVALES := 12.0  ## Más, por los camiones que cierran el paso

# Límites para apilar
const MAX_ALTURAS_CAJAS := 4  ## Cajas en un palet
## Alturas: un palet bajo es 1 y uno de cajas altas, 2. Encima de uno de cajas altas, nada
const ALTURA_SUELO := 4  ## En el almacén, para guardar
const ALTURA_CAMION := 3
const ALTURA_COMODA := 2  ## Palets que aconseja apilar el juego. Más, solo si no queda otro sitio
const MAX_VACIOS_APILADOS := 5
const MAX_CAIDAS := 3  ## Por pedido. A la tercera, despedido
const PEDIDOS_CON_AVISO := 2  ## Los primeros con el toro avisan en verde o rojo de lo que se cae

const OPACIDAD_BOTONES := 0.55  ## En el móvil, para ver lo que hay debajo. 1 = nada transparentes
const AVISO_TIEMPO := 15.0  ## El reloj se pone rojo al bajar de aquí

# --- Movimiento (velocidad y aceleración de cada vehículo: datos/vehiculos/) ---
const VELOCIDAD_HUECO := 0.18  ## Fracción de velocidad con el palet atascado

# --- Equilibrio, de -100 a 100 ---
const EMPUJE := 0.17  ## Por cada px/s que cambia la velocidad
const EMPUJE_VERTICAL := 0.6  ## Fracción del empuje al acelerar arriba o abajo
const EMPUJE_GIRO := 14.0  ## Al girar a velocidad máxima
## El toro ágil derrapa si al girar va hacia un lado más rápido que esto, en px/s
const TORO_DERRAPE := 60.0
const TORO_AGARRE := 330.0  ## Px/s que pierde por segundo hacia ese lado. Menos: derrapa más
const TORO_GIRO := 1.8  ## Cuánto más acelera hacia el lado nuevo
## El toro barato gira en el sitio y no va de lado
const TORO_VUELTA := 3.8  ## Radianes por segundo que gira: 90 grados en 0,4 s
const TORO_ATRAS := 0.8  ## Lo que corre marcha atrás, de lo que corre hacia delante
const TORO_ENCARA := 0.22  ## Radianes de error de la palanca o el dedo que se corrigen para ir recto
const TORO_AYUDA := 0.32  ## Lo más que se tuerce solo para encarar un palet
const TORO_SACAR := 52.0  ## Px que hay que retroceder tras dejar un palet para poder girar
## Las traspaletas: la rueda del timón y los rodillos de las púas, separados, así que hace falta espacio
const TIMON_LARGO := 90.0  ## Px entre la rueda y los rodillos. Más: giro más abierto
const TIMON_RODILLOS := 45.0  ## Del centro de la máquina a los rodillos
const TIMON_TOPE := 1.05  ## Radianes que tuerce la rueda como mucho. Menos: giro más abierto
const TIMON_CRUZADO := 1.5  ## Y sin sitio para girar así, casi de lado: pivota sobre las puntas
const TIMON_ROCE := 15  ## Px que se aparta sola al rozar una esquina
const TIMON_CARGA := 0.45  ## Lo que inclinan la carga las curvas: se gira andando, y no de golpe como el toro
const TIMON_VIVO := 2.2  ## Cuánto tuerce por lo que le falta
const TIMON_RAPIDO := 7.0  ## Radianes por segundo
const TIMON_TIRA := 100.0  ## Empujando, si se pulsa a más grados que estos de las púas, se da la vuelta y tira
const TIMON_EMPUJA := 50.0  ## Y tirando, si se pulsa a menos, empuja
const TIMON_BRAZO := 16.0  ## Lo que se separa Alex al tirar
const EMPUJE_CHOQUE := 0.12  ## Extra por px/s al chocar
const EMPUJE_BACHE := 42.0  ## Al pasar un bache a velocidad máxima
const VELOCIDAD_BACHE := 100.0  ## Por debajo, el bache no afecta
## Lo que se mueve la carga según su altura, de 1 a 4. Los palets bajos, como siempre
const ALTURA_RECTO: Array[float] = [1.0, 1.6, 2.3, 4.2]  ## Al arrancar, frenar o chocar
const ALTURA_GIRO: Array[float] = [1.0, 10.0, 14.0, 24.0]  ## Al girar
const DESPACIO := 0.5  ## Con la C, como la palanca a medias
const DESPACIO_CAMBIO := 0.35  ## Segundos que tarda en pasar de un ritmo al otro: sin tirón
const MUELLE_CASI_LLENO := 1  ## Con estos sitios libres o menos, avisa
const MUELLE_LLENO_CULPA := 20.0  ## Segundos así para decir, al perder, que ha sido por eso
const MUELLE_LLENO_SIN_APARTAR := 3  ## Y con estos palets de la M, o más, sin apartar
const ALTURA_DESPACIO := 0.5  ## Y lo que queda de eso yendo muy despacio
const ALTURA_ATADA := 0.6  ## Y si todo va con flejes o film
const GIRO_AGIL := 0.6  ## El ágil y la traspaleta giran de golpe: esto lo compensa
const RECUPERACION := 20.0  ## Por segundo, hacia el centro
const INCLINAR := 75.0  ## Por segundo, con Q / E o el botón
const EQUILIBRIO_CUIDADO := 40.0
const EQUILIBRIO_PELIGRO := 70.0

# --- Cuadrícula del suelo del camión ---
const CAMION_COLUMNAS := 4
const CAMION_FILAS := 3

# --- Puntos ---
const PUNTOS_PALET := 100
const PUNTOS_APILADO := 50  ## Extra por cada palet encima de otro
const PUNTOS_MEJOR_TIEMPO := 200  ## Al batir los segundos por palet
const PUNTOS_VIAJE := 200  ## Por llegar al destino
const PUNTOS_SEGUNDO := 10
const PUNTOS_CAJA_ROTA := -50
const ESTRELLA_RAPIDEZ := 0.2  ## Fracción que debe sobrar del tiempo de todo el pedido

# --- Táctil ---
const ARRASTRE_MAXIMO := 90.0  ## Px de arrastre para ir a tope
const ARRASTRE_MINIMO := 10.0
const ARRASTRE_INCLINAR := 60.0

# --- Averías: el puzle de los tubos ---
const AVERIA_TORO_SEGUNDOS := [25.0, 60.0]  ## Entre cuáles de la carga hace el ruido raro
const AVERIA_VIAJE := [0.3, 0.6]  ## Entre qué partes del camino sale el humo
const AVERIA_AVISO := 4.0  ## Segundos entre el aviso y la avería
const AVERIA_MECANICO := 150.0  ## Lo que cobra. Va a la deuda
const AVERIA_MERITOS := 1  ## Por arreglarla
const AVERIA_SOLTAR := 25.0  ## Euros, al cobrar, por soltar el líquido antes de tiempo
const AVERIA_HERRAMIENTAS := 12.0  ## Segundos de más antes de que salga, con las herramientas
const TUBOS_GIRADOS := 2  ## Los que se pueden tener girados a la vez en un tablero
const TUBO_RAPIDO := 2.0  ## Lo que corre el líquido en los amarillos
const TUBO_LENTO := 0.5  ## Y en los azules
const TUBO_SUELTO := 9.0  ## Cuánto más corre al pulsar "Soltar"
## `espera`: segundos hasta que sale. `paso`: los que tarda en llenar un tubo normal.
## `camino`: tubos que hacen falta. `cambios`: los que hay que hacer como poco, más o menos.
## `tapadas`, `rapidos` y `lentos`: de 0 a 1.
const AVERIAS: Array[Dictionary] = [
	{"id": "facil", "nombre": "FÁCIL", "lado": 4, "camino": [5, 8], "cambios": 4, "tapadas": 0.4, "bloques": 0, "rapidos": 0.0, "lentos": 0.12, "espera": 28.0, "paso": 3.4},
	{"id": "media", "nombre": "MEDIA", "lado": 5, "camino": [7, 11], "cambios": 5, "tapadas": 0.45, "bloques": 2, "rapidos": 0.0, "lentos": 0.12, "espera": 38.0, "paso": 3.0},
	{"id": "dificil", "nombre": "DIFÍCIL", "lado": 6, "camino": [9, 14], "cambios": 6, "tapadas": 0.45, "bloques": 4, "rapidos": 0.22, "lentos": 0.1, "espera": 50.0, "paso": 2.8},
]

# --- Marcha atrás: aparcar en el muelle ---
const APARCAR_VELOCIDAD := [105.0, 70.0]  ## Px/s adelante y atrás
const APARCAR_ACELERACION := 75.0
const APARCAR_FRENADA := 190.0
const APARCAR_GIRO := 40.0  ## Grados que giran las ruedas de delante
const APARCAR_VOLANTE := 2.2  ## Lo que tarda el volante: de recto a tope, medio segundo
const APARCAR_RAPIDO := 75.0  ## Segundos para las tres estrellas
const APARCAR_RISAS := 5  ## Maniobras desde las que se ríen
const APARCAR_BRONCA := 3  ## Con más golpes, bronca del jefe
const APARCAR_EUROS_GOLPE := 15.0
const APARCAR_EUROS_OTRO := 30.0  ## Que lo aparque otro
const APARCAR_SACUDE := 0.35  ## Lo que mueve la carga cada roce
## Uno por pedido. `plaza` y `camiones`: de izquierda a derecha, desde 0. `cosas`: qué, sitio y
## grados. `buenas`: maniobras para las tres estrellas. `holgura` y `grados`: lo que se perdona.
const APARCAR := {
	2: {"nombre": "FÁCIL", "plaza": 2, "camiones": {}, "cosas": [], "lineas": true, "buenas": 1, "holgura": 12.0, "grados": 9.0},
	5: {"nombre": "MEDIO", "plaza": 1, "camiones": {0: "verde", 2: "naranja"}, "cosas": [["cono", 318, 404, 0], ["cono", 478, 436, 0]],
		"lineas": true, "buenas": 1, "holgura": 5.0, "grados": 7.0},
	8: {"nombre": "DIFÍCIL", "plaza": 3, "camiones": {2: "naranja", 4: "verde"}, "cosas": [["coche", 300, 500, 0], ["palet", 470, 430, 0], ["palet", 1190, 470, 0]],
		"lineas": false, "buenas": 2, "holgura": 5.0, "grados": 7.0},
	11: {"nombre": "MUY DIFÍCIL", "plaza": 4, "camiones": {1: "verde", 3: "naranja"}, "cosas": [["barrera", 1212, 300, 90], ["barrera", 1212, 455, 90],
		["palet", 640, 360, 0], ["palet", 500, 440, 0]], "lineas": false, "buenas": 3, "holgura": 2.0, "grados": 6.0, "jefe": true},
}

# --- El paquete urgente: la moto ---
const MOTO_TIEMPO := 90.0  ## Segundos para llegar
const MOTO_VELOCIDAD := 620.0  ## Px/s en llano
const MOTO_ACELERACION := 520.0
const MOTO_FRENADA := 900.0
const MOTO_GRAVEDAD := 850.0  ## Poca, para volar más
const MOTO_INCLINA := 3.4  ## Radianes por segundo, en el aire
const MOTO_VOLTEA := 12.0  ## Hasta cuánto llega si se deja pulsado: da la vuelta entera
const MOTO_SEGUNDOS_TIRABUZON := 0.65  ## Lo que tarda. Si se cae antes de acabar, al suelo
const MOTO_CABALLITO := [1.7, 2.6]  ## Radianes por segundo que sube y que baja la rueda
const MOTO_CABALLITO_BIEN := 0.3  ## Desde aquí cuenta
const MOTO_CABALLITO_TOPE := 1.15  ## Más, y se cae hacia atrás
const MOTO_EUROS_PIRUETA := 15.0  ## Por cada vuelta o tirabuzón
const MOTO_EUROS_CABALLITO := 2.0  ## Por segundo a una rueda
const MOTO_EUROS_ESTILO := 120.0  ## Lo más que se cobra por hacer el cabra loca
const MOTO_AYUDA := 1.0  ## Lo que se endereza sola si no se toca nada
const MOTO_TORCIDA := 0.8  ## Radianes que puede ir torcida al caer. Más, al suelo
const MOTO_BIEN := 0.3  ## Con menos, bien caída: empujón
const MOTO_EMPUJON := 90.0  ## Px/s de regalo
const MOTO_SEGUNDOS_CAIDA := 2.2  ## En el suelo. Con lo que tarda en coger velocidad, unos 3
const MOTO_VUELVE := 220.0  ## Velocidad al levantarse
const MOTO_GOLPES := 3  ## Los que rompen el paquete
const MOTO_GOLPE_FUERTE := 700.0  ## Px/s contra el suelo para abollarlo
const MOTO_CHARCO := 230.0  ## Hasta cuánto frena el barro
const MOTO_AGUA := 430.0  ## Y el agua
const MOTO_TOPE := 250.0  ## Más despacio, un tronco o una roca solo paran
const MOTO_PAGO := 260.0  ## Por llegar a tiempo
const MOTO_EUROS_SEGUNDO := 4.0  ## Por cada uno que sobra
const MOTO_EUROS_PAQUETE := 45.0  ## Por cada golpe que no se ha llevado, hasta dos
const MOTO_EUROS_SALTO := 3.0  ## Por cada salto bien caído
const MOTO_ESTRELLA := 8.0  ## Segundos que tienen que sobrar para la tercera estrella
const MOTO_TARDE := 90.0  ## Lo que se cobra por entregarlo tarde o roto

# --- El reto de la torre ---
const TORRE_SEGUNDOS := 60.0  ## Para llevarla de A a B
const TORRE_MINIMO := 3  ## Cajas para poder plantarse
const TORRE_EUROS := 1.0  ## Por las cajas que llegan, al cuadrado
const TORRE_VAIVEN := 150.0  ## Px/s de la primera caja
const TORRE_VAIVEN_PASO := 5.5  ## Lo que acelera cada una
const TORRE_VAIVEN_MAX := 420.0
const TORRE_ANCHO := 130.0  ## Px que se aparta la caja a cada lado
const TORRE_APOYO := 0.6  ## Más fuera que esta parte de su ancho, se pierde
const TORRE_CLAVADA := 3.0  ## Px que se perdonan: queda recta
const TORRE_MENEO := 0.4  ## Lo que se mueve la carga vacía
const TORRE_TORO := 0.8  ## Con el toro se mueve menos
const TORRE_MENEO_CAJA := 0.2  ## Y lo que suma cada caja
const TORRE_SESGO := 60.0  ## Lo que tira por segundo una torre a punto de caerse
const TORRE_VENCE := 0.08  ## Por caja y segundo: lo que crece solo el desequilibrio
const TORRE_GOLPE := 130.0  ## Un golpe que mueve más que esto la tira entera
const TORRE_QUEDA := 45.0  ## El equilibrio después de perder una caja
const TORRE_PASO := 144.0  ## Px del paso estrecho, solo con el toro
