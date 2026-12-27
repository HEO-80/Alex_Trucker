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
const CAMION_ACELERACION := 130.0
const CAMION_FRENADA := 330.0
const CAMION_ROCE := 45.0  ## Lo que pierde al soltar el acelerador
const CAMION_MARCHA_ATRAS := 60.0
const CAMION_VELOCIDAD_ARCEN := 150.0
const CAMION_VELOCIDAD_HIERBA := 95.0  ## Fuera de la carretera
const CAMION_KMH := 90.0  ## Lo que marca a velocidad máxima
const CAMION_GIRO := 1.9  ## Radianes por segundo, despacio
const CAMION_GIRO_RAPIDO := 1.3  ## A velocidad máxima
const CAMION_AYUDA := 1.3  ## Radianes: si la flecha se aparta menos que esto de la carretera, el camión la sigue
const TRAFICO_VELOCIDAD_IDA := 140.0
const TRAFICO_VELOCIDAD_VUELTA := 170.0
## Dónde sale cada coche: [tipo, px desde el principio de su sentido]
const TRAFICO_IDA := [["azul", 3300.0], ["furgoneta", 6600.0]]
const TRAFICO_VUELTA := [["rojo", 3600.0], ["tractor", 5600.0], ["azul", 7600.0], ["furgoneta", 9300.0], ["rojo", 11300.0]]
const DEUDA_INICIAL := 5000

# --- Dinero (los precios de la tienda están en datos/productos/) ---
## Se cobra una vez por pedido, al entregarlo
const EUROS_PALET := 50.0  ## Por cada palet entregado, en el primer pedido
const EUROS_PALET_PASO := 3.0  ## Lo que sube en cada pedido
const EUROS_PALET_MAX := 120.0
const EUROS_SEGUNDO := 2.0  ## Por cada segundo que sobra en el viaje
const EUROS_CAJA_ROTA := 20.0  ## Lo que se descuenta por cada una
const MULTA_CHOQUE := 50.0  ## Euros por cada golpe a un coche. Si no llega, va a la deuda
const SEGUNDOS_SIN_CHOQUE := 4.0  ## Después de un golpe no se puede recibir otro
const CHOQUE_GRAVE := 320.0  ## Px/s entre los dos: a partir de aquí, game over
const PARTE_DEUDA := 0.5  ## Fracción del cobro que va a pagar la deuda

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
## Placas que hay en el estante de cada almacén
const PLACAS: Array[TipoPalet] = [
	preload("res://datos/placas/madera.tres"),
	preload("res://datos/placas/madera.tres"),
	preload("res://datos/placas/metal.tres"),
]
const SEPARA_HUECOS := 170.0  ## Px. Más juntos cerrarían el paso a la traspaleta
const SITIOS_ALMACEN := 6  ## Palets que caben en fila en el suelo

# --- Flejes ---
const SEGUNDOS_PRECINTO := 2.5  ## A mano, con el botón pulsado
const SEGUNDOS_ENFLEJADORA := 0.7  ## La máquina, sola
const PALETS_ROLLO := 10  ## Palets que se precintan con un rollo. El primero es de regalo
const TOQUE_CORTO := 0.25  ## Soltar el botón antes de esto es coger el palet, no precintarlo
const ROTAS_CAIDA_PRECINTADO := 1  ## Cajas que se rompen si cae un palet precintado
const PEDIDOS_CON_AVISO_FLEJES := 2  ## Los primeros recuerdan que hay que precintar

# --- Herramientas ---
const SEGUNDOS_CEMENTO := 3.0  ## Arreglar un bache o un hueco, con el botón pulsado

# --- La carga en la carretera ---
## Cada sacudida se suma al palet y, al llegar a 1, se rompe una caja. Se multiplica por
## la inestabilidad del palet, así las torres sufren más.
const PRECINTADO_AGUANTA := 0.1  ## Lo que le llega a uno precintado
const SUELTO_APILADO := 1.5  ## Suelto, con otro palet encima o debajo
const FRENADA_SUAVE := 120.0  ## Px/s que se pueden perder de un frenazo sin que se mueva nada
const DANO_FRENAZO := 0.6  ## Por perder de golpe toda la velocidad
const VELOCIDAD_CURVA := 200.0  ## Más despacio, girar no mueve la carga. Son 64 km/h
const DANO_CURVA := 0.25  ## Por radián girado a velocidad máxima. Una curva son 1,6
const DANO_BACHE := 0.3  ## Al pasarlo a velocidad máxima
const VELOCIDAD_BACHE_CARRETERA := 150.0  ## Más despacio no pasa nada
const DANO_GOLPE := 0.5  ## Por cada 100 px/s del choque, además de la caja segura
const SUSPENSION_NUEVA := 0.7  ## Lo que le llega a la carga con el camión nuevo
const VELOCIDAD_SUSTO := 90.0  ## Más despacio, el que cruza se aparta y no pasa nada
const DANO_SUSTO := 0.35  ## El frenazo que da Alex si se echa encima de alguien que cruza
const SUSTO_FRENA := 0.3  ## Fracción de velocidad con la que se queda
const HUECO_CRUCES := 2300.0  ## Px entre personas o animales que cruzan, al principio
const HUECO_CRUCES_MIN := 1300.0
const PEDIDO_PIQUETES := 2  ## Desde este pedido hay una carretera cortada
const PEDIDO_DOS_PIQUETES := 7
const SEGUNDOS_PIQUETE := 6.0  ## Más, por cada una, para buscar otro camino
const HUECO_BACHES := 1500.0  ## Px entre baches de la carretera, al principio
const HUECO_BACHES_MIN := 800.0

# --- Pedidos: cada vez más difíciles ---
const MAS_RAPIDO := 0.95  ## El tiempo se multiplica por esto en cada pedido, hasta su mínimo
const SEGUNDOS_BASE := 20.0
const SEGUNDOS_PALET := 26.0
const SEGUNDOS_PALET_MIN := 24.0
const SEGUNDOS_PLACAS := 25.0  ## Más, al cargar, para preparar el suelo
const SEGUNDOS_FLEJES := 14.0  ## Más por palet, al cargar, para llevarlo a precintar
const PALETS_TRASPALETA := 6  ## Desde el segundo pedido. Más no caben sin apilar
const PALETS_TORO_MIN := 7
const PALETS_TORO_MAX := 10
## Largo del camino, en casillas
const CAMINO_BASE := 12
const CAMINO_PASO := 2  ## Lo que crece en cada pedido
const CAMINO_MAX := 34
## Tiempo del viaje: lo que se tarda a tope, por esto
const HOLGURA_VIAJE := 2.2
const HOLGURA_VIAJE_MIN := 1.8

# Límites para apilar
const MAX_ALTURAS_CAJAS := 4  ## Cajas en un palet
const MAX_CARGADOS_APILADOS := 2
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
const EMPUJE_CHOQUE := 0.12  ## Extra por px/s al chocar
const EMPUJE_BACHE := 42.0  ## Al pasar un bache a velocidad máxima
const VELOCIDAD_BACHE := 100.0  ## Por debajo, el bache no afecta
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
const ESTRELLA_RAPIDEZ := 0.3  ## Fracción que debe sobrar del tiempo de todo el pedido

# --- Táctil ---
const ARRASTRE_MAXIMO := 90.0  ## Px de arrastre para ir a tope
const ARRASTRE_MINIMO := 10.0
const ARRASTRE_INCLINAR := 60.0
