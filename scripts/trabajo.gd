extends "res://scripts/pantalla_1.gd"
## Los trabajos de nuestra nave, entre dos pedidos: descargar un camión y dejar los palets en el
## almacén pequeño; guardarlos en las estanterías; y sacarlos para el pedido que viene, que el jefe
## tiene que dar por bueno antes de cargar. "traer" es descargar lo que se ha traído de un cliente.
## Se juega como una descarga: coger de un sitio y dejar en los marcados. Los palets siguen en
## existencias.gd.

## Con "bateria" no hay palets: es el cambio de batería del toro, a pie y con otra máquina.

const TITULOS := {"neveras": "DESCARGA LAS NEVERAS", "bateria": "CAMBIO DE BATERÍA", "descargar": "DESCARGAR UN CAMIÓN", "traer": "PALETS DE VUELTA", "guardar": "GUARDAR LOS PALETS", "preparar": "PREPARAR EL PEDIDO"}
const TEXTOS := {
	"bateria": "OBJETIVO: el toro no anda. Apágalo, abre la puerta, desenchufa la batería\ny sácala con otra máquina. Mete la cargada, enchúfala y cierra.",
	"descargar": "OBJETIVO: saca los %d palets del camión y déjalos\nen el almacén pequeño, a la izquierda.",
	"neveras": "OBJETIVO: saca las %d neveras del camión y déjalas en los sitios marcados.\nLuego las lanzarás al almacén.",
	"guardar": "OBJETIVO: lleva los %d palets del almacén pequeño a las estanterías\ndel almacén de atrás. En cada una cabe uno, abajo.",
	"preparar": "OBJETIVO: saca %d palets de las estanterías del almacén de atrás\ny déjalos en los sitios marcados del muelle.",
}
const A_DONDE := {"neveras": "A UN SITIO MARCADO", "descargar": "AL ALMACÉN PEQUEÑO", "traer": "AL ALMACÉN PEQUEÑO", "guardar": "A UNA ESTANTERÍA VACÍA", "preparar": "AL MUELLE"}
const VISTO_BUENO := [{"nombre": "JEFE", "cara": "jefe_cara_sonriente", "texto": "Están todos. Te doy el visto bueno: ya los puedes cargar."}]

var _salen: Array = []  # las existencias que se mueven
var _numeros: Array[int] = []  # al preparar, el del pedido que va en cada sitio marcado
var _huecos: Array[int] = []  # los sitios de la sala a los que van


static var reto := false  ## Se ha abierto desde RETOS


static func es_reto() -> bool:
	return reto and not Cortos.activo and not Probar.activa


static func cual() -> String:
	if es_reto() or (Probar.activa and Probar.actual.id == "bateria"):
		return "bateria"
	return Probar.elegido if Probar.activa else Cortos.cual()


func _ready() -> void:
	trabajo = cual()
	suelto = trabajo == "bateria" and (es_reto() or Probar.activa)
	super()


func _clave_ayuda() -> String:
	return "%s%d" % [trabajo, pedido]


func _planear() -> Array:
	var carga: Array = []
	match trabajo:
		"descargar", "traer":
			carga = Existencias.llegan(trabajo)
			for c: Array in carga:
				tipos.append(Pedido.tipo(c[0], true))
				sitios.append(_caja.centro(Vector2i(c[1], c[2]), Vector2i(2, 1)))
			_huecos = Existencias.libres(Nave.ANTESALA)
			for i in _huecos:
				_zonas.append(Existencias.sitios(Nave.ANTESALA)[i])
		"neveras":  # se quedan aquí mismo, delante del camión
			for i in Ajustes.NEVERAS_CORTO:
				@warning_ignore("integer_division")
				carga.append(["nevera", 2 * (i % 2), i / 2, 0, false, 0, false, false])
				tipos.append(Pedido.tipo("nevera", true))
				sitios.append(_caja.centro(Vector2i(carga[i][1], carga[i][2]), Vector2i(2, 1)))
				_zonas.append(_sitio_suelo(i, Ajustes.NEVERAS_CORTO))
		"guardar":
			_salen = Existencias.para_guardar()
			_huecos = Existencias.libres(Nave.MEDIANO)
			for i in _huecos:
				_zonas.append(Existencias.sitios(Nave.MEDIANO)[i])
		"preparar":
			_numeros = Existencias.para_preparar(pedido)
			_salen = Existencias.en(Nave.MEDIANO).slice(0, _numeros.size())
			var semilla := int(Guardado.leer("semilla"))
			var abajo := mini(Pedido.palets(pedido, semilla, tiene_toro).size(), Ajustes.SITIOS_ALMACEN)
			for i in _numeros:
				_zonas.append(_sitio_suelo(i, abajo))
	for e: Dictionary in _salen:
		tipos.append(Pedido.tipo(e.t, true))
		sitios.append(Existencias.donde(e))
	return carga


func _maquinas() -> Array[String]:
	var r := super()
	if trabajo == "bateria" and not r.any(func(id: String) -> bool: return id in TOROS):
		r.append("toro")
	return r


## El toro ya está en su recuadro, sin batería, y Alex, a pie en la sala de máquinas.
func _poner_toro() -> void:
	for id: String in ["toro_agil", "toro"]:
		if _aparcadas.has(id):
			var t: Traspaleta = _aparcadas[id]
			t.position = Bateria.sitio_toro()
			t.dir = Vector2i.UP
			if t is ToroBarato:
				t.rumbo = -PI / 2
			_parar(id, t)
			break
	traspaleta.position = Nave.punto(Nave.MAQUINAS, Vector2(660, 560))
	sala = Nave.MAQUINAS


func _tiempo_parado() -> bool:
	return trabajo == "bateria" or super()


func _actualizar_marcadores() -> void:
	super()
	if trabajo == "bateria" and _c_palets:
		_c_palets.visible = false
		if bateria:
			@warning_ignore("integer_division")
			_c_tiempo.poner("%02d:%02d" % [int(bateria.cambio.tiempo) / 60, int(bateria.cambio.tiempo) % 60])


func _botones_bateria(seguir: Callable) -> Array:
	if trabajo != "bateria":
		return super(seguir)
	if es_reto():
		return [["SEGUIR", func() -> void: get_tree().change_scene_to_file("res://escenas/retos.tscn")], ["OTRA VEZ", _repetir]]
	return Probar.al_acabar([["SEGUIR", func() -> void: Cortos.acabar(get_tree())]])


func _montar_nave() -> void:
	super()
	if trabajo == "bateria":
		_poner_toro()
	_poner_existencias(_salen)
	for i in _salen.size():
		if _salen[i].r:
			palets[i].romper(int(_salen[i].r))
		if _salen[i].x:
			palets[i].precintar(_salen[i].f)
	if trabajo != "preparar":
		return
	# Los demás del pedido ya están en el muelle
	var semilla := int(Guardado.leer("semilla"))
	var suyos := Pedido.palets(pedido, semilla, tiene_toro)
	var cruzados := Pedido.cruzados(pedido, semilla, suyos.size())
	var abajo := mini(suyos.size(), Ajustes.SITIOS_ALMACEN)
	for i in abajo:
		if i not in _numeros:
			var p := _poner_quieto(Pedido.tipo(String(suyos[i].id)), _sitio_suelo(i, abajo))
			if cruzados[i]:
				p.girar()


func _objetivo() -> Array[String]:
	var texto: String = TEXTOS["descargar" if trabajo == "traer" else trabajo]
	return [TITULOS[trabajo], texto % tipos.size() if "%d" in texto else texto]


# --- Qué toca hacer ----------------------------------------------------------

func _que_toca() -> Array:
	var r := super()
	if trabajo == "bateria":
		return r
	r[0] = r[0].replace("A UN SITIO MARCADO", A_DONDE[trabajo])
	if con_toro and sala == Nave.MEDIANO and (r[0].begins_with("LLEVA EL PALET A UNA") or r[0].begins_with("VE A POR")):
		r[0] += ": ENTRA POR DETRÁS"  # es largo: entre dos filas, de frente no cabe
	if traspaleta.palet and r[1] == Vector2.ZERO and r[0].begins_with("LLEVA"):
		r[1] = _zona_para(traspaleta.palet)
	elif trabajo == "preparar" and r[0].begins_with("VE A POR"):
		var p := siguiente_palet()
		for i in Nave.ESTANTES.size() if p else 0:
			if Nave.punto(Nave.MEDIANO, Nave.ESTANTES[i]).distance_to(p.position) < 6:
				r[0] = "VE A POR EL DE LA ESTANTERÍA " + char(65 + i)
	return r


## El primero vacío, desde el fondo; en las estanterías y en el muelle, el más cercano.
func zona_que_conviene(p: Palet) -> int:
	var mejor := -1
	var coste := INF
	for i in _zonas.size():
		if not _pila_sin(_zonas[i], p).is_empty():
			continue
		var c := float(i) if trabajo in ["descargar", "traer"] else Nave.distancia(traspaleta.position, _zonas[i])
		if c < coste:
			coste = c
			mejor = i
	return mejor


# --- Al acabar ---------------------------------------------------------------

## Aquí no hay despido: lo que se rompe o se pierde ya se queda así.
func _contar_caida() -> void:
	pass


func _tras_perder(_destino_palet: int) -> void:
	if estado == Estado.JUGANDO:
		_actualizar_marcadores()
		if _todo_hecho():
			_ganar()


func _puestos() -> Array:
	return palets.filter(_colocado).map(func(p: Palet) -> Variant:
		if trabajo == "neveras":
			return float(p.rotas)
		if trabajo == "preparar":
			return [float(_numeros[p.zona]), p.precintado, float(p.rotas), p.film]
		return Existencias.nueva(String(p.tipo.id), Nave.MEDIANO if trabajo == "guardar" else Nave.ANTESALA, _huecos[p.zona], p.piso, p.precintado, p.rotas, p.film))


## Se guarda antes de enseñar nada, por si se cierra el juego.
func _ganar() -> void:
	estado = Estado.FIN
	var hechos := palets_cargados()
	if trabajo in Existencias.TRABAJOS:
		Existencias.aplicar(trabajo, pedido, _puestos())
	Cortos.ganado = hechos > 0
	NaveGuardada.borrar()
	_apuntar_tiempo(true)
	if trabajo == "neveras" and hechos and not Probar.activa:
		Cortos.a_lanzar(_puestos())
	elif not Probar.activa:
		Cortos.cerrar()
	_fin_de_partida()
	await get_tree().create_timer(0.8).timeout
	if trabajo == "preparar" and not Partida.propio() and hechos:
		var d := Dialogo.new(VISTO_BUENO)
		_interfaz.add_child(d)
		await d.terminado
		d.queue_free()
	Sonido.sonar("puntos")
	var son_neveras := trabajo == "neveras"
	var filas := [["Neveras descargadas" if son_neveras else "Palets en su sitio", str(hechos), "nevera" if son_neveras else "icono_palet"]]
	if perdidos:
		filas.append(["Neveras perdidas" if son_neveras else "Palets perdidos", str(perdidos), "nevera_rota" if son_neveras else "icono_caja_rota"])
	_panel = Ui.cuadro(_interfaz, "¡PEDIDO PREPARADO!" if trabajo == "preparar" else ("AHORA, A LANZARLAS" if son_neveras and hechos else "¡TRABAJO HECHO!"), filas, Probar.al_acabar([["SEGUIR", _seguir]]), -1, false)


func _perder() -> void:
	estado = Estado.FIN
	_apuntar_tiempo(false)
	NaveGuardada.borrar()
	_fin_de_partida()
	_panel = Ui.cuadro(_interfaz, "TIEMPO AGOTADO", [], Probar.al_acabar([["SEGUIR", func() -> void: Cortos.saltar(get_tree())], ["OTRA VEZ", _repetir]]), -1, false)
	Ui.poner_mensaje(_panel, "Lo que falta lo hará otro. El pedido sigue.")
