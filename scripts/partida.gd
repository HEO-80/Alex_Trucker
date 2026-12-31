class_name Partida
## El ciclo del juego: cargar, viajar, descargar y el pedido siguiente. Reparte los
## puntos y el dinero de cada fase y dice qué escena toca. Los datos están en Guardado.

const ESCENAS := {"intro": "intro", "carga": "pantalla_1", "viaje": "viaje", "descarga": "pantalla_1", "vuelta": "viaje", "oficina": "oficina", "final": "continuara"}

static var a_la_tienda := false  ## Se ha entrado en la tienda entre dos pedidos
static var producto_senalado := ""  ## El que marca la flecha al abrir la tienda


## Sigue la partida donde se dejó.
## Antes de cargar se eligen las cajas, si hay más de una clase.
static func continuar(arbol: SceneTree) -> void:
	a_la_tienda = false
	if Probar.activa and Guardado.leer("fase") not in ["oficina", "final"]:
		Probar.acabar()
		return
	if Guardado.leer("fase") == "carga":
		_montar_compras()
		Cortos.activo = false
		if not Probar.activa:
			Cortos.preparar(int(Guardado.leer("pedido")))
			if Cortos.toca():
				arbol.change_scene_to_file("res://escenas/corto.tscn")
				return
	var escena: String = ESCENAS.get(Guardado.leer("fase"), "intro")
	if Guardado.leer("fase") == "descarga" and Pedido.especial(int(Guardado.leer("pedido"))) == "curling":
		escena = "curling"
	if Guardado.leer("fase") == "descarga" and toca_aparcar():
		escena = "aparcar"
	if Guardado.leer("fase") == "carga" and Pedido.cajas_compradas().size() > 1 and not Pedido.de_neveras(int(Guardado.leer("pedido"))):
		escena = "cajas"
	if Guardado.leer("fase") == "carga" and Pedido.especial(int(Guardado.leer("pedido"))) == "moto":
		escena = "moto"
	if Guardado.leer("fase") == "carga" and Pedido.especial(int(Guardado.leer("pedido"))) == "torre" and Guardado.leer("torre_ofrecida") != Guardado.leer("pedido"):
		escena = "torre"
		Torre.desde_menu = false
		Torre.maquina = ""
	if Guardado.leer("fase") == "carga" and load("res://scripts/encargo.gd").toca():
		escena = "encargo"
	arbol.change_scene_to_file("res://escenas/%s.tscn" % escena)


## La tienda se abre en el pedido 3, cuando el jefe la enseña.
static func tienda_abierta() -> bool:
	var n: float = Guardado.leer("pedido")
	return propio() or n > Ajustes.PEDIDO_TIENDA or (n == Ajustes.PEDIDO_TIENDA and Guardado.leer("tienda_presentada"))


## En el almacén: lo que se ha comprado para el camión y el toro, a su sitio.
static func _montar_compras() -> void:
	for id: String in Guardado.leer("por_montar"):
		Guardado.leer("compras").append(id)
		if id in ["toro", "toro_agil"]:  # el primero viene casi sin batería: así se aprende a cambiarla
			Guardado.escribir("bateria", 1.0 if Guardado.leer("bateria_explicada") else Ajustes.BATERIA_AVISO, false)
			Guardado.escribir("bateria_dura", 1.0, false)
		if Ajustes.ESTRENOS.has(id):
			Guardado.leer("estrena").append(id)
	if Guardado.leer("por_montar"):
		Guardado.escribir("por_montar", [])


## Si al llegar hay que meter el camión marcha atrás.
static func toca_aparcar() -> bool:
	return not Guardado.leer("aparcado") and patio() > 0


## Qué patio, por su número en Ajustes.APARCAR. 0: se aparca solo.
static func patio() -> int:
	var n := int(Guardado.leer("pedido"))
	return Ajustes.PATIOS[Vueltas.grado(n)] if Pedido.especial(n) == "aparcar" else 0


## Ya está en el muelle. Lo de los golpes o lo que cobra quien lo ha aparcado va al recibo.
static func acabar_aparcar(golpes: int, rotas: int, otro: bool) -> void:
	Guardado.escribir("aparcado", true, false)
	Guardado.escribir("aparcar_medias", [0.0, 0.0, 0.0, 0.0], false)
	Guardado.sumar("pedido_rotas", rotas)
	anotar(0, rotas)
	if golpes > 0:
		apuntar("Golpes al aparcar", -golpes * Ajustes.APARCAR_EUROS_GOLPE)
	if otro:
		apuntar("Te lo ha aparcado otro", -Ajustes.APARCAR_EUROS_OTRO)
	Guardado.guardar()


## Este reto ya se ha ofrecido: no vuelve a salir hasta la próxima vuelta.
static func reto_visto() -> void:
	Guardado.escribir("torre_ofrecida", Guardado.leer("pedido"))


## Lo que le cuesta algo a Alex. Lo que no pueda pagar ahora, sale en el cobro.
static func gastar(euros: float, motivo: String) -> void:
	var ahora := minf(euros, Guardado.leer("dinero"))
	Guardado.sumar("dinero", -ahora)
	if euros > ahora:
		apuntar(motivo, ahora - euros)


## Se suma o se resta en el próximo cobro, con su motivo.
static func apuntar(motivo: String, euros: float) -> void:
	for a: Array in Guardado.leer("apuntes"):
		if a[0] == motivo:
			a[1] += euros
			Guardado.guardar()
			return
	Guardado.leer("apuntes").append([motivo, euros])
	Guardado.guardar()


## No le ha cogido el teléfono al jefe ni a la segunda. `parte`: según la excusa.
## Devuelve los méritos que quita.
static func planton(parte := 1.0) -> int:
	return _enfadar("No cogiste el teléfono", Ajustes.PLANTON_EUROS * parte, roundi(Ajustes.PLANTON_MERITOS * parte))


## Al jefe le ha saltado el contestador: se enfada menos.
static func contestador_jefe() -> int:
	return _enfadar("Al %s le saltó el contestador" % ("cliente" if propio() else "jefe"), Ajustes.CONTESTADOR_EUROS, Ajustes.CONTESTADOR_MERITOS)


static func _enfadar(motivo: String, euros: float, meritos: int) -> int:
	Guardado.escribir("meritos", maxf(0.0, Guardado.leer("meritos") - meritos), false)
	apuntar(motivo, -roundf(euros))
	return meritos


## Si hay contestador y está encendido.
static func contestador() -> bool:
	return tiene("contestador") and Guardado.leer("contestador_activo")


static func multa_policia(euros: float) -> void:
	Guardado.sumar("multas", 1)
	Guardado.sumar("dinero_multas", euros)
	multar(euros, "Multa de la policía")


## Multas, golpes y mecánico nunca salen del bolsillo: los paga el jefe y Alex se los debe.
## Por su cuenta ya no hay jefe: se descuentan del próximo cobro.
static func a_deber(euros: float, motivo: String) -> void:
	if propio():
		apuntar(motivo, -euros)
	else:
		Guardado.sumar("deuda", euros)
		Guardado.guardar()


static func _contar_multa(bolsillo: float, deuda: float, cobro: float) -> void:
	var m: Array = Guardado.leer("viaje_multas")
	Guardado.escribir("viaje_multas", [m[0] + bolsillo, m[1] + deuda, m[2] + cobro])


## El viaje se repite desde el principio: sus golpes y multas no se cobran dos veces.
static func devolver_multas() -> void:
	var m: Array = Guardado.leer("viaje_multas")
	Guardado.sumar("dinero", m[0])
	Guardado.sumar("deuda", -m[1])
	if m[2] > 0:
		var queda: float = m[2]
		for a: Array in Guardado.leer("apuntes"):
			if a[0] in ["Golpes con el camión", "Multa de la policía"]:
				var quita := minf(queda, -a[1])
				a[1] += quita
				queda -= quita
		Guardado.escribir("apuntes", Guardado.leer("apuntes").filter(func(a: Array) -> bool: return a[1] != 0), false)
	Guardado.escribir("viaje_multas", [0.0, 0.0, 0.0])


## Cómo está Alex en el pedido que empieza.
static func _sentir() -> void:
	var va: float = Guardado.leer("pedido") - 1  # el que acaba de entregar
	var bien: bool = Guardado.leer("pedido_fiesta") == va or (Guardado.leer("novia_conocida") and Guardado.leer("corazones") >= Ajustes.CORAZONES)
	var ruptura: float = Guardado.leer("pedido_ruptura")
	var mal: bool = ruptura > 0 and va < ruptura + Ajustes.PEDIDOS_TRISTE
	Guardado.escribir("animo", float(int(bien) - int(mal)), false)


## Por cuánto se multiplica lo que se mueve la carga según el ánimo.
static func meneo() -> float:
	var animo: float = Guardado.leer("animo")
	return Ajustes.MENEO_CONTENTO if animo > 0 else (Ajustes.MENEO_TRISTE if animo < 0 else 1.0)


## La cara para los marcadores, o nada si está normal.
static func cara_animo() -> String:
	var animo: float = Guardado.leer("animo")
	return "cara_contento" if animo > 0 else ("cara_triste" if animo < 0 else "")


## "toro" vale para cualquiera de los dos.
static func tiene(producto: String) -> bool:
	return producto in Guardado.leer("compras") or (producto == "toro" and toro_agil())


static func toro_agil() -> bool:
	return "toro_agil" in Guardado.leer("compras")


## El nivel de una pieza del camión, de 0 a 3. Está en "compras" una vez por nivel.
static func pieza(id: String) -> int:
	return mini(Guardado.leer("compras").count(id), Ajustes.NIVELES_PIEZA)


## El camión nuevo, o el viejo con todas las piezas al máximo.
static func camion_fino() -> bool:
	return propio() or Ajustes.PIEZAS.slice(0, Ajustes.PIEZAS_FINO).all(func(id: String) -> bool: return pieza(id) == Ajustes.NIVELES_PIEZA)


## Si Alex ya trabaja por su cuenta, con su almacén y su camión.
static func propio() -> bool:
	return Guardado.leer("almacen") != ""


## Si ya puede dejar al jefe: ha hecho el último pedido, no debe nada y le llega el dinero.
static func puede_irse() -> bool:
	var almacen: Producto = Producto.uno("almacen")
	return not propio() and Guardado.leer("pedido") > Vueltas.ultimo() and Guardado.leer("deuda") <= 0 and Guardado.leer("dinero") >= almacen.cuesta()


## Se queda sin tiempo: hay que repetir esa parte y el pedido ya no llega a tiempo.
static func tarde() -> void:
	Guardado.escribir("pedido_tarde", true)


# --- Méritos -----------------------------------------------------------------

## De 0 en adelante, según los méritos.
static func nivel() -> int:
	return Ajustes.MERITOS_NIVEL.filter(func(m: int) -> bool: return Guardado.leer("meritos") >= m).size() - 1


static func paga_nivel() -> float:
	return Ajustes.MERITOS_PAGA[nivel()]


## Lo que pesa lo que lleva el camión: según la caja y lo lleno que vaya. 1: seis toneladas.
static func peso() -> float:
	var caja: float = 1.0 if Pedido.sin_flejes(int(Guardado.leer("pedido"))) else Ajustes.PESO_CAJA.get(Pedido.caja(), 0.5)
	return Guardado.leer("carga").reduce(func(s: float, c: Array) -> float: return s + caja * (Ajustes.PESO_PESADO if c[0] == "pesado" else 1.0), 0.0) / Ajustes.PALETS_TORO_MAX


## Lo que le queda al camión de "corre", "acelera", "frena" o "gira" por lo que lleva, de 0 a 1.
## Lo lleno que va se nota con cualquier caja; las que pesan quitan además su porcentaje.
static func lastre(que: String) -> float:
	var sin_flejes := Pedido.sin_flejes(int(Guardado.leer("pedido")))
	var caja := Pedido.caja()
	var p: float = peso() * (1.0 if sin_flejes else Ajustes.PESO_CAJA.carton / Ajustes.PESO_CAJA.get(caja, 0.5))
	var queda: float = 1.0 / (1.0 + p * {"corre": Ajustes.PESO_CORRE, "acelera": Ajustes.PESO_ACELERA, "frena": Ajustes.PESO_FRENA, "gira": Ajustes.PESO_GIRA}[que])
	if sin_flejes or not Ajustes.LASTRE.has(caja):
		return queda
	return queda * (1.0 - Ajustes.LASTRE[caja][que] * minf(1.0, Guardado.leer("carga").size() / Ajustes.LASTRE_LLENO))


static func kilos() -> String:
	return Ui.euros(roundf(peso() * Ajustes.PESO_KILOS / 100.0) * 100.0).replace("€", "kg")


## Lo que tira la carga en una curva sin moverse. El medidor y el daño usan lo mismo.
static func giro_suave() -> float:
	return Ajustes.GIRO_SUAVE / Ajustes.DIRECCION_RADIO[pieza("direccion")] * Ajustes.ESTABILIDAD_CURVA[pieza("estabilidad")]


static func frenada_suave() -> float:
	return Ajustes.FRENADA_SUAVE * Ajustes.FRENOS_AGUANTA[pieza("frenos")]


## Por cuánto se multiplica lo que se paga en esta vuelta.
static func paga_vuelta(n := int(Guardado.leer("pedido"))) -> float:
	return 1.0 + Ajustes.PAGA_VUELTA[Vueltas.grado(n)]


## Lo que pagan de más por lo que ha comprado Alex.
static func paga_mejoras() -> float:
	var suma := 0.0
	for id: String in Ajustes.MEJORAS:
		if tiene(id) and (not Pedido.CAJAS.has(id) or (Guardado.leer("caja") == id and not Pedido.sin_flejes(int(Guardado.leer("pedido"))))):
			suma += Ajustes.MEJORAS[id] * (pieza(id) if id in Ajustes.PIEZAS else 1)
	return suma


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
	if Guardado.leer("pedido_rotas") + Guardado.leer("pedido_perdidos") == 0.0:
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
	Guardado.escribir("existencias", [], false)
	# Lo suyo se lo lleva: el móvil y el manos libres
	Guardado.escribir("compras", Guardado.leer("compras").filter(Producto.es_de_alex), false)
	Guardado.escribir("por_montar", [], false)
	Guardado.escribir("caja", "carton", false)
	Guardado.escribir("cajas_usos", {}, false)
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


## Lo que se paga por palet: sube con cada pedido de la primera vuelta. En las demás es
## siempre lo mismo, y paga_vuelta() lo sube.
static func euros_palet(n: int) -> float:
	if Vueltas.vuelta(n) > 0:
		return Ajustes.EUROS_PALET_VUELTAS
	return minf(Ajustes.EUROS_PALET_MAX, Ajustes.EUROS_PALET + Ajustes.EUROS_PALET_PASO * (n - 1))


static func film_abierto() -> bool:
	return Guardado.leer("pedido") >= Ajustes.PEDIDO_FILM


## Lo que hay para este pedido de "flejes", "film", "placa_madera" o "placa_metal", con el
## paquete que se haya comprado para él. Todo el almacén lo pide aquí.
static func material(que: String) -> int:
	if que == "film" and not film_abierto():
		return 0
	var n := int(Ajustes.MATERIAL[que])
	for id: String in Guardado.leer("material_comprado"):
		if Ajustes.PAQUETE[id][0] == que:
			n += Ajustes.PAQUETE[id][1]
	return n


## Paga el pedido entregado. Una parte va a la deuda, sin pasarse de lo que se debe.
## En "lineas", el recibo: [qué, euros, lo que explica el jefe la primera vez, con signo].
## `parte_rotas`: lo que se paga de las cajas rotas, según la excusa.
static func cobrar(palets: int, sobra: float, rotas: int, parte_rotas := 1.0) -> Dictionary:
	var segundos := int(sobra)
	var pago := roundf(palets * euros_palet(int(Guardado.leer("pedido"))))
	var extra := roundf(pago * (paga_nivel() - 1.0))
	var mejoras := roundf(pago * paga_mejoras())
	var rapidez := segundos * Ajustes.EUROS_SEGUNDO
	# En el primero todavía no se han explicado los flejes: el jefe riñe, pero no descuenta
	var perdona: bool = Guardado.leer("pedido") <= Ajustes.PEDIDO_SIN_DESCUENTO and rotas > 0
	var tope := roundf(pago * Ajustes.ROTAS_TOPE)
	var descuento := 0.0 if perdona else minf(roundf(rotas * Ajustes.EUROS_CAJA_ROTA * parte_rotas), tope)
	var nota := ": en el primer pedido no se pagan" if perdona else (": como mucho, la mitad de los palets" if descuento == tope and rotas > 0 else "")
	var neveras := Pedido.de_neveras(int(Guardado.leer("pedido")))
	var lineas := [
		["Viaje hecho", Ajustes.EUROS_VIAJE, "Por llevar el pedido, una parte fija.", true],
		["%d %s" % [palets, "neveras entregadas" if neveras else "palets entregados"], pago, "Por cada palet que llega, cobras.", true],
		["Pedido de nivel %d (+%d %%)" % [nivel() + 1, tanto_por_ciento()], extra, "Por tus méritos te encargan pedidos que pagan más.", true],
		["Rapidez: te %s %d s" % ["ha sobrado" if segundos == 1 else "han sobrado", segundos], rapidez, "Si llegas pronto, te doy un extra.", true],
		["%d %s" % [rotas, ("nevera rota" if neveras else "caja rota") if rotas == 1 else ("neveras rotas" if neveras else "cajas rotas")] + nota, -descuento, "Caja rota, caja que pagas. Precinta los palets.", true],
	]
	if mejoras > 0.0:
		lineas.insert(3, ["Tus compras (+%d %%)" % roundi(paga_mejoras() * 100), mejoras, "Con mejor material, el cliente paga más.", true])
	if extra == 0.0:
		lineas.remove_at(2)
	var caidos := int(Guardado.leer("pedido_perdidos"))
	if caidos:
		lineas.insert(2, ["%d %s: no se %s" % [caidos, ("nevera caída" if neveras else "palet caído") if caidos == 1 else ("neveras caídas" if neveras else "palets caídos"), "cobra" if caidos == 1 else "cobran"], 0.0, "Lo que se cae suelto se pierde. Y no se cobra.", true])
	if paga_vuelta() > 1.0:
		lineas.insert(2, _linea_vuelta(pago + Ajustes.EUROS_VIAJE))
	return _repartir(lineas)


static func _linea_vuelta(pago: float) -> Array:
	var v := Vueltas.vuelta(int(Guardado.leer("pedido")))
	return ["Vuelta %d (+%d %%)" % [v + 1, roundi((paga_vuelta() - 1.0) * 100)], roundf(pago * (paga_vuelta() - 1.0)), "Cada vuelta es más difícil, y paga más.", true]


## Suma las líneas y lo que haya apuntado, y separa lo de la deuda.
static func _repartir(lineas: Array) -> Dictionary:
	for a: Array in Guardado.leer("apuntes"):
		lineas.append([a[0], a[1], "", true])
	Guardado.escribir("apuntes", [], false)
	var total := 0.0
	for l: Array in lineas:
		total += l[1]
	# Por mal que haya ido, Alex se lleva una parte de lo que paga el pedido
	var bruto: float = lineas.reduce(func(s: float, l: Array) -> float: return s + maxf(0.0, l[1]), 0.0)
	var minimo := ceilf(bruto * Ajustes.MINIMO_BOLSILLO)
	if total < minimo:
		lineas.append(["Mínimo que cobras siempre", minimo - total, "", true])
		total = minimo
	var debia: float = Guardado.leer("deuda")
	var mitad := roundf(total * Ajustes.PARTE_DEUDA)
	var a_deuda := minf(minf(mitad, debia), total - minimo)
	var antes: float = Guardado.leer("dinero")
	Guardado.sumar("dinero_ganado", total)
	Guardado.sumar("dinero", total - a_deuda)
	Guardado.sumar("deuda", -a_deuda)
	Guardado.guardar()
	lineas.append(["Total del viaje", total, "Esto es lo que has ganado.", false])
	if debia > 0:
		var parte := "la mitad" if Ajustes.PARTE_DEUDA == 0.5 else "%d %%" % roundi(Ajustes.PARTE_DEUDA * 100)
		lineas.append(["Pago de la deuda" + (" (%s)" % parte if a_deuda == mitad or a_deuda == debia else ": lo que se puede"), -a_deuda, "De cada viaje, una parte es para lo que me debes.", true])
	lineas.append(["Para ti", total - a_deuda, "Y esto, para ti. Te lo has ganado.", false])
	if debia > 0:
		lineas.append(["Deuda pendiente", debia - a_deuda, "Lo que te queda por pagarme. ¡A trabajar!", false])
	return {"lineas": lineas, "total": total, "a_deuda": a_deuda, "dinero_antes": antes, "dinero": antes + total - a_deuda}


static func _sumar_fase(sobra: float, limite: float, rotas: int) -> void:
	Guardado.sumar("pedido_rotas", rotas)
	Guardado.sumar("pedido_sobra", sobra)
	Guardado.sumar("pedido_limite", limite)


## `carga`: [tipo, columna, fila, piso, precintado, rotas] de cada palet. Devuelve los puntos.
## Nivel de equilibrio de Alex, desde 0. Lleva juntos un palet más que su nivel.
static func nivel_equilibrio() -> int:
	return Ajustes.EQUILIBRIO_NIVELES.filter(func(n: float) -> bool: return Guardado.leer("equilibrio") >= n).size()


static func juntos() -> int:
	return 1 + nivel_equilibrio()


## Lo que se le mueve la carga a Alex por lo que ya sabe: 1 al empezar, menos después.
static func calma() -> float:
	return Guardado.leer("habilidad") * (1.0 - nivel_equilibrio() * Ajustes.EQUILIBRIO_CALMA)


static func acabar_carga(carga: Array, apilados: int, rotas: int, sobra: float, limite: float) -> int:
	_sumar_fase(sobra, limite, rotas)
	Guardado.sumar("equilibrio", carga.size())
	Guardado.sumar("pedido_usado", limite - sobra)
	Guardado.escribir("carga", carga, false)
	Guardado.escribir("pedido_precintado", carga.all(func(c: Array) -> bool: return c[4] or c[0] == "nevera"), false)
	Guardado.escribir("fase", "viaje", false)
	# Allí se descarga, con otro suelo. Se carga siempre en el nuestro
	Guardado.escribir("suelo_pedido", Guardado.leer("pedido"), false)
	Guardado.escribir("suelo_semilla", Guardado.leer("semilla"), false)
	anotar(carga.size(), rotas)
	return puntuar(puntos_almacen(carga.size(), apilados, rotas) + int(sobra) * Ajustes.PUNTOS_SEGUNDO)


static func acabar_viaje(carga: Array, rotas: int, sobra: float, limite: float) -> int:
	_sumar_fase(sobra, limite, rotas)
	Guardado.escribir("carga", carga, false)
	ViajeGuardado.borrar(false)
	Guardado.escribir("viaje_multas", [0.0, 0.0, 0.0], false)
	Guardado.escribir("viaje_sobra", sobra, false)
	Guardado.escribir("fase", "descarga", false)
	anotar(0, rotas)
	return puntuar(Ajustes.PUNTOS_VIAJE + int(sobra) * Ajustes.PUNTOS_SEGUNDO + rotas * Ajustes.PUNTOS_CAJA_ROTA)


## Los palets que da un cliente para traerlos al taller, conduciendo.
static func empezar_vuelta() -> void:
	Guardado.leer("corto").traidos = []
	Guardado.escribir("carga", Existencias.llegan("traer"), false)
	ViajeGuardado.borrar(false)
	Guardado.escribir("fase", "vuelta")


## Ha llegado al taller, o los ha perdido por el camino (`carga` vacía).
static func acabar_vuelta(carga: Array) -> void:
	var c: Dictionary = Guardado.leer("corto")
	c.traidos = carga
	c.paso = "aparcar"
	Guardado.escribir("carga", [], false)
	ViajeGuardado.borrar(false)
	Guardado.escribir("viaje_multas", [0.0, 0.0, 0.0], false)
	Guardado.escribir("fase", "carga")


## Cierra el pedido y prepara el siguiente. Devuelve el cobro, con "filas" y "estrellas".
static func acabar_descarga(palets: int, apilados: int, rotas: int, sobra: float, limite: float, parte_rotas := 1.0) -> Dictionary:
	_sumar_fase(sobra, limite, rotas)
	anotar(0, rotas)
	var ritmo: float = (Guardado.leer("pedido_usado") + limite - sobra) / (2.0 * maxi(1, palets))
	var mejor: float = Guardado.leer("mejor_ritmo")
	var batido := mejor > 0.0 and ritmo < mejor
	if mejor <= 0.0 or batido:
		Guardado.escribir("mejor_ritmo", ritmo, false)
	var filas := [
		["%s: %d" % ["Neveras" if Pedido.de_neveras(int(Guardado.leer("pedido"))) else "Palets", palets], "+%d" % (palets * Ajustes.PUNTOS_PALET)],
		["Palets apilados: %d" % apilados, "+%d" % (apilados * Ajustes.PUNTOS_APILADO)],
		["Segundos: %d" % int(sobra), "+%d" % (int(sobra) * Ajustes.PUNTOS_SEGUNDO)],
		["Rotas al descargar: %d" % rotas, str(rotas * Ajustes.PUNTOS_CAJA_ROTA)],
	]
	var total := puntos_almacen(palets, apilados, rotas) + int(sobra) * Ajustes.PUNTOS_SEGUNDO
	if batido:
		filas.append(["Mejor ritmo batido", "+%d" % Ajustes.PUNTOS_MEJOR_TIEMPO])
		total += Ajustes.PUNTOS_MEJOR_TIEMPO
	filas.append(["TOTAL", str(maxi(0, total))])
	puntuar(total)
	var c := cobrar(palets, Guardado.leer("viaje_sobra"), int(Guardado.leer("pedido_rotas")), parte_rotas)
	var rapido: bool = Guardado.leer("pedido_sobra") >= Guardado.leer("pedido_limite") * Ajustes.ESTRELLA_RAPIDEZ
	var estrellas := 1 + int(Guardado.leer("pedido_rotas") + Guardado.leer("pedido_perdidos") == 0.0) + int(rapido)

	# Se cobra con el nivel que había al aceptarlo
	var era := nivel()
	var motivos := _dar_meritos()
	filas.append(["Méritos: %s" % (", ".join(motivos) if motivos else "ninguno"), "+%d" % motivos.size(), "icono_trofeo"])
	if nivel() > era:
		filas.append(["¡Se abren los pedidos de nivel %d!" % (nivel() + 1), "+%d %%" % tanto_por_ciento(), "icono_billetes"])

	if not Pedido.sin_flejes(int(Guardado.leer("pedido"))):
		_gastar_cajas()
	Guardado.sumar("equilibrio", palets)
	if nivel_equilibrio() > int(Guardado.leer("equilibrio_visto")):
		Guardado.escribir("equilibrio_visto", float(nivel_equilibrio()), false)
		filas.append([("¡Más equilibrio! Llevas %d palets juntos" if tiene("toro") else "¡Más equilibrio! Con el toro, %d palets juntos") % juntos(), "NIVEL %d" % (nivel_equilibrio() + 1), "cajas_enflejadas"])
	Guardado.sumar("pedido", 1)
	Guardado.escribir("material_comprado", [], false)
	_sentir()
	Guardado.escribir("semilla", float(randi() % 1000000), false)
	if tiene("toro"):
		Guardado.sumar("pedidos_toro", 1)
	_a_cero()
	Guardado.guardar()
	c.filas = filas
	c.estrellas = estrellas
	return c


## Las cajas compradas duran unos pedidos: al entregar se gasta uno.
static func _gastar_cajas() -> void:
	var id: String = Guardado.leer("caja")
	if not tiene(id):
		return
	var usos: Dictionary = Guardado.leer("cajas_usos")
	usos[id] = float(usos.get(id, 1.0)) - 1.0
	if usos[id] <= 0:
		usos.erase(id)
		Guardado.leer("compras").erase(id)
		Guardado.escribir("caja", "carton", false)


static func _a_cero() -> void:
	Guardado.escribir("fase", "carga", false)
	Guardado.escribir("carga", [], false)
	ViajeGuardado.borrar(false)
	Guardado.escribir("viaje_multas", [0.0, 0.0, 0.0], false)
	for clave in ["pedido_rotas", "pedido_sobra", "pedido_limite", "pedido_usado", "viaje_sobra", "pedido_caidas", "pedido_perdidos"]:
		Guardado.escribir(clave, 0.0, false)
	Guardado.escribir("aparcar_medias", [0.0, 0.0, 0.0, 0.0], false)
	for clave in ["pedido_tarde", "pedido_precintado", "aparcado"]:
		Guardado.escribir(clave, false, false)


## El paquete urgente entregado. `mal`: tarde o roto. Pasa al pedido siguiente; el
## almacén donde se cargará sigue siendo el mismo, porque no se ha llevado ningún camión.
static func acabar_moto(sobra: float, golpes: int, saltos: int, mal: bool, estilo := 0.0) -> Dictionary:
	var lineas := [["Paquete entregado", Ajustes.MOTO_PAGO, "", true],
		["Rapidez: %d s" % int(sobra), int(sobra) * Ajustes.MOTO_EUROS_SEGUNDO, "", true],
		["Paquete sin un golpe" if golpes == 0 else "Paquete abollado: %d de %d" % [golpes, Ajustes.MOTO_GOLPES], maxi(0, Ajustes.MOTO_GOLPES - 1 - golpes) * Ajustes.MOTO_EUROS_PAQUETE, "", true],
		["Saltos bien caídos: %d" % saltos, saltos * Ajustes.MOTO_EUROS_SALTO, "", true]]
	if paga_vuelta() > 1.0:
		lineas.insert(1, _linea_vuelta(Ajustes.MOTO_PAGO))
	if estilo > 0:
		lineas.append(["Por hacer el cabra loca", estilo, "", true])
	if mal:
		lineas = [["Paquete roto" if golpes >= Ajustes.MOTO_GOLPES else "Paquete entregado tarde", Ajustes.MOTO_TARDE, "", true]]
	var c := _repartir(lineas)
	var meritos := 0 if mal else 1 + int(golpes == 0)
	Guardado.sumar("meritos", meritos)
	puntuar(0 if mal else Ajustes.PUNTOS_VIAJE + int(sobra) * Ajustes.PUNTOS_SEGUNDO)
	Guardado.sumar("pedido", 1)
	_sentir()
	Guardado.escribir("semilla", float(randi() % 1000000), false)
	_a_cero()
	Guardado.guardar()
	c.filas = [["Méritos", "+%d" % meritos, "icono_trofeo"]]
	c.estrellas = 1 + int(golpes == 0) + int(sobra >= Ajustes.MOTO_ESTRELLA)
	return c


## Despido o accidente grave: se pierde la carga y se vuelve a empezar este pedido.
## El dinero, los puntos y las compras se conservan.
static func game_over(rotas: int) -> void:
	_a_cero()
	anotar(0, rotas)


## Un golpe o una multa del viaje. Si se repite, se devuelve.
static func multar(euros: float, motivo := "Golpes con el camión") -> void:
	a_deber(euros, motivo)
	_contar_multa(0, 0 if propio() else euros, euros if propio() else 0)
