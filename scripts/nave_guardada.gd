class_name NaveGuardada
## El almacén a medias: palets, máquinas, camiones, tiempo y material, estén en la sala que estén.
## Se guarda en "nave" (guardado.gd) cada pocos segundos y al pausar, así salir del juego no
## recoge nada. Al acabar el pedido, o si hay que repetirlo, se borra.

const Nivel := preload("res://scripts/pantalla_1.gd")


## El de este pedido, o vacío.
static func leer(pedido: int, descarga: bool, trabajo := "") -> Dictionary:
	var d: Dictionary = Guardado.leer("nave")
	if int(d.get("pedido", 0)) != pedido or bool(d.get("descarga", false)) != descarga or float(d.get("semilla", -1)) != float(Guardado.leer("semilla")):
		return {}
	if d.get("trabajo", "" if descarga else "de antes") != trabajo:
		return {}  # de otro trabajo, o de cuando se cargaba en otro almacén
	if d.has("camiones") and not d.camiones.has("fuera"):
		return {}  # de cuando los palets no iban numerados: el pedido empieza otra vez
	return d


static func borrar() -> void:
	Guardado.escribir("nave", {}, false)


static func _palet(p: Palet) -> Dictionary:
	return {"tipo": String(p.tipo.id), "pos": [p.position.x, p.position.y], "origen": [p.origen.x, p.origen.y],
		"precintado": p.precintado, "film": p.film, "doble": p.doble, "rotas": p.rotas, "girado": p.girado, "fleje": p.fleje,
		"casilla": [p.casilla.x, p.casilla.y], "puerta": p.puerta, "destino": p.destino, "zona": p.zona, "piso": p.piso, "apoyo": p.apoyo, "cinta": p.has_meta("cinta")}


static func _camion(c: Dictionary) -> Dictionary:
	var r := c.duplicate()
	if r.get("queda", 0.0) == INF:
		r.queda = -1.0  # el JSON no tiene infinito
	return r


static func _de_camion(c: Dictionary) -> Dictionary:
	var r := c.duplicate()
	if r.has("palets"):
		r.palets = int(r.palets)
	if r.get("queda", 0.0) < 0:
		r.queda = INF
	return r


static func guardar(n: Nivel) -> void:
	if n.estado == Almacen.Estado.FIN:
		return
	var t := n.traspaleta
	var d := {
		"pedido": n.pedido, "descarga": n.descarga, "trabajo": n.trabajo, "semilla": Guardado.leer("semilla"), "tiene_toro": n.tiene_toro,
		"maquina": n.maquina, "pos": [t.position.x, t.position.y], "dir": [t.dir.x, t.dir.y], "rumbo": t._mira().angle(), "lleva": _carga(t),
		"aparcadas": _paradas(n),
		"palets": n.palets.filter(func(p: Palet) -> bool: return not t.lleva(p)).map(_palet), "reponer": n._por_reponer.duplicate(true),
		"tiempo": n.tiempo, "tiempo_total": n.tiempo_total, "rotas": n.cajas_rotas, "perdidos": n.perdidos, "segundos_lleno": n._segundos_lleno, "flejes": n.flejes, "film": n.film,
		"placas": n.placas.map(func(p: Palet) -> Array: return [String(p.tipo.id), p.zona, p.position.x, p.position.y, _quien(n, p)]),
	}
	if n.bateria:
		d["bateria"] = n.bateria.guardar()
	var c := n.camiones
	if c:
		d["camiones"] = {
			"muelle": n.muelle.duplicate(), "fase": c.fase.duplicate(), "datos": c.datos.map(_camion), "por_venir": c.por_venir.map(_camion), "cola": c.cola.map(_camion),
			"fuera": (c.por_lado + c.trayendo).map(func(x: Array) -> Array: return [String(x[0].id), x[1]]), "nuestros": c.nuestros, "euros": c.euros,
			"hechos": c.hechos, "idos": c.idos, "total": c._total, "hecho": c._hecho, "cada": c._cada,
		}
	if n.cinta:
		d["cinta"] = [n.cinta.por_llegar, n.cinta._falta]
	Guardado.escribir("nave", d)


## Los palets que lleva. Las placas y la batería se guardan aparte.
static func _carga(t: Traspaleta) -> Array:
	return t.todos().filter(func(p: Palet) -> bool: return not p.tipo.placa).map(_palet)


## La máquina que lleva esa placa, o "".
static func _quien(n: Nivel, p: Palet) -> String:
	if n.traspaleta.lleva(p):
		return n.maquina
	for id: String in n._aparcadas:
		if n._aparcadas[id].lleva(p):
			return id
	return ""


## Las que no lleva, estén donde estén, con su carga y su horquilla.
static func _paradas(n: Nivel) -> Dictionary:
	var r := {}
	for id: String in n._aparcadas:
		var m: Traspaleta = n._aparcadas[id]
		r[id] = {"pos": [m.position.x, m.position.y], "dir": [m.dir.x, m.dir.y], "rumbo": m._mira().angle(), "alzado": m._alzado, "equilibrio": m.equilibrio, "lleva": _carga(m)}
	return r


static func _colocar(n: Nivel, t: Traspaleta, d: Dictionary) -> void:
	t.position = Vector2(d.pos[0], d.pos[1])
	t.dir = Vector2i(int(d.dir[0]), int(d.dir[1]))
	if t is ToroBarato or t is TraspaletaTimon:
		t.rumbo = d.get("rumbo", Vector2(t.dir).angle())
	t._vista = t._mira().angle()
	for x: Dictionary in d.lleva:
		var p := _poner(n, x)
		if t.palet:
			t.juntos.append(t.palet)
		t.palet = p
		t._ignorados.append(p)


static func _poner(n: Nivel, d: Dictionary) -> Palet:
	var destino := int(d.get("destino", Palet.SIN_NUMERO))
	n._poner_palet(n.tipo_de(d.tipo, destino), Vector2(d.pos[0], d.pos[1]), d.precintado, int(d.rotas), d.film)
	var p := n.palets[-1]
	p.doble = d.doble
	p.fleje = d.fleje
	p.origen = Vector2(d.origen[0], d.origen[1])
	p.casilla = Vector2i(int(d.casilla[0]), int(d.casilla[1]))
	p.puerta = int(d.puerta)
	p.numerar(destino)
	p.zona = int(d.zona)
	p.piso = int(d.piso)
	p.apoyo = d.apoyo
	if d.girado:
		p.girar()
	if d.cinta:
		p.set_meta("cinta", true)
	p.scale = Vector2.ONE * n.escala_en(p.position)
	p.levantar(p.apoyo)
	return p


## Deja el almacén, recién montado, como estaba.
static func seguir(n: Nivel, d: Dictionary) -> void:
	for p: Palet in n.palets:
		p.queue_free()
	n.palets.clear()
	for p in n.placas:
		p.queue_free()
	n.placas.clear()
	n.tiempo = d.tiempo
	n.tiempo_total = d.tiempo_total
	n.cajas_rotas = int(d.rotas)
	n.perdidos = int(d.perdidos)
	n._segundos_lleno = d.get("segundos_lleno", 0.0)
	n.flejes = int(d.flejes)
	n.film = int(d.film)
	if n._txt_flejes:
		n._contar(n._txt_flejes, n.flejes)
	if n._txt_film and Partida.film_abierto():
		n._contar(n._txt_film, n.film)
	for a: Array in d.placas:
		for tipo: TipoPalet in Ajustes.PLACAS:
			if String(tipo.id) == a[0]:
				var p := n._nueva_placa(tipo, int(a[1]))
				p.position = Vector2(a[2], a[3])
				if p.zona == n.PARTIDA:
					p.partir()
	if d.has("camiones") and n.camiones:
		_seguir_camiones(n, d.camiones)
	if d.has("cinta") and n.cinta:
		n.cinta.por_llegar = int(d.cinta[0])
		n.cinta._falta = d.cinta[1]
	for x: Dictionary in d.palets:
		var puerta := int(x.puerta)
		if x.casilla[0] >= 0 and n.camiones and n.camiones.fase[puerta] != Camiones.AQUI:
			continue  # se fue con su camión
		_poner(n, x)
	# Las máquinas, cada una donde se dejó y con lo que llevara. Las partidas de antes no las traen:
	# están en sus plazas, menos la que lleva Alex
	n.dejar_en_su_plaza()
	var paradas: Dictionary = d.get("aparcadas", {})
	for id: String in paradas:
		if id != d.maquina and n._aparcadas.has(id):
			var m: Traspaleta = n._aparcadas[id]
			_colocar(n, m, paradas[id])
			m.equilibrio = paradas[id].equilibrio
			m._alzado = paradas[id].alzado
			n._parar(id, m)
	if d.maquina in n._aparcadas:
		n._subir(d.maquina)
	elif d.maquina != "":  # ya no la tiene
		n._subir(n._primera_maquina())
	var t := n.traspaleta
	_colocar(n, t, d)
	n.sala = Nave.sala_de(t.position)
	for i: int in d.placas.size():
		var a: Array = d.placas[i]
		var p: Palet = n.placas[i]
		if p.zona >= 0:
			continue
		var m: Traspaleta = null if a.size() < 5 or a[4] == "" else (t if a[4] == n.maquina else n._aparcadas.get(a[4]))
		if m:
			p.reparent(n._mundo)
			m.palet = p
			m._ignorados.append(p)
			m._animar(0.0)
			if m != t:
				n._parar(a[4], m)
		else:
			p.zona = n.EN_ESTANTE
			p.position = n._sitio_estante(p.tipo)
	n._contar_placas()
	if n.bateria and d.has("bateria"):
		n.bateria.seguir(d.bateria)
		for id: String in n._aparcadas:
			n._ocupan[id] = n._ocupa(n._aparcadas[id])
	t._animar(0.0)
	for r: Array in d.reponer:
		n._por_salir += 1
		var va := int(r[5]) if r.size() > 5 else Palet.SIN_NUMERO
		n._reponer.call_deferred(n.tipo_de(r[0], va), Vector2(r[1], r[2]), true, int(r[3]), r[4], va)
	n._actualizar_marcadores()


static func _seguir_camiones(n: Nivel, d: Dictionary) -> void:
	var c := n.camiones
	n.muelle.assign(d.muelle.map(func(x: float) -> int: return int(x)))
	c.por_venir.assign(d.por_venir.map(_de_camion))
	c.cola.assign(d.cola.map(_de_camion))
	c.por_lado.assign(d.fuera.map(func(x: Array) -> Array: return [Camiones.tipo(x[0], int(x[1])), int(x[1])]))
	c.nuestros = int(d.nuestros)
	c.euros = d.euros
	c.hechos = int(d.hechos)
	c.idos = int(d.idos)
	c._total = int(d.total)
	c._hecho = int(d.hecho)
	c._cada = d.cada
	n._abiertas.clear()
	for i in 3:
		var fase := int(d.fase[i])
		c.datos[i] = _de_camion(d.datos[i])
		if fase == Camiones.AQUI:
			c.fase[i] = fase
			n._abiertas.append(i)
			n.vestir_puerta(i, "trasera_abierta")
		elif fase == Camiones.VIENE:
			n.vestir_puerta(i, "persiana")
			c._entrar(i, c.datos[i])
		else:  # ya se estaba yendo
			c.fase[i] = Camiones.LIBRE
			c.datos[i] = {}
			n.muelle[i] = 0
			n.vestir_puerta(i, "persiana")
