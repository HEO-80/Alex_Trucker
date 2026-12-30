class_name Existencias
## Los palets que hay guardados en nuestra nave, sin gráficos: en el almacén pequeño (la antesala)
## y en las estanterías del mediano. Están en la partida, en "existencias", y siguen donde se
## dejaron de un pedido a otro. Los mueven los trabajos: descargar, guardar, preparar y traer.
## Un trabajo que se salta o se queda a medias lo acaba otro: los palets avanzan igual.

const TRABAJOS: Array[String] = ["descargar", "guardar", "preparar", "traer"]


## Cada palet: {t: tipo, s: sala, i: sitio, p: piso, x: con flejes, r: rotas, f: con film}
static func todas() -> Array:
	return Guardado.leer("existencias")


static func en(sala: int) -> Array:
	return todas().filter(func(e: Dictionary) -> bool: return int(e.s) == sala)


static func nueva(tipo: String, sala: int, sitio: int, piso := 0, precintado := false, rotas := 0, film := false) -> Dictionary:
	return {"t": tipo, "s": float(sala), "i": float(sitio), "p": float(piso), "x": precintado, "r": float(rotas), "f": film}


static func sitios(sala: int) -> Array[Vector2]:
	if sala == Nave.ANTESALA:
		return Nave.sitios_antesala()
	var r: Array[Vector2] = []
	for e in Nave.ESTANTES:
		r.append(Nave.punto(Nave.MEDIANO, e))
	return r


static func donde(e: Dictionary) -> Vector2:
	return sitios(int(e.s))[int(e.i)]


## Los números de los sitios vacíos de una sala. `lista`: si no son las de la partida.
static func libres(sala: int, lista := todas()) -> Array[int]:
	var r: Array[int] = []
	for i in sitios(sala).size():
		if not lista.any(func(e: Dictionary) -> bool: return int(e.s) == sala and int(e.i) == i):
			r.append(i)
	return r


# --- Los trabajos ------------------------------------------------------------

## Si ahora hay con qué hacerlo.
static func se_puede(trabajo: String, pedido: int) -> bool:
	match trabajo:
		"descargar", "traer":
			return libres(Nave.ANTESALA).size() >= Ajustes.EXISTENCIAS_HUECO
		"guardar":
			return not para_guardar().is_empty()
		"preparar":
			return para_preparar(pedido).size() >= Ajustes.PREPARAR_MIN
	return true


## Los que trae el camión: [tipo, columna, fila, piso, con flejes, rotas, film, girado]. Los que se
## traen de un cliente ya vienen con flejes y con lo que se haya roto por el camino.
static func llegan(trabajo: String) -> Array:
	var c: Array = Guardado.leer("corto").get("traidos", []) if trabajo == "traer" else []
	if c:
		return c.duplicate(true)
	var cuantos: int = Ajustes.TRAER_PALETS if trabajo == "traer" else Ajustes.VACIAR_ANTES[int(Partida.tiene("toro"))]
	for i in cuantos:
		@warning_ignore("integer_division")
		c.append(["estandar", 2 * (i % 2), i / 2, 0, trabajo == "traer", 0, false, false])
	return c


## Los de la antesala que caben en las estanterías. Los de debajo, antes.
static func para_guardar() -> Array:
	var r := en(Nave.ANTESALA)
	r.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.p < b.p or (a.p == b.p and a.i < b.i))
	return r if r.size() <= libres(Nave.MEDIANO).size() else r.filter(func(e: Dictionary) -> bool: return e.p == 0).slice(0, libres(Nave.MEDIANO).size()) \
		if r.all(func(e: Dictionary) -> bool: return e.p == 0) else []


## Los palets de este pedido que se sacan de las estanterías: su número en Pedido.palets(). Los
## demás ya están en el muelle. Solo los normales que van en el suelo.
static func para_preparar(pedido: int) -> Array[int]:
	var r: Array[int] = []
	if Pedido.sin_flejes(pedido) or Pedido.con_camiones(pedido):
		return r
	var toro := Partida.tiene("toro")
	var semilla := int(Guardado.leer("semilla"))
	var tipos := Pedido.palets(pedido, semilla, toro)
	var tope := mini(en(Nave.MEDIANO).size(), Ajustes.PREPARAR_MAX[int(toro)])
	for i in mini(tipos.size(), Ajustes.SITIOS_ALMACEN):
		if tipos[i].id == &"estandar" and r.size() < tope:
			r.append(i)
	return r


## El trabajo está hecho: así quedan los palets. `puestos`: los que ha dejado Alex, ya con su sitio;
## en "preparar", [número en el pedido, con flejes, rotas, film]. Sin él, lo hace otro.
static func aplicar(trabajo: String, pedido: int, puestos: Variant = null) -> void:
	var lista := todas().duplicate()
	match trabajo:
		"descargar", "traer":
			if puestos == null:
				var hay := libres(Nave.ANTESALA)
				puestos = []
				for c: Array in llegan(trabajo).slice(0, hay.size()):
					puestos.append(nueva(c[0], Nave.ANTESALA, hay.pop_front(), 0, c[4], int(c[5])))
			lista.append_array(puestos)
		"guardar":
			var van := para_guardar()
			if puestos == null:
				var hay := libres(Nave.MEDIANO)
				puestos = van.map(func(e: Dictionary) -> Dictionary: return nueva(e.t, Nave.MEDIANO, hay.pop_front(), 0, e.x, int(e.r), e.f))
			lista = lista.filter(func(e: Dictionary) -> bool: return e not in van)
			lista.append_array(puestos)
		"preparar":
			var cuales := para_preparar(pedido)
			var salen := en(Nave.MEDIANO).slice(0, cuales.size())
			if puestos == null:
				puestos = range(cuales.size()).map(func(k: int) -> Array: return [cuales[k], salen[k].x, salen[k].r, salen[k].f])
			lista = lista.filter(func(e: Dictionary) -> bool: return e not in salen)
			Guardado.escribir("preparados", {"pedido": float(pedido), "palets": puestos}, false)
	Guardado.escribir("existencias", lista, false)


## Los palets que ya se han sacado para este pedido, por su número: [con flejes, rotas, film].
static func preparados(pedido: int) -> Dictionary:
	var d: Dictionary = Guardado.leer("preparados")
	var r := {}
	if int(d.get("pedido", 0)) == pedido:
		for p: Array in d.palets:
			r[int(p[0])] = [p[1], int(p[2]), p[3]]
	return r


## Antes de un muelle lleno la antesala tiene que estar vacía: lo que hubiera pasa a las estanterías.
static func despejar_antesala() -> void:
	var lista := todas().filter(func(e: Dictionary) -> bool: return int(e.s) != Nave.ANTESALA)
	var hay := libres(Nave.MEDIANO)
	for e: Dictionary in en(Nave.ANTESALA):
		if hay:
			lista.append(nueva(e.t, Nave.MEDIANO, hay.pop_front(), 0, e.x, int(e.r), e.f))
	Guardado.escribir("existencias", lista, false)


## Al acabar un muelle lleno, los de la M que se han apartado se quedan ahí. No todos: guardarlos
## luego sería muy largo.
static func quedarse(palets: Array) -> void:
	var lista := todas().duplicate()
	var hay := sitios(Nave.ANTESALA)
	palets.sort_custom(func(a: Palet, b: Palet) -> bool: return a.piso < b.piso)
	for p: Palet in palets.slice(0, Ajustes.EXISTENCIAS_SOBRAN):
		for i in hay.size():
			if hay[i].distance_to(p.position) < 6:
				lista.append(nueva(String(p.tipo.id), Nave.ANTESALA, i, p.piso, p.precintado, p.rotas, p.film))
	Guardado.escribir("existencias", lista, false)
