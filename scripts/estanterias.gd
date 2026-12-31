class_name Estanterias
extends Almacen
## El almacén de detrás del muelle: preparar o guardar pedidos en las estanterías. Desde
## arriba se mueve la máquina; de frente se coge y se deja (estante_frontal.gd). La hoja y
## los fallos están en pedido_estanterias.gd y los valores, en ajustes.gd. De momento solo
## sale en PRUEBAS y en RETOS.

const FONDO := Vector2(640, 228.6)
const FONDO_ESCALA := 1.677
## El suelo de la sala: arriba, abajo y dónde empieza la pared izquierda en cada uno
const ARRIBA := 231.0
const ABAJO := 771.0
const PARED_X := [152.0, -197.0]
const ESTANTES: Array[Vector2] = [Vector2(311, 270), Vector2(969, 270), Vector2(235, 528), Vector2(1045, 528)]
const HUELLA := Vector2(126, 34)
const ESTANTE_ESCALA := 0.42
const SALIDA := Vector2(1180, 438)
const ENTRADA := Vector2(100, 438)
const ZONA := Vector2(108, 62)
const APARCADA := {"traspaleta": Vector2(-40, 655), "toro": Vector2(-60, 735)}
const APARCADA_HUELLA := {"traspaleta": Vector2(96, 28), "toro": Vector2(120, 32)}
const HORQUILLAS := {"traspaleta": ["traspaleta_horquilla", Rect2(0, 0, 78, 80)], "toro": ["toro_horquilla", Rect2()]}
const FRASE_MAL := "¿Esto es el %s? ¡Esto es el %s, hombre!"
const FRASE_BIEN := "Así da gusto. No te acostumbres."
const NO_LLEGA := "CON ESTA NO LLEGAS"

static var nivel := 1
static var guardar := false
static var con_premio := false  ## Da dinero de verdad. En RETOS, no
static var semilla := -1  ## Para las pruebas. -1: al azar

var hoja: PedidoEstanterias
var maquina := "traspaleta"  ## La que lleva Alex
var vista: EstanteFrontal  ## La estantería de frente, o null
var letra_vista := ""
var sitio := {}  ## ubicación -> Palet que hay en ella

var _nodos := {}  # letra -> su nodo
var _otras := {}  # máquina aparcada -> su dibujo
var _por_llegar: Array[String] = []
var _tipo_de := {}
var _entra := false  # el botón, pulsado, de frente
var _mensaje := ""
var _ver_mensaje := 0.0
var _filas := {}  # ubicación -> [texto, raya]
var _salir: Button
var _capa_vista := CanvasLayer.new()
var _hojas: Array[HojaModelo] = []  # las de sus máquinas, en memoria mientras dure


func _ready() -> void:
	hoja = PedidoEstanterias.crear(nivel, guardar, semilla if semilla >= 0 else randi())
	Guardado.escribir("estanterias_jugada", true)
	tiempo_total = 3600.0  # aquí no se acaba: cuenta hacia arriba
	var d := RandomNumberGenerator.new()
	d.seed = hash(hoja.lista)
	for u in hoja.lista + hoja.ocupadas:
		_tipo_de[u] = Pedido.tipo("pesado" if d.randf() < 0.25 else "estandar")
	var clave := "%s%d" % [Guardado.leer("fase"), Guardado.leer("pedido")]
	var vista_antes: bool = Ayuda.vistas.has(clave)
	Ayuda.vistas[clave] = true  # aquí no sale la ayuda del muelle
	_montar()
	if not vista_antes:
		Ayuda.vistas.erase(clave)
	if hoja.guardar:
		_por_llegar = hoja.lista.duplicate()
		_llegar()
	if Ayuda.toca("estanterias"):
		_ver_controles("EMPEZAR")


# --- La sala -----------------------------------------------------------------

func _montar_almacen() -> void:
	var fuera := Polygon2D.new()
	fuera.color = Color("0a1128")
	fuera.polygon = PackedVector2Array([Vector2(-2600, -1800), Vector2(3900, -1800), Vector2(3900, 2600), Vector2(-2600, 2600)])
	add_child(fuera)
	var fondo := _sprite(load("res://assets/fondos/almacen_pequeno.png"), FONDO)
	fondo.scale = Vector2.ONE * FONDO_ESCALA
	add_child(fondo)
	_marcar(SALIDA, "SALIDA", not hoja.guardar)
	if hoja.guardar:
		_marcar(ENTRADA, "ENTRADA", true)
	_casilla = Polygon2D.new()
	add_child(_casilla)
	for i in Ajustes.ESTANTERIAS[nivel].letras:
		var t := Ui.texto(char(65 + i), 72, Ui.AMARILLO, 0)
		t.modulate.a = 0.85
		t.size = Vector2(120, 90)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.position = ESTANTES[i] + Vector2(-60, 22)
		add_child(t)
	_mundo = Node2D.new()
	_mundo.y_sort_enabled = true
	add_child(_mundo)
	for i in Ajustes.ESTANTERIAS[nivel].letras:
		_poner_estante(char(65 + i), ESTANTES[i])
	for u in hoja.ocupadas:
		_a_la_estanteria(_nuevo_palet(u), u)
	_hojas = HojaModelo.las_de(Ajustes.ESTANTERIAS[nivel].maquinas)
	traspaleta = _crear_maquina("traspaleta")
	traspaleta.position = Vector2(640, 600)
	_mundo.add_child(traspaleta)
	if "toro" in Ajustes.ESTANTERIAS[nivel].maquinas:
		_aparcar("toro")
	_medidor = Medidor.new()
	_medidor.visible = false
	add_child(_medidor)
	_flecha.texture = load("res://assets/sprites/flecha_ruta.png")
	_flecha.scale = Palet.MEDIA_ESCALA
	_flecha.rotation = PI / 2
	_flecha.z_index = 20
	add_child(_flecha)
	_camara.position = Vector2(640, 480)
	_camara.zoom = Vector2.ONE * 0.8
	add_child(_camara)
	add_child(_capa_vista)


func _marcar(centro: Vector2, nombre: String, activa: bool) -> void:
	var r := Rect2(centro - ZONA / 2, ZONA)
	var l := Line2D.new()
	l.points = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	l.closed = true
	l.width = 5
	l.default_color = Color(Ui.AMARILLO, 0.9 if activa else 0.3)
	add_child(l)
	var t := Ui.texto(nombre, 30, Ui.AMARILLO, 8)
	t.modulate.a = 1.0 if activa else 0.4
	t.size = Vector2(200, 40)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.position = Vector2(centro.x - 100, r.end.y + 2)
	add_child(t)


func _poner_estante(letra: String, donde: Vector2) -> void:
	var n := Node2D.new()
	n.position = donde
	_mundo.add_child(n)
	var s := _sprite(load("res://assets/sprites/estanteria_hueco.png"), Vector2(0, HUELLA.y / 2))
	s.scale = Vector2.ONE * ESTANTE_ESCALA
	s.offset.y = -s.texture.get_height() / 2.0
	n.add_child(s)
	_nodos[letra] = n
	_solidos.append(Rect2(donde - HUELLA / 2, HUELLA))


func _nuevo_palet(ubicacion: String, rotas := 0) -> Palet:
	var p := Palet.crear(_tipo_de[ubicacion], Vector2.ZERO, true, rotas)
	p.set_meta("ubicacion", ubicacion)
	etiquetar(p, ubicacion, 27)
	return p


## La pegatina del palet, con su ubicación.
static func etiquetar(p: Palet, ubicacion: String, tam: int) -> void:
	var t := Ui.texto(ubicacion, tam, Color.WHITE, maxi(3, roundi(tam / 3.0)))
	t.z_index = 1
	t.size = Vector2(80, tam * 1.4)
	t.position = Vector2(-40, -18 - tam * 1.4)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(t)


func _a_la_estanteria(p: Palet, ubicacion: String) -> void:
	var n: Node2D = _nodos[PedidoEstanterias.letra(ubicacion)]
	if p.get_parent():
		p.reparent(n)
	else:
		n.add_child(p)
	p.position = Vector2(0, 12 - PedidoEstanterias.altura(ubicacion) * EstanteFrontal.BALDA * ESTANTE_ESCALA)
	p.scale = Vector2.ONE
	p.levantar(0)
	p.tambalear(0)
	sitio[ubicacion] = p


## Otro palet de los que hay que guardar, cuando la entrada está libre.
func _llegar() -> void:
	if _por_llegar.is_empty() or not cabe(Rect2(ENTRADA - Palet.HUELLA / 2, Palet.HUELLA), []) or traspaleta.pisa(Rect2(ENTRADA - ZONA / 2, ZONA)):
		return
	if palets.any(func(p: Palet) -> bool: return p.get_meta("ubicacion") in hoja.pendientes() and not sitio.values().has(p)):
		return  # de uno en uno
	_en_el_suelo(_nuevo_palet(_por_llegar.pop_front()), ENTRADA)
	Sonido.sonar("palet_suelto", -6)


func _en_el_suelo(p: Palet, donde: Vector2) -> void:
	p.position = donde
	_mundo.add_child(p)
	palets.append(p)


# --- Las máquinas ------------------------------------------------------------

func _crear_maquina(id: String) -> Traspaleta:
	var t: Traspaleta = _toro_de_alex() if id == "toro" else Traspaleta.new()
	t.tipo = Ajustes.TORO if id == "toro" else Ajustes.TRASPALETA
	t.position = APARCADA[id]
	t.nivel = self
	t.carga_caida.connect(_al_caer_carga)
	return t


func _aparcar(id: String) -> void:
	var s := _sprite(load("res://assets/sprites/%s.png" % ("toro_lado_vacio" if id == "toro" else "traspaleta_lado")), APARCADA[id])
	s.offset.y = -s.texture.get_height() / 2.0 + 30
	_mundo.add_child(s)
	_otras[id] = s


## La máquina aparcada que tiene al lado, si va vacío, o "".
func _para_cambiar() -> String:
	if traspaleta.palet:
		return ""
	for id: String in _otras:
		if traspaleta.position.distance_to(APARCADA[id]) < 150:
			return id
	return ""


## Deja la que lleva en su sitio y se sube a la otra.
func _cambiar_maquina(id: String) -> void:
	traspaleta.queue_free()
	_aparcar(maquina)
	_otras[id].queue_free()
	_otras.erase(id)
	maquina = id
	traspaleta = _crear_maquina(id)
	_mundo.add_child(traspaleta)
	Sonido.sonar("palet_colocado")


func cabe(r: Rect2, ignorar: Array[Palet]) -> bool:
	var pared := remap(r.position.y, ARRIBA, ABAJO, PARED_X[0], PARED_X[1])
	if r.position.y < ARRIBA or r.end.y > ABAJO or r.position.x < pared or r.end.x > 1280 - pared:
		return false
	for s in _solidos:
		if s.intersects(r):
			return false
	for id: String in _otras:
		if Rect2(APARCADA[id] - APARCADA_HUELLA[id] / 2, APARCADA_HUELLA[id]).intersects(r):
			return false
	return palets.all(func(p: Palet) -> bool: return p in ignorar or not p.huella().grow(-3).intersects(r))


func cabe_en_alto(r: Rect2) -> bool:
	return cabe(r, palets)


func altura_en(_punto: Vector2) -> float:
	return 0.0


func altura_para_coger(_punto: Vector2) -> float:
	return 0.0


func puede_soltar(p: Palet) -> bool:
	return cabe(Rect2(traspaleta.punto_horquilla() - Palet.HUELLA / 2, Palet.HUELLA), [p])


## Encara la estantería o el palet que tiene delante.
func ayuda(t: Traspaleta, entrada: Vector2) -> float:
	if t.dir != Vector2i.UP or absf(entrada.x) > 0.3 or entrada.y > -0.3:
		return 0.0
	var mejor := INF
	for e in ESTANTES:
		var d := e - t.punto_horquilla()
		if absf(d.x) < 50 and d.y < 40 and d.y > -170:
			mejor = d.x
	return 0.0 if mejor == INF else clampf(mejor * 6.0, -90, 90)


# --- Coger y dejar -----------------------------------------------------------

## La letra de la estantería que tiene delante, mirando hacia ella, o "".
func _delante() -> String:
	if traspaleta.dir != Vector2i.UP or not traspaleta.recta():
		return ""
	for letra: String in _nodos:
		var d: Vector2 = traspaleta.punto_horquilla() - _nodos[letra].position
		if absf(d.x) < 55 and d.y > -50 and d.y < 85:
			return letra
	return ""


func _pulsar_accion() -> void:
	if vista:
		_entra = true
		return
	var otra := _para_cambiar()
	if otra != "":
		_cambiar_maquina(otra)
	elif _delante() != "":
		_abrir_vista(_delante())
	else:
		traspaleta.usar_horquilla()


func _pulsar_subir() -> void:
	if vista or traspaleta.palet == null or _para_cambiar() != "" or _delante() != "":
		_pulsar_accion()


func _pulsar_bajar() -> void:
	if vista == null and traspaleta.palet:
		traspaleta.usar_horquilla(false)


func _soltar_accion() -> void:
	_entra = false


func _abrir_vista(letra: String) -> void:
	letra_vista = letra
	traspaleta.vel = Vector2.ZERO
	vista = EstanteFrontal.new()
	vista.alturas = 2
	vista.llega = Ajustes.LLEGA[maquina]
	vista.lleva = traspaleta.palet
	for h in vista.alturas:
		if sitio.has("%s-%d" % [letra, h]):
			vista.hay[h] = sitio["%s-%d" % [letra, h]]
	vista.x = clampf((traspaleta.punto_horquilla().x - _nodos[letra].position.x) * EstanteFrontal.AUMENTO, -160, 160)
	vista.golpe.connect(_al_golpear)
	vista.no_llega.connect(func() -> void: _decir(NO_LLEGA))
	vista.terminado.connect(_al_terminar)
	var velo := ColorRect.new()
	velo.color = Color(0.05, 0.08, 0.15, 0.82)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa_vista.add_child(velo)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var marco := Control.new()
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa_vista.add_child(marco)
	marco.position = (get_viewport_rect().size - Vector2(1280, 720)) / 2
	marco.add_child(vista)
	vista.montar(letra, HORQUILLAS[maquina][0], HORQUILLAS[maquina][1])
	_salir.visible = true
	_btn_horquilla.get_child(0).text = "ENTRAR"
	_btn_inclinar.visible = false


func cerrar_vista() -> void:
	if vista == null:
		return
	for c in _capa_vista.get_children():
		c.queue_free()
	vista = null
	_entra = false
	_salir.visible = false
	_btn_horquilla.get_child(0).text = "SUBIR / BAJAR"
	_btn_inclinar.visible = true


func _al_golpear(fuerte: bool) -> void:
	hoja.golpes += 1
	Sonido.sonar("cajas_rotas" if fuerte else "palet_suelto")
	var p := vista.lleva
	if p == null and vista.hay.has(roundi(vista.alto)):
		p = vista.hay[roundi(vista.alto)]
	if fuerte and p:
		p.romper(1)
		cajas_rotas += 1
	_decir("¡GOLPE! " + ("MÁS DESPACIO" if fuerte else "CENTRA LA HORQUILLA Y PONLA A SU ALTURA"))


func _al_terminar(altura: int) -> void:
	var u := "%s-%d" % [letra_vista, altura]
	cerrar_vista()
	var t := traspaleta
	if t.palet:
		var p := t.palet
		t.palet = null
		t.equilibrio = 0.0
		t._ignorados.erase(p)
		palets.erase(p)
		_a_la_estanteria(p, u)
		_al_guardar(p, u)
		return
	var p: Palet = sitio[u]
	sitio.erase(u)
	p.reparent(_mundo)
	palets.append(p)
	t.palet = p
	t.equilibrio = 0.0
	t._ignorados.append(p)
	# Sale de la estantería hacia atrás, lo justo para que quepa
	for i in 60:
		if t._cabe_en(t.position, t.dir):
			break
		t.position.y += 3
	p.position = t.punto_horquilla()


func _al_guardar(p: Palet, u: String) -> void:
	var suya: String = p.get_meta("ubicacion")
	if hoja.guardar and (suya in hoja.lista):
		if not hoja.colocar(suya, u):
			_mal(suya, u)
	_comprobar()


func palet_soltado(p: Palet) -> void:
	super(p)
	if hoja.guardar or not Rect2(SALIDA - ZONA / 2, ZONA).grow(14).has_point(p.position):
		return
	var u: String = p.get_meta("ubicacion")
	var toca := hoja.pendientes()
	if hoja.entregar(u):
		palets.erase(p)
		traspaleta._ignorados.erase(p)
		Sonido.sonar("puntos")
		var t := create_tween()
		t.tween_property(p, "modulate:a", 0.0, 0.6)
		t.tween_callback(p.queue_free)
		_comprobar()
	else:
		_mal(toca[0] if toca else "", u)


## El jefe lo ve al entregarlo: `quiere`, lo que pone la hoja; `es`, lo que hay.
func _mal(quiere: String, es: String) -> void:
	Sonido.sonar("frenada", -10)
	if Partida.propio() or quiere == "":
		_decir("ESE NO ESTÁ EN LA HOJA" if not hoja.guardar else "ESE NO ES SU SITIO")
		return
	_soltar_dedos()
	estado = Estado.PAUSA
	await _habla("jefe_cara_furioso", FRASE_MAL % [quiere, es])
	estado = Estado.JUGANDO


func _habla(cara: String, texto: String) -> void:
	var d := Dialogo.new([{"nombre": "JEFE", "cara": cara, "texto": texto}])
	_interfaz.add_child(d)
	await d.terminado
	d.queue_free()


## Se vuelca por el camino: otro igual vuelve al sitio del que salió.
func _al_caer_carga(p: Palet, rotas: int) -> void:
	Sonido.sonar("cajas_rotas")
	palets.erase(p)
	hoja.golpes += 1
	cajas_rotas += rotas
	_decir("¡SE HA CAÍDO! VUELVE A SU SITIO")
	var u: String = p.get_meta("ubicacion")
	if hoja.guardar and u in hoja.pendientes():
		_por_llegar.push_front(u)
	elif not sitio.has(u):
		_a_la_estanteria(_nuevo_palet(u, p.rotas), u)
	else:
		_por_llegar.push_front(u)


# --- Partida -----------------------------------------------------------------

## Los que están fuera de su sitio y no son de la hoja: hay que devolverlos.
func fuera_de_sitio() -> Array[String]:
	var r: Array[String] = []
	for u: String in sitio:
		if sitio[u].get_meta("ubicacion") != u:
			r.append(sitio[u].get_meta("ubicacion"))
	for p in palets:
		var u: String = p.get_meta("ubicacion")
		if u not in hoja.pendientes():
			r.append(u)
	return r


func _comprobar() -> void:
	_tachar()
	if hoja.pendientes().is_empty() and _por_llegar.is_empty() and fuera_de_sitio().is_empty() and estado != Estado.FIN:
		_ganar()


func _trabajar(delta: float) -> void:
	hoja.tiempo += delta
	_ver_mensaje -= delta
	if vista:
		vista.mover(_mandos(), _entra, delta)
	else:
		_llegar()
	for letra: String in _nodos:
		# Si tapa a Alex, se ve a través
		var d: Vector2 = traspaleta.position - _nodos[letra].position
		var tapa := absf(d.x) < 135 and d.y < 0 and d.y > -230
		_nodos[letra].modulate.a = move_toward(_nodos[letra].modulate.a, 0.45 if tapa else 1.0, delta * 4)


## Lo que se pulsa para mover: flechas, palanca, cruz o dedo.
func _mandos() -> Vector2:
	var e := Input.get_vector("izquierda", "derecha", "arriba", "abajo") + _arrastre
	for lado: String in _cruz:
		if _cruz[lado].pulsado:
			e += Vector2.from_angle(Ayuda.GIROS[lado])
	return e.limit_length()


func _quieto() -> bool:
	return vista != null


func _tiempo_parado() -> bool:
	return true


func _decir(texto: String) -> void:
	_mensaje = texto
	_ver_mensaje = 2.5


func _que_toca() -> Array:
	if hoja == null or traspaleta == null:
		return ["", Vector2.ZERO]
	if _ver_mensaje > 0:
		return [_mensaje, Vector2.ZERO]
	if vista:
		if vista.fondo > 0.0:
			return ["DESPACIO", Vector2.ZERO]
		return ["CENTRA, SUBE A LA ALTURA Y MANTÉN ENTRAR" if Ui.tactil else "FLECHAS: CENTRAR Y SUBIR   ·   MANTÉN %s: ENTRAR   ·   %s: SALIR" % [Mando.tecla("horquilla"), Mando.tecla("girar")], Vector2.ZERO]
	var otra := _para_cambiar()
	if otra != "":
		return [_con_horquilla("PARA COGER " + ("EL TORO" if otra == "toro" else "LA TRASPALETA")), Vector2.ZERO]
	if _delante() != "":
		return [_con_horquilla("PARA VER LA ESTANTERÍA " + _delante()), Vector2.ZERO]
	var p := traspaleta.palet
	if p == null:
		var suelo := palet_en(traspaleta.punto_horquilla())
		if suelo:
			return [_con_horquilla("PARA COGERLO"), Vector2.ZERO]
		var fuera := fuera_de_sitio()
		if fuera:
			return ["DEVUELVE EL PALET %s A SU SITIO" % fuera[0], Vector2.ZERO]
		if hoja.guardar:
			return ["COGE EL PALET DE LA ENTRADA", ENTRADA - Vector2(0, 90)] if not palets.is_empty() else ["", Vector2.ZERO]
		return ["COGE LOS PALETS DE LA HOJA", Vector2.ZERO]
	var u: String = p.get_meta("ubicacion")
	if hoja.guardar or hoja.errores > 0 and u in fuera_de_sitio() and u not in hoja.lista:
		return ["LLÉVALO A LA UBICACIÓN %s" % u, Vector2.ZERO]
	return ["DÉJALO EN LA SALIDA", SALIDA - Vector2(0, 90)]


func _ganar() -> void:
	estado = Estado.FIN
	_fin_de_partida()
	for b: BotonTactil in _cruz.values():
		b.visible = false
	Sonido.sonar("record")
	var racha := int(Guardado.leer("racha_estanterias"))
	var euros := hoja.paga(racha)
	Guardado.escribir("racha_estanterias", racha + 1.0 if hoja.limpio() else 0.0, false)
	var estrellas := hoja.estrellas()
	var clave := "%d%s" % [nivel, "g" if guardar else "p"]
	var record: Array = Guardado.leer("record_estanterias").get(clave, [0.0, 0.0])
	var batido: bool = estrellas > record[0] or (estrellas == record[0] and hoja.tiempo < record[1])
	if batido:
		Guardado.leer("record_estanterias")[clave] = [float(estrellas), snappedf(hoja.tiempo, 0.1)]
	if con_premio:
		Guardado.sumar("dinero", euros)
		Guardado.sumar("dinero_ganado", euros)
	Guardado.guardar()
	Cortos.ganado = Cortos.activo
	await get_tree().create_timer(0.8).timeout
	if hoja.limpio() and not Partida.propio():
		await _habla("jefe_cara_sonriente", FRASE_BIEN)
	var filas := [["Tiempo", "%d s" % roundi(hoja.tiempo), "icono_tiempo"],
		["Palets correctos", "%d de %d" % [maxi(0, hoja.lista.size() - hoja.errores), hoja.lista.size()], "icono_palet"],
		["Golpes", str(hoja.golpes), "icono_caja_rota"],
		["Paga" if con_premio else "Pagaría", Ui.euros(euros), "icono_moneda"]]
	if racha > 0 and hoja.limpio():
		filas.append(["Seguidos sin fallos", str(racha + 1), "icono_trofeo"])
	_panel = Ui.cuadro(_interfaz, "¡NUEVO RÉCORD!" if batido else "PEDIDO TERMINADO", filas,
		Probar.al_acabar([["SEGUIR", _ir_al_menu], ["OTRA VEZ", _repetir]]), estrellas, false)


func _ir_al_menu() -> void:
	if Cortos.activo:
		Cortos.acabar(get_tree())
	else:
		super()


func _cuadro_pausa() -> Control:
	return Pausa.cuadro(self, _interfaz, _continuar, [], true, true)


# --- Interfaz ----------------------------------------------------------------

func _objetivo() -> Array[String]:
	var que := "Coge los palets de la hoja y déjalos en la SALIDA." if not hoja.guardar else "Guarda cada palet de la ENTRADA en la ubicación que pone."
	var como := "\n\"C-1\" es la estantería C, altura 1. La altura 0 es el suelo."
	if "toro" in Ajustes.ESTANTERIAS[nivel].maquinas:
		como += "\nCon la traspaleta no se llega a la altura 1: el toro está en la esquina."
	return ["EL ALMACÉN", que + como]


func _ver_controles(texto_boton := "CONTINUAR") -> void:
	estado = Estado.PAUSA
	if is_instance_valid(_panel):
		_panel.queue_free()
	var o := _objetivo()
	_panel = Ayuda.mostrar(_interfaz, o[0], o[1], _controles, texto_boton, _continuar)


func _controles() -> Array:
	var filas := [[Ayuda.FLECHAS, "Moverse. De frente: centrar y subir la horquilla"]]
	if Ui.tactil:
		filas.append([["BOTÓN"], "Delante de una estantería, verla de frente"])
		filas.append([["ENTRAR"], "De frente, mantener para entrar. Despacio"])
	else:
		filas.append([[Mando.tecla("horquilla")], "Ver la estantería. De frente, mantener para entrar"])
		filas.append([[Mando.tecla("girar")], "De frente, salir"])
	return filas


func _montar_interfaz() -> void:
	super()
	_interfaz.get_parent().layer = 2  # la vista de frente va debajo
	var marco := Ui.panel()
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", -4)
	marco.add_child(lista)
	lista.add_child(Ui.texto("GUARDAR" if hoja.guardar else "PREPARAR", 24, Ui.AMARILLO))
	for u in hoja.lista:
		var t := Ui.texto(u, 34)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lista.add_child(t)
		var raya := ColorRect.new()
		raya.color = Ui.VERDE
		raya.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.add_child(raya)
		raya.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
		raya.offset_top = -2
		raya.offset_bottom = 3
		raya.visible = false
		_filas[u] = [t, raya]
	_anclar(marco, 0.0, 0.0, Vector2(8, 98))
	_salir = Ui.boton("SALIR", 200)
	_salir.focus_mode = Control.FOCUS_NONE
	_salir.visible = false
	_salir.pressed.connect(cerrar_vista)
	_anclar(_salir, 1.0, 0.0, Vector2(-8, 112))


func _tachar() -> void:
	for u: String in _filas:
		var si := u in hoja.hechas
		_filas[u][1].visible = si
		_filas[u][0].modulate = Color(0.75, 0.9, 0.75) if si else Color.WHITE


func _actualizar_marcadores() -> void:
	super()
	_c_tiempo.color(Color.WHITE)
	@warning_ignore("integer_division")
	_c_tiempo.poner("%02d:%02d" % [int(hoja.tiempo) / 60, int(hoja.tiempo) % 60])
	for c: Contador in [_c_palets, _c_rotas, _c_caidas]:
		c.visible = false


func _physics_process(delta: float) -> void:
	super(delta)
	if vista:
		_medidor.visible = false
		_flecha.visible = false


func _input(evento: InputEvent) -> void:
	if evento.is_action_pressed("girar") and estado == Estado.JUGANDO:
		cerrar_vista()
	super(evento)
