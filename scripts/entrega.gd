class_name Entrega
extends Node
## Los cambios de entrega, del jefe o del cliente si Alex va por su cuenta: obras, volver más tarde o dirección nueva.
## Solo hay cambio si el teléfono ha sonado: si no ha dado tiempo, la entrega es normal.

const ViajeEscena := preload("res://scripts/viaje.gd")

enum { DORMIDO, AVISADO, SABE, HECHO }  ## AVISADO: ha llamado y Alex todavía no lo sabe

var tipo := ""  ## "obras", "espera", "direccion" o nada
var estado := DORMIDO
var abierta := false  ## Ya ha pasado el rato y se puede entregar

var _viaje: ViajeEscena
var _otra: Array[Vector2i] = []  # la ruta hasta la dirección nueva
var _puerta: Sprite2D  # la del destino que aparece en el camino
var _puestos: Array[Node] = []
## Lo que ocupa cada cosa en el suelo, a cada lado de su centro
const SOLIDOS := {"puerta_cerrada": Vector2(125, 50), "puerta_abierta": Vector2(125, 50), "obras_excavadora": Vector2(100, 22),
	"obras_escombros": Vector2(90, 26), "obras_valla": Vector2(74, 12), "obras_obreros": Vector2(78, 16)}

var _parte := 1.0  # lo que cuesta, según la excusa


func _init(viaje: Node2D, p_tipo: String, otra: Array[Vector2i]) -> void:
	_viaje = viaje
	tipo = p_tipo
	_otra = otra


# --- Las casillas ------------------------------------------------------------

func _al_lado() -> Vector2i:
	return _viaje.mapa.ruta_completa()[-2]


func _aparcamiento() -> Vector2i:
	return _viaje.mapa.ruta_completa()[-5]


## La casilla a la que hay que ir cuando ya se sabe.
func _nuevo_destino() -> Vector2i:
	return {"obras": _al_lado(), "espera": _aparcamiento(), "direccion": _otra[-3] if _otra else Vector2i.ZERO}[tipo]


## Hasta qué punto del camino vale avisar: antes del cruce, o del sitio donde se aparca.
func limite_aviso() -> float:
	var ruta := _viaje.mapa.ruta_completa()
	var c := ruta[-6] if tipo == "direccion" else (_aparcamiento() if tipo == "espera" else _viaje.llegada)
	return _viaje._ida.get_closest_offset(Carretera.centro(c)) - 700


## Si se puede llegar al destino nuevo por carretera y con tiempo de sobra.
func se_puede() -> bool:
	if tipo == "":
		return false
	var ruta := _otra if tipo == "direccion" else _viaje.mapa.ruta_completa()
	for i in ruta.size() - 1:
		if Carretera.carriles(_viaje.mapa, ruta[i], (ruta[i + 1] - ruta[i]).sign()) == 0:
			return false
	return _viaje.tiempo > _viaje.segundos_justos(_viaje._s_accidente - _viaje.recorrido)


# --- El aviso ----------------------------------------------------------------

## Ha sonado el teléfono: en el destino ya pasa lo que pasa.
func despertar() -> void:
	if estado != DORMIDO:
		return
	estado = AVISADO
	var aqui := _viaje.sitio_edificio(_viaje.llegada)
	if tipo == "obras":
		# Con la carretera de arriba abajo, el edificio está a la derecha y hay menos ancho
		var tumbada := _viaje.es_horizontal(_viaje.llegada)
		_poner("puerta_cerrada", aqui + Vector2(0, 44), 0.94)
		_poner("obras_excavadora", aqui + (Vector2(-235, 60) if tumbada else Vector2(20, -170)), 0.94)
		_poner("obras_escombros", aqui + (Vector2(225, 70) if tumbada else Vector2(20, 190)), 0.9)
		_poner("obras_valla", aqui + Vector2(-60, 96), 0.94)
		_poner("obras_obreros", aqui + Vector2(105, 106), 0.94)
		_poner("puerta_abierta", _viaje.sitio_edificio(_al_lado()) + Vector2(0, 44), 0.94)
	else:
		_puerta = _poner("puerta_cerrada", aqui + Vector2(0, 44), 0.94)
		if tipo == "espera":
			# En el suelo: el camión se pone encima
			var plaza := _poner("aparcamiento", _viaje.sitio_edificio(_aparcamiento()) + Vector2(0, 40), 0.9)
			plaza.reparent(_viaje)
			_viaje.move_child(plaza, _viaje.carretera.get_index() + 1)
		else:
			_poner("puerta_abierta", _viaje.sitio_edificio(_nuevo_destino()) + Vector2(0, 44), 0.94)
	_viaje.ver_edificio(false)


func _poner(imagen: String, donde: Vector2, pie: float) -> Sprite2D:
	var s := _viaje._imagen(imagen, donde, pie)
	_viaje._mundo.add_child(s)
	_puestos.append(s)
	if SOLIDOS.has(imagen):
		_viaje.solido(donde + Vector2(0, 0 if imagen.begins_with("obras") else -50), SOLIDOS[imagen])
	return s


## No ha dado tiempo a llamar otra vez: todo vuelve a ser normal.
func anular() -> void:
	for s in _puestos:
		s.queue_free()
	_puestos.clear()
	_viaje._solidos.resize(1)  # queda el edificio
	_viaje.ver_edificio(true)
	estado = HECHO


## Un viaje a medias: monta lo que ya había en el destino.
func recuperar(p_estado: int, puestos: bool, p_abierta: bool) -> void:
	if puestos:
		despertar()
	if p_abierta:
		_abrir()
	estado = p_estado as int


## Alex ha oído el aviso: se marca el destino nuevo.
func saber() -> void:
	estado = SABE
	var ruta := _otra if tipo == "direccion" else _viaje.mapa.ruta_completa()
	_viaje.poner_destino(ruta, _nuevo_destino(), "APARCA AQUÍ" if tipo == "espera" else "DESTINO")


# --- Al llegar ---------------------------------------------------------------

## Devuelve true si no hay nada más que hacer y se entrega.
func llegar() -> bool:
	if estado == DORMIDO or estado == HECHO or (estado == SABE and tipo != "espera"):
		return true
	var avisado := estado == SABE
	estado = HECHO
	if avisado:
		await _hacer_tiempo()
		return false
	await get_tree().create_timer(0.9).timeout
	if Partida.propio():
		var p := Llamadas.persona("cliente")
		await _viaje._hablar([{"nombre": p.nombre, "cara": p.cara, "texto": p.no_cogida}])
	else:
		_parte = (await Eleccion.excusa(_viaje._interfaz, "jefe_telefono")).parte
	Partida.planton(_parte)
	_viaje._c_meritos.poner(str(int(Guardado.leer("meritos"))))
	match tipo:
		"obras":
			await _gastar_tiempo("HAY OBRAS")
			_viaje.poner_destino(_viaje.mapa.ruta_completa(), _al_lado(), "DESTINO")
		"espera":
			await _gastar_tiempo("CERRADO: TOCA ESPERAR")
			_abrir()
			await get_tree().create_timer(0.8).timeout
			return true
		"direccion":
			await _gastar_tiempo("AQUÍ NO ES")
			await _dar_la_vuelta()
	_viaje.seguir()
	return false


func _abrir() -> void:
	abierta = true
	_puerta.texture = load("res://assets/sprites/puerta_abierta.png")
	Sonido.sonar("palet_colocado")


## El reloj corre deprisa delante de la puerta.
func _gastar_tiempo(motivo: String) -> void:
	_viaje.avisar(motivo, 3.0)
	var t := create_tween()
	t.tween_method(func(v: float) -> void:
		_viaje.tiempo = v
		_viaje._marcar(), _viaje.tiempo, maxf(5.0, _viaje.tiempo - Ajustes.PLANTON_SEGUNDOS * _parte), 2.4)
	await t.finished


## Aparcado, el rato pasa deprisa y no se descuenta.
func _hacer_tiempo() -> void:
	var camion := _viaje.camion
	var antes := camion.position
	var plaza := _viaje.sitio_edificio(_aparcamiento()) + Vector2(0, 20)
	_viaje.avisar("PASA EL RATO...", 4.4)
	var t := create_tween()
	t.tween_property(camion, "position", plaza, 1.0).set_trans(Tween.TRANS_SINE)
	t.tween_property(_viaje.luz, "color", Color(0.28, 0.32, 0.55), 1.0)
	t.tween_interval(0.8)
	t.tween_property(_viaje.luz, "color", Color.WHITE, 1.0)
	t.tween_callback(_abrir)
	t.tween_property(camion, "position", antes, 0.8).set_trans(Tween.TRANS_SINE)
	await t.finished
	_viaje.poner_destino(_viaje.mapa.ruta_completa(), _viaje.mapa.ruta_completa()[-3], "DESTINO")
	_viaje.anotar_nota("YA ESTÁ ABIERTO")
	_viaje.seguir()


## Con la pantalla en negro, el camión queda mirando hacia el cruce.
func _dar_la_vuelta() -> void:
	var t := create_tween()
	t.tween_property(_viaje.luz, "color", Color.BLACK, 0.5)
	await t.finished
	var ruta := _viaje.mapa.ruta_completa()
	var vuelta: Array[Vector2i] = [ruta[-2], ruta[-3], ruta[-4], ruta[-5]]
	vuelta.append_array(_otra.slice(_otra.find(ruta[-6])))
	_viaje.camion.position = Carretera.centro(ruta[-3])
	_viaje.poner_destino(vuelta, _nuevo_destino(), "DESTINO")
	_viaje.camion.position = _viaje._ida.sample_baked(_viaje.recorrido)
	_viaje.camion.rumbo = _viaje._direccion(_viaje.recorrido)
	_viaje.camion.dibujar()
	_viaje._camara.position = _viaje._punto_camara()
	t = create_tween()
	t.tween_property(_viaje.luz, "color", Color.WHITE, 0.5)
	await t.finished
