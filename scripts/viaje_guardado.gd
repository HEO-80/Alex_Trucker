class_name ViajeGuardado
## El viaje a medias, para seguirlo donde se dejó: sitio, tiempo, daños, tráfico, policía,
## llamadas y cambios de entrega. Se guarda en "viaje" (guardado.gd) cada pocos segundos,
## al pausar y después de cada golpe, así salir del juego no borra nada.

## Se sube si cambia cómo se hacen los caminos: un viaje a medias empezaría en otro mapa
const MAPA := 2
const ViajeEscena := preload("res://scripts/viaje.gd")


static func _xy(p: Variant) -> Array:
	return [p.x, p.y]


static func _punto(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


static func _casilla(a: Array) -> Vector2i:
	return Vector2i(int(a[0]), int(a[1]))


static func guardar(v: ViajeEscena) -> void:
	var t := v.telefono
	var e := v.entrega
	var p := v.persecucion
	var d := {
		"mapa": MAPA, "pedido": v.pedido, "semilla": v._semilla,
		"pos": _xy(v.camion.position), "rumbo": v.camion.rumbo, "vel": v.camion.vel,
		"tiempo": v.tiempo, "limite": v.limite, "sin_choque": v._sin_choque,
		"carga": v.carga.carga.duplicate(true), "rotas": v.carga.rotas, "meneo": v.carga._meneo.duplicate(),
		"ruta": v._ruta_base.map(_xy), "llegada": _xy(v.llegada), "rotulo": v._rotulo.text,
		"sin_desvios": v._desvios.is_empty(), "elegido": v._elegido.duplicate(), "marcado": v._marcado,
		"entrega": {"estado": e.estado, "puestos": not e._puestos.is_empty(), "abierta": e.abierta},
		"timbres": v._timbres.duplicate(), "vez": v._vez, "espera_otra": v._espera_otra, "espera_buzon": v._espera_buzon,
		"del_jefe": v._del_jefe.get("id", ""), "buzon": v._buzon.get("id", ""), "propina": v._propina.get("id", ""),
		"nota": t.nota(), "llamada": t.llamada.id if t.sin_acabar() else "", "excusa": t.excusa_pendiente(),
		"coches": v.coches.map(func(c: Coche) -> Array: return [c.numero, c.recorrido, c.vel]),
		"cruces": v._cruces.map(func(c: Cruce) -> Array: return [c.estado, c.position.x, c.position.y]),
		"descanso": p._descanso, "alto_dado": v._alto_dado,
	}
	if p.activa():
		d.policia = {"pos": _xy(p.patrulla.position), "rumbo": p.patrulla.rumbo, "vel": p.patrulla.vel,
			"parada": p.patrulla.parada, "huyendo": p.huyendo, "alto": p.alto, "golpe": p.golpe, "tiempo": p._tiempo, "perdida": p._perdida}
	Guardado.escribir("viaje", d)


## Si hay uno a medias de este mismo pedido.
static func hay(pedido: int, semilla: int) -> bool:
	var d: Dictionary = Guardado.leer("viaje")
	return d.has("pos") and int(d.get("mapa", 1)) == MAPA and int(d.pedido) == pedido and int(d.semilla) == semilla and d.carga.size() == Guardado.leer("carga").size()


static func borrar(en_disco := true) -> void:
	Guardado.escribir("viaje", {}, en_disco)


## Con la carretera ya montada como al empezar, la deja como estaba.
static func seguir(v: ViajeEscena) -> void:
	var d: Dictionary = Guardado.leer("viaje")
	# Lo del destino va antes de cambiarlo de sitio
	v.entrega.recuperar(int(d.entrega.estado), d.entrega.puestos, d.entrega.abierta)
	v._ruta_base.assign(d.ruta.map(_casilla))
	v.llegada = _casilla(d.llegada)
	if d.sin_desvios:
		v._desvios.clear()
	v._elegido.assign(d.elegido.map(func(x: Variant) -> int: return int(x)))
	v._marcado = int(d.marcado)
	v.camion.position = _punto(d.pos)
	v.camion.rumbo = d.rumbo
	v.camion.vel = d.vel
	v.camion.dibujar()
	v.trazar_ruta()
	v._rotulo.text = d.rotulo
	v._rotulo.position = v.sitio_edificio(v.llegada) + Vector2(-150, 60)
	v._camara.position = v._punto_camara()

	v.tiempo = d.tiempo
	v.limite = d.limite
	v._sin_choque = d.sin_choque
	v.carga.recuperar(d.carga, int(d.rotas), d.meneo)

	var siguen := {}
	for c: Array in d.coches:
		siguen[int(c[0])] = c
	for c: Coche in v.coches.duplicate():
		if siguen.has(c.numero):
			c.poner_en(siguen[c.numero][1], siguen[c.numero][2])
		else:
			v.coches.erase(c)
			c.queue_free()
	for i in mini(v._cruces.size(), d.cruces.size()):
		var c: Array = d.cruces[i]
		v._cruces[i].estado = int(c[0])
		v._cruces[i].position = Vector2(c[1], c[2])

	v._timbres.assign(d.timbres)
	v._vez = int(d.vez)
	v._espera_otra = d.espera_otra
	v._espera_buzon = d.espera_buzon
	v._del_jefe = Llamadas.una(d.del_jefe)
	v._buzon = Llamadas.una(d.buzon)
	v._propina = Llamadas.una(d.propina)
	v.telefono.anotar(d.nota)
	# La llamada que estaba a medias vuelve a sonar
	var l := Llamadas.una(d.llamada)
	if not l.is_empty():
		v.telefono.sonar(l)
	elif d.excusa != "":
		v.telefono.excusar(d.excusa)
	v._alto_dado = d.get("alto_dado", false)
	v.persecucion._descanso = d.descanso
	if d.has("policia"):
		v.persecucion.recuperar(d.policia, _punto(d.policia.pos))
