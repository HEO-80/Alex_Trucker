class_name Partida
## El ciclo del juego: cargar, viajar, descargar y el pedido siguiente. Reparte los
## puntos y el dinero de cada fase y dice qué escena toca. Los datos están en Guardado.

const ESCENAS := {"intro": "intro", "carga": "pantalla_1", "viaje": "viaje", "descarga": "pantalla_1"}

static var a_la_tienda := false  ## Se ha entrado en la tienda entre dos pedidos


## Sigue la partida donde se dejó.
static func continuar(arbol: SceneTree) -> void:
	a_la_tienda = false
	arbol.change_scene_to_file("res://escenas/%s.tscn" % ESCENAS.get(Guardado.leer("fase"), "intro"))


static func tiene(producto: String) -> bool:
	return producto in Guardado.leer("compras")


static func puntos_almacen(palets: int, apilados: int, rotas: int) -> int:
	return palets * Ajustes.PUNTOS_PALET + apilados * Ajustes.PUNTOS_APILADO + rotas * Ajustes.PUNTOS_CAJA_ROTA


## Suma a las estadísticas al acabar una fase, se gane o se pierda.
static func anotar(palets: int, rotas: int) -> void:
	Guardado.sumar("palets_cargados", palets)
	Guardado.sumar("cajas_rotas", rotas)
	Guardado.guardar()


## Paga una fase superada. Una parte va a la deuda, sin pasarse de lo que se debe.
static func cobrar(puntos: int) -> Dictionary:
	puntos = maxi(0, puntos)
	var ganado := roundf(puntos * Ajustes.EUROS_POR_PUNTO)
	var a_deuda := minf(roundf(ganado * Ajustes.PARTE_DEUDA), Guardado.leer("deuda"))
	var antes: float = Guardado.leer("dinero")
	Guardado.sumar("dinero_ganado", ganado)
	Guardado.sumar("puntos", puntos)
	Guardado.sumar("dinero", ganado - a_deuda)
	Guardado.sumar("deuda", -a_deuda)
	Guardado.guardar()
	return {"puntos": puntos, "ganado": ganado, "a_deuda": a_deuda,
		"deuda": Guardado.leer("deuda"), "dinero_antes": antes, "dinero": Guardado.leer("dinero")}


static func _sumar_fase(sobra: float, limite: float, rotas: int) -> void:
	Guardado.sumar("pedido_rotas", rotas)
	Guardado.sumar("pedido_sobra", sobra)
	Guardado.sumar("pedido_limite", limite)


## `carga`: [tipo, columna, fila, piso] de cada palet.
static func acabar_carga(carga: Array, apilados: int, rotas: int, sobra: float, limite: float) -> Dictionary:
	_sumar_fase(sobra, limite, rotas)
	Guardado.sumar("pedido_usado", limite - sobra)
	Guardado.escribir("carga", carga, false)
	Guardado.escribir("fase", "viaje", false)
	anotar(carga.size(), rotas)
	return cobrar(puntos_almacen(carga.size(), apilados, rotas) + int(sobra) * Ajustes.PUNTOS_SEGUNDO)


static func acabar_viaje(rotas: int, sobra: float, limite: float) -> Dictionary:
	_sumar_fase(sobra, limite, rotas)
	Guardado.escribir("fase", "descarga", false)
	anotar(0, rotas)
	return cobrar(Ajustes.PUNTOS_VIAJE + int(sobra) * Ajustes.PUNTOS_SEGUNDO + rotas * Ajustes.PUNTOS_CAJA_ROTA)


## Cierra el pedido y prepara el siguiente. Devuelve el cobro, con "filas" y "estrellas".
static func acabar_descarga(palets: int, apilados: int, rotas: int, sobra: float, limite: float) -> Dictionary:
	_sumar_fase(sobra, limite, rotas)
	anotar(0, rotas)
	var ritmo: float = (Guardado.leer("pedido_usado") + limite - sobra) / (2.0 * palets)
	var mejor: float = Guardado.leer("mejor_ritmo")
	var batido := mejor > 0.0 and ritmo < mejor
	if mejor <= 0.0 or batido:
		Guardado.escribir("mejor_ritmo", ritmo, false)
	var filas := [
		["Palets: %d" % palets, "+%d" % (palets * Ajustes.PUNTOS_PALET)],
		["Palets apilados: %d" % apilados, "+%d" % (apilados * Ajustes.PUNTOS_APILADO)],
		["Segundos: %d" % int(sobra), "+%d" % (int(sobra) * Ajustes.PUNTOS_SEGUNDO)],
		["Cajas rotas: %d" % rotas, str(rotas * Ajustes.PUNTOS_CAJA_ROTA)],
	]
	var total := puntos_almacen(palets, apilados, rotas) + int(sobra) * Ajustes.PUNTOS_SEGUNDO
	if batido:
		filas.append(["Mejor ritmo batido", "+%d" % Ajustes.PUNTOS_MEJOR_TIEMPO])
		total += Ajustes.PUNTOS_MEJOR_TIEMPO
	filas.append(["TOTAL", str(maxi(0, total))])
	var rapido: bool = Guardado.leer("pedido_sobra") >= Guardado.leer("pedido_limite") * Ajustes.ESTRELLA_RAPIDEZ
	var estrellas := 1 + int(Guardado.leer("pedido_rotas") == 0.0) + int(rapido)

	Guardado.sumar("pedido", 1)
	Guardado.escribir("semilla", float(randi() % 1000000), false)
	if tiene("toro"):
		Guardado.sumar("pedidos_toro", 1)
	_a_cero()
	var c := cobrar(total)
	c.filas = filas
	c.estrellas = estrellas
	return c


static func _a_cero() -> void:
	Guardado.escribir("fase", "carga", false)
	Guardado.escribir("carga", [], false)
	for clave in ["pedido_rotas", "pedido_sobra", "pedido_limite", "pedido_usado", "pedido_caidas"]:
		Guardado.escribir(clave, 0.0, false)


## Despido o accidente grave: se pierde la carga y se vuelve a empezar este pedido.
## El dinero, los puntos y las compras se conservan.
static func game_over(rotas: int) -> void:
	_a_cero()
	anotar(0, rotas)


## Lo que cuesta un golpe. Si no hay dinero, sube la deuda.
static func multar(euros: float) -> void:
	var de_bolsillo := minf(euros, Guardado.leer("dinero"))
	Guardado.sumar("dinero", -de_bolsillo)
	Guardado.sumar("deuda", euros - de_bolsillo)
	Guardado.guardar()
