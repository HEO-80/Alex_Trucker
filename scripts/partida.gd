class_name Partida
## El ciclo del juego: cargar, viajar, descargar y el pedido siguiente. Reparte los
## puntos y el dinero de cada fase y dice qué escena toca. Los datos están en Guardado.

const ESCENAS := {"intro": "intro", "carga": "pantalla_1", "viaje": "viaje", "descarga": "pantalla_1", "oficina": "oficina"}

static var a_la_tienda := false  ## Se ha entrado en la tienda entre dos pedidos
static var producto_senalado := ""  ## El que marca la flecha al abrir la tienda


## Sigue la partida donde se dejó.
## Antes de cargar se eligen las cajas, si hay más de una clase.
static func continuar(arbol: SceneTree) -> void:
	a_la_tienda = false
	var escena: String = ESCENAS.get(Guardado.leer("fase"), "intro")
	if Guardado.leer("fase") == "carga" and Pedido.cajas_compradas().size() > 1:
		escena = "cajas"
	arbol.change_scene_to_file("res://escenas/%s.tscn" % escena)


static func tiene(producto: String) -> bool:
	return producto in Guardado.leer("compras")


## Si Alex ya trabaja por su cuenta, con su almacén y su camión.
static func propio() -> bool:
	return Guardado.leer("almacen") != ""


## Se queda sin tiempo: hay que repetir esa parte y el pedido ya no llega a tiempo.
static func tarde() -> void:
	Guardado.escribir("pedido_tarde", true)


# --- Méritos -----------------------------------------------------------------

## De 0 en adelante, según los méritos.
static func nivel() -> int:
	return Ajustes.MERITOS_NIVEL.filter(func(m: int) -> bool: return Guardado.leer("meritos") >= m).size() - 1


static func paga_nivel() -> float:
	return Ajustes.MERITOS_PAGA[nivel()]


static func tanto_por_ciento() -> int:
	return roundi((paga_nivel() - 1.0) * 100)


## Lo que falta para que se abran pedidos mejores. 0: ya están todos.
static func faltan_meritos() -> int:
	var n := nivel() + 1
	return 0 if n >= Ajustes.MERITOS_NIVEL.size() else Ajustes.MERITOS_NIVEL[n] - int(Guardado.leer("meritos"))


## Los de este pedido. Devuelve por qué se han ganado.
static func _dar_meritos() -> Array[String]:
	var motivos: Array[String] = []
	if not Guardado.leer("pedido_tarde"):
		motivos.append("a tiempo")
	if Guardado.leer("pedido_rotas") == 0.0:
		motivos.append("sin roturas")
	if Guardado.leer("pedido_precintado"):
		motivos.append("precintado")
	Guardado.sumar("meritos", motivos.size())
	return motivos


# --- Por tu cuenta -----------------------------------------------------------

## Deja al jefe: se queda con todo lo comprado. El dinero que sobra, los méritos y la
## habilidad siguen con Alex.
static func montar_almacen(tamano: String) -> void:
	Guardado.escribir("almacen", tamano, false)
	Guardado.escribir("compras", [], false)
	Guardado.escribir("caja", "carton", false)
	Guardado.escribir("flejes", 0.0, false)
	Guardado.escribir("sala_vista", false, false)
	_a_cero()
	Guardado.escribir("fase", "oficina")


static func puntos_almacen(palets: int, apilados: int, rotas: int) -> int:
	return palets * Ajustes.PUNTOS_PALET + apilados * Ajustes.PUNTOS_APILADO + rotas * Ajustes.PUNTOS_CAJA_ROTA


## Suma a las estadísticas al acabar una fase, se gane o se pierda.
static func anotar(palets: int, rotas: int) -> void:
	Guardado.sumar("palets_cargados", palets)
	Guardado.sumar("cajas_rotas", rotas)
	Guardado.guardar()


## Suma los puntos de una fase superada. El dinero se cobra al entregar.
static func puntuar(puntos: int) -> int:
	puntos = maxi(0, puntos)
	Guardado.sumar("puntos", puntos)
	Guardado.guardar()
	return puntos


## Lo que se paga por palet: sube con cada pedido.
static func euros_palet(n: int) -> float:
	return minf(Ajustes.EUROS_PALET_MAX, Ajustes.EUROS_PALET + Ajustes.EUROS_PALET_PASO * (n - 1))


## Paga el pedido entregado. Una parte va a la deuda, sin pasarse de lo que se debe.
## En "lineas", el recibo: [qué, euros, lo que explica el jefe la primera vez, con signo].
static func cobrar(palets: int, sobra: float, rotas: int) -> Dictionary:
	var segundos := int(sobra)
	var pago := roundf(palets * euros_palet(int(Guardado.leer("pedido"))))
	var extra := roundf(pago * (paga_nivel() - 1.0))
	var rapidez := segundos * Ajustes.EUROS_SEGUNDO
	var descuento := rotas * Ajustes.EUROS_CAJA_ROTA
	var total := maxf(0.0, pago + extra + rapidez - descuento)
	var debia: float = Guardado.leer("deuda")
	var a_deuda := minf(roundf(total * Ajustes.PARTE_DEUDA), debia)
	var antes: float = Guardado.leer("dinero")
	Guardado.sumar("dinero_ganado", total)
	Guardado.sumar("dinero", total - a_deuda)
	Guardado.sumar("deuda", -a_deuda)
	Guardado.guardar()
	var lineas := [
		["%d palets entregados" % palets, pago, "Por cada palet que llega, cobras.", true],
		["Pedido de nivel %d (+%d %%)" % [nivel() + 1, tanto_por_ciento()], extra, "Por tus méritos te encargan pedidos que pagan más.", true],
		["Rapidez: te %s %d s" % ["ha sobrado" if segundos == 1 else "han sobrado", segundos], rapidez, "Si llegas pronto, te doy un extra.", true],
		["%d %s" % [rotas, "caja rota" if rotas == 1 else "cajas rotas"], -descuento, "Caja rota, caja que pagas. Precinta los palets.", true],
		["Total del viaje", total, "Esto es lo que has ganado.", false],
	]
	if extra == 0.0:
		lineas.remove_at(1)
	if debia > 0:
		var parte := "la mitad" if Ajustes.PARTE_DEUDA == 0.5 else "%d %%" % roundi(Ajustes.PARTE_DEUDA * 100)
		lineas.append(["Pago de la deuda (%s)" % parte, -a_deuda, "De cada viaje, una parte es para lo que me debes.", true])
	lineas.append(["Para ti", total - a_deuda, "Y esto, para ti. Te lo has ganado.", false])
	if debia > 0:
		lineas.append(["Deuda pendiente", debia - a_deuda, "Lo que te queda por pagarme. ¡A trabajar!", false])
	return {"lineas": lineas, "total": total, "a_deuda": a_deuda, "dinero_antes": antes, "dinero": antes + total - a_deuda}


static func _sumar_fase(sobra: float, limite: float, rotas: int) -> void:
	Guardado.sumar("pedido_rotas", rotas)
	Guardado.sumar("pedido_sobra", sobra)
	Guardado.sumar("pedido_limite", limite)


## `carga`: [tipo, columna, fila, piso, precintado, rotas] de cada palet. Devuelve los puntos.
static func acabar_carga(carga: Array, apilados: int, rotas: int, sobra: float, limite: float) -> int:
	_sumar_fase(sobra, limite, rotas)
	Guardado.sumar("pedido_usado", limite - sobra)
	Guardado.escribir("carga", carga, false)
	Guardado.escribir("pedido_precintado", carga.all(func(c: Array) -> bool: return c[4]), false)
	Guardado.escribir("fase", "viaje", false)
	# El camión va a otro almacén: otro suelo y otras placas
	Guardado.escribir("suelo_pedido", Guardado.leer("pedido"), false)
	Guardado.escribir("suelo_semilla", Guardado.leer("semilla"), false)
	Guardado.escribir("placas", [], false)
	anotar(carga.size(), rotas)
	return puntuar(puntos_almacen(carga.size(), apilados, rotas) + int(sobra) * Ajustes.PUNTOS_SEGUNDO)


static func acabar_viaje(carga: Array, rotas: int, sobra: float, limite: float) -> int:
	_sumar_fase(sobra, limite, rotas)
	Guardado.escribir("carga", carga, false)
	Guardado.escribir("viaje_sobra", sobra, false)
	Guardado.escribir("fase", "descarga", false)
	anotar(0, rotas)
	return puntuar(Ajustes.PUNTOS_VIAJE + int(sobra) * Ajustes.PUNTOS_SEGUNDO + rotas * Ajustes.PUNTOS_CAJA_ROTA)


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
	puntuar(total)
	var c := cobrar(palets, Guardado.leer("viaje_sobra"), int(Guardado.leer("pedido_rotas")))
	var rapido: bool = Guardado.leer("pedido_sobra") >= Guardado.leer("pedido_limite") * Ajustes.ESTRELLA_RAPIDEZ
	var estrellas := 1 + int(Guardado.leer("pedido_rotas") == 0.0) + int(rapido)

	# Se cobra con el nivel que había al aceptarlo
	var era := nivel()
	var motivos := _dar_meritos()
	filas.append(["Méritos: %s" % (", ".join(motivos) if motivos else "ninguno"), "+%d" % motivos.size(), "icono_trofeo"])
	if nivel() > era:
		filas.append(["¡Se abren los pedidos de nivel %d!" % (nivel() + 1), "+%d %%" % tanto_por_ciento(), "icono_billetes"])

	Guardado.sumar("pedido", 1)
	Guardado.escribir("semilla", float(randi() % 1000000), false)
	if tiene("toro"):
		Guardado.sumar("pedidos_toro", 1)
	_a_cero()
	Guardado.guardar()
	c.filas = filas
	c.estrellas = estrellas
	return c


static func _a_cero() -> void:
	Guardado.escribir("fase", "carga", false)
	Guardado.escribir("carga", [], false)
	for clave in ["pedido_rotas", "pedido_sobra", "pedido_limite", "pedido_usado", "viaje_sobra", "pedido_caidas"]:
		Guardado.escribir(clave, 0.0, false)
	for clave in ["pedido_tarde", "pedido_precintado"]:
		Guardado.escribir(clave, false, false)
	if propio():
		Guardado.escribir("placas", [], false)  # se vuelve a su muelle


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
