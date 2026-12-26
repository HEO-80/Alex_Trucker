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
const EUROS_POR_PUNTO := 0.25  ## Lo que se cobra al acabar una prueba
const MULTA_CHOQUE := 50.0  ## Euros por cada golpe a un coche. Si no llega, va a la deuda
const CHOQUE_GRAVE := 320.0  ## Px/s entre los dos: a partir de aquí, game over
const PARTE_DEUDA := 0.5  ## Fracción del cobro que va a pagar la deuda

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
const SITIOS_ALMACEN := 6  ## Palets que caben en fila en el suelo

# --- Pedidos: cada vez más difíciles ---
const MAS_RAPIDO := 0.95  ## El tiempo se multiplica por esto en cada pedido, hasta su mínimo
const SEGUNDOS_BASE := 20.0
const SEGUNDOS_PALET := 20.0
const SEGUNDOS_PALET_MIN := 12.0
const PALETS_TRASPALETA := 6  ## Desde el segundo pedido. Más no caben sin apilar
const PALETS_TORO_MIN := 7
const PALETS_TORO_MAX := 10
## Largo del camino, en casillas
const CAMINO_BASE := 12
const CAMINO_PASO := 2  ## Lo que crece en cada pedido
const CAMINO_MAX := 34
## Tiempo del viaje: lo que se tarda a tope, por esto
const HOLGURA_VIAJE := 2.4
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
