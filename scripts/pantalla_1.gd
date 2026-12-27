extends Almacen
## El almacén: cargar el camión y, en el destino, descargarlo. Con la traspaleta los
## palets van por el suelo; con el toro, que se compra, también unos encima de otros.
## El suelo del camión es una cuadrícula. Los límites para apilar están en ajustes.gd.

const LINEA_FINAL := [{"nombre": "JEFE", "cara": "jefe_cara_sonriente",
	"texto": "¡Bien hecho, chaval! No está mal para ser el primero. Bueno, el camión está listo. Tienes las direcciones en el GPS. ¡Y no te entretengas! Las entregas no se hacen solas."}]
const CAMION_X := 640.0
const CAMION_FILAS_Y: Array[float] = [122.9, 143.5, 166.6, 192.4, 221.4, 254.0]  # juntas de las chapas
const CAMION_MITAD_FONDO := 67.0
const CAMION_MITAD_PUERTA := 95.0
const NINGUNA := Vector2i(-1, -1)

const HUECO_SUELO := Vector2(92, 46)  ## Cada sitio para dejar un palet al descargar
## Dónde sale otro palet si uno se rompe y su sitio no vale
const RESERVA: Array[Vector2] = [Vector2(200, 535), Vector2(1085, 535)]
const BACHES_1: Array[Vector2] = [Vector2(640, 455), Vector2(960, 492)]
const HUECOS_1: Array[Vector2] = [Vector2(415, 470), Vector2(868, 440)]
const OBJETOS := [
	["cajas_monton", Vector2(150, 430), Vector2(74, 34)],
	["caja_suelta", Vector2(985, 385), Vector2(42, 24)],
	["cono", Vector2(96, 548), Vector2(26, 14)],
	["pila_palets", Vector2(112, 290), Vector2(80, 40)],
	["caja_abierta", Vector2(190, 308), Vector2(52, 24)],
]
## La rampa: única entrada al camión. El suelo por el que se pasa se ensancha hacia abajo
const RAMPA := Rect2(473, 250, 334, 122)
const RAMPA_MITAD_ARRIBA := 101.0
const RAMPA_MITAD_ABAJO := 134.0
const FLEJES := Vector2(320, 345)  ## Donde se deja el palet para precintarlo
const FLEJES_PUESTO := Vector2(320, 288)
const ESTANTE := Vector2(1110, 285)
const ESTANTE_MADERA := Vector2(1076, 330)  ## Donde se cogen y se devuelven las placas
const ESTANTE_METAL := Vector2(1144, 330)
const PARCHE := "res://assets/sprites/parche_cemento.png"
## El almacén pequeño de Alex, unido a su muelle por los pasos de los lados. Está en la
## misma escena, más abajo, para que la carga siga como estaba al volver.
const SALA := Vector2(0, 3000)
const SALA_ESCALA := 1560.0 / 1920.0
const SALA_FONDO := Color("0a1128")  ## Lo de fuera, del color de la imagen
const SALA_ARRIBA := 436.0
const SALA_ABAJO := 698.0
const SALA_PARED := [404.0, 234.0]  ## La izquierda, arriba y abajo del suelo. La otra, igual
const SALA_PUERTA := [500.0, 590.0]  ## Altura del suelo entre la que se pasa
const MUELLE_PASO := [385.0, 500.0]
## Estado de una placa, en su `zona`
enum { EN_ESTANTE, EN_SUELO, PARTIDA }

var descarga := false
var con_toro := false
var pedido := 1
var avisa := true  ## Dice si lo que se va a apilar se caerá

var placas: Array[Palet] = []

var en_sala := false  ## Alex está en su almacén y no en el muelle

var _explica: Explicaciones
var _precintando: Palet  ## El que se está precintando a mano
var _pulsado := 0.0  # segundos con el botón apretado
var flejes := 0  ## Palets que se pueden precintar. Se descuentan al acabar de cargar
var _herramientas := false
var _arreglando := Vector2.INF  ## El bache o el hueco que se está arreglando
var _obra := {}  # sitio -> de 0 a 1, lo que lleva arreglado
var _txt_flejes: Label
var _mano: Sprite2D  # lo que usa Alex, junto a la barra
var _enflejadora := false
var _barra := Node2D.new()
var _relleno := ColorRect.new()
var _txt_placas: Array[Label] = []  # las que quedan: madera y metal
var _zonas: Array[Vector2] = []  ## Al descargar, los sitios marcados en el suelo
var _motor: AudioStreamPlayer


func _ready() -> void:
	pedido = int(Guardado.leer("pedido"))
	descarga = Guardado.leer("fase") == "descarga"
	con_toro = Partida.tiene("toro")
	var semilla := int(Guardado.leer("semilla"))
	var carga: Array = Guardado.leer("carga").duplicate()
	_enflejadora = Partida.tiene("maquina_flejes")
	_herramientas = Partida.tiene("herramientas")
	flejes = int(Guardado.leer("flejes"))
	_explica = Explicaciones.new(self)
	objetos = OBJETOS
	if en_casa():
		# Los pasos a la sala, despejados
		objetos = OBJETOS.filter(func(o: Array) -> bool: return o[0] not in ["cajas_monton", "cono"])
	# El suelo es del almacén, no del pedido: donde se descarga se carga el siguiente
	var almacen := int(Guardado.leer("suelo_pedido"))
	if en_casa():
		pass  # su suelo está nuevo
	elif almacen == 0:
		baches = BACHES_1.duplicate()
		huecos = HUECOS_1.duplicate()
	else:
		var suelo := Pedido.suelo(almacen, int(Guardado.leer("suelo_semilla")))
		baches = suelo.baches
		huecos = suelo.huecos
	if descarga:
		carga.sort_custom(func(a: Array, b: Array) -> bool: return a[3] < b[3])
		for c in carga:
			tipos.append(Pedido.tipo(c[0]))
			sitios.append(_centro_casilla(Vector2i(c[1], c[2]), Vector2i(2, 1)))
		@warning_ignore("integer_division")
		var cuantas := mini(Ajustes.SITIOS_ALMACEN, (carga.size() + 1) / 2 + 2) if con_toro else carga.size()
		for i in cuantas:
			_zonas.append(_sitio_suelo(i, cuantas))
	else:
		for t in Pedido.palets(pedido, semilla, con_toro):
			tipos.append(Pedido.tipo(t.id))
		var abajo := mini(tipos.size(), Ajustes.SITIOS_ALMACEN)
		for i in tipos.size():
			sitios.append(_sitio_suelo(i % abajo, abajo))
	tiempo_total = Pedido.segundos_almacen(pedido, tipos.size(), descarga)
	_montar()
	_montar_placas()
	_montar_barra()

	# Los que van encima de otros o dentro del camión
	for i in palets.size():
		var p := palets[i]
		var pila := _pila(p.origen).filter(func(o: Palet) -> bool: return palets.find(o) < i)
		if descarga:
			p.casilla = Vector2i(carga[i][1], carga[i][2])
			p.romper(int(carga[i][5]))
			if carga[i][4] and not p.precintado:
				p.precintar()
			p.scale = Vector2.ONE * escala_en(p.origen)
		p.apoyar(p.origen, pila.size(), _alto_pila(pila))
	_guiar()
	traspaleta.carga_caida.connect(func(_p: Palet, _r: int) -> void: _contar_caida())
	if en_casa() and not Guardado.leer("sala_vista"):
		_pasar(true, -1)
	avisa = Guardado.leer("pedidos_toro") < Ajustes.PEDIDOS_CON_AVISO
	if con_toro:
		_motor = Sonido.bucle(self, "motor_toro")


func _sitio_suelo(i: int, de: int) -> Vector2:
	return Vector2(640 + (i - (de - 1) / 2.0) * (150 if de < 6 else 142), 634 if con_toro else 612)


## El motor del toro sube con la velocidad y se calla en pausa y al acabar.
func _process(delta: float) -> void:
	if _motor:
		var f := traspaleta.vel.length() / traspaleta.tipo.velocidad
		_motor.volume_linear = move_toward(_motor.volume_linear, 0.22 + 0.25 * f if estado == Estado.JUGANDO else 0.0, delta)
		_motor.pitch_scale = 0.85 + 0.3 * f


func _maquina() -> Traspaleta:
	var t := Toro.new() if con_toro else Traspaleta.new()
	t.tipo = Ajustes.TORO if con_toro else Ajustes.TRASPALETA
	t.position = Vector2(640, 500) if con_toro else Vector2(560, 412)
	return t


func en_casa() -> bool:
	return Partida.propio() and not descarga


# --- La sala -----------------------------------------------------------------

func _pintar_sala() -> void:
	var fuera := Polygon2D.new()
	fuera.color = SALA_FONDO
	fuera.polygon = PackedVector2Array([SALA + Vector2(-900, -700), SALA + Vector2(2200, -700), SALA + Vector2(2200, 1500), SALA + Vector2(-900, 1500)])
	add_child(fuera)
	var fondo := _sprite(load("res://assets/fondos/almacen_pequeno.png"), SALA + Vector2(640, 0))
	fondo.scale = Vector2.ONE * SALA_ESCALA
	fondo.offset.y = fondo.texture.get_height() / 2.0
	add_child(fondo)
	for x in [128, 1152]:
		_texto_suelo("ALMACÉN", Vector2(x, 520))


## Hasta dónde llega el suelo por la izquierda, a esa altura de la sala.
static func _pared(y: float) -> float:
	return remap(y, SALA_ARRIBA, SALA_ABAJO, SALA_PARED[0], SALA_PARED[1])


func _cabe_en_sala(r: Rect2) -> bool:
	r.position -= SALA
	var x := _pared(r.position.y)
	return r.position.y > SALA_ARRIBA and r.end.y < SALA_ABAJO and r.position.x > x and r.end.x < 1280 - x


## Las paredes de la sala están inclinadas: al subir pegado a una, se resbala por ella.
func _despegar(t: Traspaleta, entrada: Vector2) -> float:
	if entrada.y > -0.3:
		return 0.0
	for r in t._huellas(t.position, t.dir):
		var x := _pared(r.position.y - SALA.y) + 8.0
		if r.position.x < x:
			return 170.0
		if r.end.x > 1280 - x:
			return -170.0
	return 0.0


## Al llegar al paso de un lado se cambia de sitio. Con un palet encima, no.
func _mirar_pasos() -> void:
	var t := traspaleta
	if not en_casa() or t.dir.x == 0 or t.palet:
		return
	var y := t.position.y - (SALA.y if en_sala else 0.0)
	var paso: Array = SALA_PUERTA if en_sala else MUELLE_PASO
	if y < paso[0] or y > paso[1]:
		return
	var borde := _pared(y) if en_sala else SUELO.position.x
	for r in t._huellas(t.position, t.dir):
		var falta := r.position.x - borde if t.dir.x < 0 else 1280 - borde - r.end.x
		if falta < 10:
			_pasar(not en_sala, t.dir.x)
			return


## Sale por el otro extremo, andando hacia el mismo lado.
func _pasar(a_la_sala: bool, hacia: int) -> void:
	en_sala = a_la_sala
	var y: float = 545.0 if en_sala else 442.0
	var borde := _pared(y) if en_sala else SUELO.position.x
	var t := traspaleta
	t.vel = Vector2.ZERO
	t.dir = Vector2i(hacia, 0)
	for lejos in range(30, 200, 5):
		var x := borde + lejos
		t.position = Vector2(1280 - x if hacia < 0 else x, y) + (SALA if en_sala else Vector2.ZERO)
		if t._cabe_en(t.position, t.dir):
			break
	t._dibujar()
	_camara.position = Vector2(640, 360) + (SALA if en_sala else Vector2.ZERO)
	if not en_sala:
		Guardado.escribir("sala_vista", true)


func _pintar_suelo() -> void:
	if en_casa():
		_pintar_sala()
	# Lo arreglado con cemento, en el almacén que sea, ya no vuelve a romperse
	for a: Array in Guardado.leer("arreglados"):
		var sitio := Vector2(a[0], a[1])
		if sitio in baches or sitio in huecos:
			baches.erase(sitio)
			huecos.erase(sitio)
			add_child(_sprite(load(PARCHE), sitio))
	for z in _zonas:
		var l := Line2D.new()
		var r := Rect2(z - HUECO_SUELO / 2, HUECO_SUELO)
		l.points = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		l.closed = true
		l.width = 4
		l.default_color = Color("d9a934", 0.9)
		add_child(l)
	var f := Rect2(FLEJES - HUECO_SUELO / 2, HUECO_SUELO).grow(4)
	for r: Rect2 in [Rect2(f.position, Vector2(f.size.x, 4)), Rect2(f.position.x, f.end.y - 4, f.size.x, 4),
			Rect2(f.position, Vector2(4, f.size.y)), Rect2(f.end.x - 4, f.position.y, 4, f.size.y)]:
		var lado := ColorRect.new()
		lado.color = Color("d9a934", 0.9)
		lado.position = r.position
		lado.size = r.size
		add_child(lado)
	_texto_suelo("FLEJES", FLEJES + Vector2(0, 42))
	_texto_suelo("PLACAS", ESTANTE + Vector2(0, 66))


func _poner_rampa() -> void:
	var tex: Texture2D = load("res://assets/sprites/rampa.png")
	var r := _sprite(tex, RAMPA.position)
	r.centered = false
	r.scale = RAMPA.size / tex.get_size()
	add_child(r)
	_poner_objeto.call_deferred("enflejadora" if _enflejadora else "puesto_flejes", FLEJES_PUESTO, Vector2(140, 30))
	if not descarga:
		var rollo := _sprite(load("res://assets/sprites/rollo_fleje.png"), FLEJES + Vector2(-72, -8))
		rollo.scale = Vector2.ONE * 0.62
		add_child(rollo)
		_txt_flejes = Ui.texto("", 20, Color.WHITE, 8)
		_txt_flejes.position = FLEJES + Vector2(-102, 10)
		_txt_flejes.size.x = 60
		_txt_flejes.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(_txt_flejes)
		_contar_flejes()
	_poner_objeto.call_deferred("estante_placas", ESTANTE, Vector2(130, 30))


# --- Placas para los baches y los huecos -------------------------------------

func _montar_placas() -> void:
	for i in 2:
		var t := Ui.texto("", 20, Color.WHITE, 8)
		t.position = Vector2([ESTANTE_MADERA, ESTANTE_METAL][i].x - 30, 288)
		t.size.x = 60
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(t)
		_txt_placas.append(t)
	var guardadas: Array = Guardado.leer("placas")
	for i in Ajustes.PLACAS.size():
		var tipo := Ajustes.PLACAS[i]
		var p := Palet.crear(tipo, _sitio_estante(tipo))
		p.zona = EN_ESTANTE
		if i < guardadas.size() and guardadas[i][1] > 0:
			p.position = Vector2(guardadas[i][2], guardadas[i][3])
			p.zona = int(guardadas[i][1])
		placas.append(p)
		_ras.add_child(p)
		if p.zona == PARTIDA:
			p.partir()
	_contar_placas()


func _sitio_estante(tipo: TipoPalet) -> Vector2:
	return ESTANTE_METAL if tipo.aguanta_toro else ESTANTE_MADERA


## Las del estante no se ven sueltas: están en su dibujo, con el número que queda.
func _contar_placas() -> void:
	for i in 2:
		var n := placas.filter(func(p: Palet) -> bool: return p.zona == EN_ESTANTE and p.tipo.aguanta_toro == (i == 1)).size()
		_txt_placas[i].text = "x%d" % n
		_txt_placas[i].add_theme_color_override("font_color", Color.WHITE if n else Ui.ROJO)
	for p in placas:
		p.visible = p.zona != EN_ESTANTE


func _guardar_placas() -> void:
	_contar_placas()
	Guardado.escribir("placas", placas.map(func(p: Palet) -> Array:
		return [String(p.tipo.id), maxi(p.zona, 0), p.position.x, p.position.y]))


func _tapado(centro: Vector2) -> bool:
	return placas.any(func(p: Palet) -> bool: return p.zona == EN_SUELO and p.position.distance_to(centro) < 8)


func huecos_sin_tapar() -> Array[Vector2]:
	return huecos.filter(func(h: Vector2) -> bool: return not _tapado(h))


## Si queda alguna que no esté ya tapando algo.
func quedan_placas() -> bool:
	return placas.any(func(p: Palet) -> bool: return p.zona != PARTIDA and not (p.zona == EN_SUELO and _sobre_agujero(p.position)))


func _sobre_agujero(sitio: Vector2) -> bool:
	return (baches + huecos).any(func(h: Vector2) -> bool: return h.distance_to(sitio) < 8)


## Dónde quedaría la placa que lleva: el estante, un agujero o el suelo. INF si no se puede.
func _destino_placa(punto: Vector2, p: Palet) -> Vector2:
	if absf(punto.x - ESTANTE.x) < 75 and punto.y < ESTANTE_MADERA.y + 26:
		return _sitio_estante(p.tipo)
	for h: Vector2 in huecos + baches:
		var d := (h - punto).abs()
		if d.x < 48 and d.y < 32:
			return Vector2.INF if _tapado(h) else h
	if _cerca_camion(punto) or not cabe(Rect2(punto - Palet.HUELLA / 2, Palet.HUELLA), []):
		return Vector2.INF
	return punto


func _soltar_placa(p: Palet) -> void:
	var sitio := _destino_placa(traspaleta.punto_horquilla(), p)
	p.zona = EN_ESTANTE if sitio == _sitio_estante(p.tipo) else EN_SUELO
	p.position = sitio
	p.reparent(_ras)
	# Las partidas que hubiera debajo se quitan de en medio
	for o in placas:
		if o.zona == PARTIDA and o.position.distance_to(sitio) < 8:
			o.position = Vector2(-500, -500)
	Sonido.sonar("palet_suelto")
	_guardar_placas()


## El toro parte las de madera que tapan un agujero.
func _pisar_placas() -> void:
	if not con_toro:
		return
	for p in placas:
		if p.zona == EN_SUELO and not p.tipo.aguanta_toro and _pisa(traspaleta.position, p.position) and _sobre_agujero(p.position):
			p.partir()
			p.zona = PARTIDA
			Sonido.sonar("cajas_rotas", -4)
			_guardar_placas()


# --- Flejes ------------------------------------------------------------------

func _montar_barra() -> void:
	var marco := _sprite(load("res://assets/sprites/barra_vacia.png"), Vector2.ZERO)
	marco.scale = Vector2.ONE * 0.6
	_barra.add_child(marco)
	_relleno.color = Ui.VERDE
	_relleno.position = Vector2(-50, -5)
	_barra.add_child(_relleno)
	_mano = _sprite(load("res://assets/sprites/flejadora_mano.png"), Vector2(-82, -2))
	_barra.add_child(_mano)
	_barra.z_index = 60
	_barra.visible = false
	add_child(_barra)


func _contar_flejes() -> void:
	_txt_flejes.text = "x%d" % flejes
	_txt_flejes.add_theme_color_override("font_color", Color.WHITE if flejes else Ui.ROJO)


func palet_en_flejes(sin: Palet = null) -> Palet:
	for p in palets:
		if p != traspaleta.palet and p != sin and p.position.distance_to(FLEJES) < 6:
			return p
	return null


func precintados() -> int:
	return palets.filter(func(p: Palet) -> bool: return p.precintado and not p.tipo.viene_precintado).size()


## El palet que Alex tiene delante para precintar a mano, o null.
func _para_precintar() -> Palet:
	if traspaleta.palet or descarga or flejes == 0:
		return null
	var p := palet_en_flejes()
	return p if p and not p.precintado and palet_en(traspaleta.punto_horquilla()) == p else null


## El bache o el hueco que Alex tiene al alcance, si lleva las herramientas y las manos libres.
func _para_arreglar() -> Vector2:
	if not _herramientas or traspaleta.palet or palet_en(traspaleta.punto_horquilla()):
		return Vector2.INF
	var mejor := Vector2.INF
	for h: Vector2 in huecos + baches:
		var d := (h - traspaleta.punto_horquilla()).abs()
		if (d.x < 60 and d.y < 42 or _pisa(traspaleta.position, h)) and not _tapado(h):
			if h.distance_to(traspaleta.position) < mejor.distance_to(traspaleta.position):
				mejor = h
	return mejor


func _arreglar(sitio: Vector2) -> void:
	baches.erase(sitio)
	huecos.erase(sitio)
	_agujeros[sitio].texture = load(PARCHE)
	for p in placas:
		if p.zona == PARTIDA and p.position.distance_to(sitio) < 8:
			p.position = Vector2(-500, -500)
	Guardado.leer("arreglados").append([sitio.x, sitio.y])
	_guardar_placas()
	Sonido.sonar("palet_colocado")


func _pulsar_accion() -> void:
	_precintando = null if _enflejadora else _para_precintar()
	_arreglando = _para_arreglar() if _precintando == null else Vector2.INF
	_pulsado = 0.0
	if _precintando == null and _arreglando == Vector2.INF:
		traspaleta.usar_horquilla()


## Un toque corto coge el palet aunque esté sin precintar.
func _soltar_accion() -> void:
	if _precintando and _pulsado < Ajustes.TOQUE_CORTO and estado == Estado.JUGANDO:
		traspaleta.usar_horquilla()
	_precintando = null
	_arreglando = Vector2.INF


func _quieto() -> bool:
	return (_precintando != null or _arreglando != Vector2.INF) and _pulsado >= Ajustes.TOQUE_CORTO


func _tiempo_parado() -> bool:
	return _explica.cartel != null or en_sala


func _trabajar(delta: float) -> void:
	_mirar_pasos()
	if en_sala:
		return
	_explica.tic(delta, _interfaz)
	_pisar_placas()
	var p: Palet = null
	var avance := -1.0  # lo que enseña la barra
	if _arreglando != Vector2.INF:
		_pulsado += delta
		if _para_arreglar() != _arreglando:
			_arreglando = Vector2.INF
		elif _quieto():
			avance = _obra.get(_arreglando, 0.0) + delta / Ajustes.SEGUNDOS_CEMENTO
			_obra[_arreglando] = avance
			_barra.position = _arreglando - Vector2(-16, 62)
			if avance >= 1.0:
				_arreglar(_arreglando)
				_arreglando = Vector2.INF
				avance = -1.0
	elif _precintando:
		_pulsado += delta
		if _para_precintar() != _precintando:
			_precintando = null
		elif _quieto():
			p = _precintando
			p.fleje += delta / Ajustes.SEGUNDOS_PRECINTO
	elif _enflejadora and not descarga and flejes > 0:
		p = palet_en_flejes()
		if p and p.precintado:
			p = null
		if p:
			p.fleje += delta / Ajustes.SEGUNDOS_ENFLEJADORA
	if p and p.fleje >= 1.0:
		p.precintar()
		flejes -= 1
		_contar_flejes()
		_precintando = null
		p = null
		Sonido.sonar("palet_colocado")
	if p:
		avance = p.fleje
		_barra.position = p.position - Vector2(-16, p.alto_carga() + 24)
	_barra.visible = avance >= 0.0
	if _barra.visible:
		_relleno.size = Vector2(100 * minf(avance, 1.0), 10)
		_mano.texture = load("res://assets/sprites/%s.png" % ("flejadora_mano" if p else "caja_herramientas"))
		_mano.scale = Vector2.ONE * (0.26 if p else 0.45)
	# El botón cambia de dibujo cuando hay que mantenerlo
	var icono := "icono_horquilla"
	if not _enflejadora and _para_precintar():
		icono = "flejadora_mano"
	elif _para_arreglar() != Vector2.INF:
		icono = "caja_herramientas"
	_btn_horquilla.get_meta("icono").texture = load("res://assets/sprites/%s.png" % icono)
	_btn_horquilla.get_child(0).text = "SUBIR / BAJAR" if icono == "icono_horquilla" else "MANTENER"


# --- Lo que la máquina pregunta al nivel -------------------------------------

func _cabe_en_camion(r: Rect2) -> bool:
	if r.position.y < CAMION_FILAS_Y[0]:
		return false
	var mitad := _mitad_camion(r.position.y) + 6.0
	return r.position.x >= CAMION_X - mitad and r.end.x <= CAMION_X + mitad


## En la rampa solo se entra por abajo: los bordes no dejan pasar.
func cabe(r: Rect2, ignorar: Array[Palet]) -> bool:
	if en_sala:
		return _cabe_en_sala(r)
	if r.position.y >= CAMION.end.y and r.position.y < RAMPA.end.y and r.end.x > RAMPA.position.x and r.position.x < RAMPA.end.x:
		var mitad := lerpf(RAMPA_MITAD_ARRIBA, RAMPA_MITAD_ABAJO, inverse_lerp(CAMION.end.y, RAMPA.end.y, r.position.y))
		if r.position.x < CAMION_X - mitad or r.end.x > CAMION_X + mitad:
			return false
	return super(r, ignorar)


## Para el palet que el toro lleva en alto: solo estorban paredes, camión y objetos.
func cabe_en_alto(r: Rect2) -> bool:
	return cabe(r, palets)


func en_camion(t: Traspaleta) -> bool:
	return t.dir == Vector2i.UP and t.punto_horquilla().y < CAMION.end.y + 10 and absf(t.position.x - CAMION_X) < CAMION_MITAD_PUERTA


## Coge siempre el de arriba de la pila. Si no hay palet, una placa.
func palet_en(punto: Vector2) -> Palet:
	var p := super(punto)
	return _pila(p.position)[-1] if p else _placa_en(punto)


func _placa_en(punto: Vector2) -> Palet:
	for p in placas:
		var d := (p.position - punto).abs()
		if p.zona != PARTIDA and p != traspaleta.palet and d.x < (34 if p.zona == EN_ESTANTE else 44) and d.y < 28:
			return p
	return null


func palet_cogido(p: Palet) -> void:
	if p.tipo.placa:
		p.reparent(_mundo)
		p.zona = -1
		_guardar_placas()
		super(p)
		return
	p.zona = -1
	p.piso = 0
	super(p)


## Palets apoyados en un sitio, de abajo arriba.
func _pila(sitio: Vector2) -> Array[Palet]:
	var llevado := traspaleta.palet if traspaleta else null
	var pila: Array[Palet] = palets.filter(func(p: Palet) -> bool:
		return p != llevado and p.position.distance_to(sitio) < 6)
	pila.sort_custom(func(a: Palet, b: Palet) -> bool: return a.piso < b.piso)
	return pila


func _pila_sin(sitio: Vector2, p: Palet) -> Array[Palet]:
	return _pila(sitio).filter(func(o: Palet) -> bool: return o != p)


func _alto_pila(pila: Array) -> float:
	return 0.0 if pila.is_empty() else pila[-1].apoyo + pila[-1].alto_para_apilar()


## Dónde caería el palet que lleva: {sitio, casilla, zona, pila}. Vacío si no se puede.
func _destino(punto: Vector2, llevado: Palet) -> Dictionary:
	if _cerca_camion(punto):
		var c := casilla_para(punto, llevado)
		if c == NINGUNA:
			return {}
		var centro := _centro_casilla(c, llevado.tipo.casillas_camion)
		return {"sitio": centro, "casilla": c, "zona": -1, "pila": _pila_sin(centro, llevado)}
	if absf(FLEJES.x - punto.x) < 52 and absf(FLEJES.y - punto.y) < 40 and not descarga:
		return {"sitio": FLEJES, "casilla": NINGUNA, "zona": -1, "pila": [], "flejes": true} if palet_en_flejes(llevado) == null else {}
	for i in _zonas.size():
		var d := (_zonas[i] - punto).abs()
		if d.x < 50 and d.y < 40:
			var pila := _pila_sin(_zonas[i], llevado)
			if not pila.is_empty() and not con_toro:
				return {}
			return {"sitio": _zonas[i], "casilla": NINGUNA, "zona": i, "pila": pila}
	if con_toro:
		var mejor: Palet = null
		for p in palets:
			var d := (p.position - punto).abs()
			if p != llevado and p.piso == 0 and p.casilla.x < 0 and d.x < 42 and d.y < 30 and (mejor == null or d.length() < mejor.position.distance_to(punto)):
				mejor = p
		if mejor:
			return {"sitio": mejor.position, "casilla": NINGUNA, "zona": mejor.zona, "pila": _pila_sin(mejor.position, llevado)}
	var r := Rect2(punto - Palet.HUELLA / 2, Palet.HUELLA)
	for z in _zonas:
		if Rect2(z - HUECO_SUELO / 2, HUECO_SUELO).intersects(r):
			return {}
	return {"sitio": punto, "casilla": NINGUNA, "zona": -1, "pila": []} if cabe(r, [llevado]) else {}


func altura_en(punto: Vector2) -> float:
	if traspaleta.palet.tipo.placa:
		return 0.0
	var d := _destino(punto, traspaleta.palet)
	return 0.0 if d.is_empty() else _alto_pila(d.pila)


func altura_para_coger(punto: Vector2) -> float:
	var p := palet_en(punto)
	return p.apoyo if p else 0.0


## Encara el palet, la columna del camión o el sitio que tiene delante al ir recto hacia él.
func ayuda(t: Traspaleta, entrada: Vector2) -> float:
	if en_sala:
		return _despegar(t, entrada)
	if t.dir.y == 0 or absf(entrada.x) > 0.3 or entrada.y * t.dir.y < 0.3:
		return 0.0
	var punto := t.punto_horquilla()
	var mejor := INF
	if t.palet and t.dir.y < 0 and _cerca_camion(punto - Vector2(0, 40)):
		if punto.y > 390 or absf(punto.x - CAMION_X) > 130:
			return 0.0
		for x in _carriles_libres(t.palet):
			if absf(x - punto.x) < absf(mejor):
				mejor = x - punto.x
	else:
		var objetivos: Array[Vector2] = _zonas.duplicate()
		if t.palet == null:
			objetivos.assign((palets + placas.filter(func(p: Palet) -> bool: return p.zona == EN_ESTANTE)).map(func(p: Palet) -> Vector2: return p.position))
		elif t.palet.tipo.placa:
			objetivos.assign(huecos_sin_tapar())
		else:
			objetivos.append(FLEJES)
		for o in objetivos:
			var d := o - punto
			if absf(d.x) < minf(45, absf(mejor)) and d.y * t.dir.y > -20 and absf(d.y) < 130:
				mejor = d.x
	return 0.0 if mejor == INF else clampf(mejor * 6.0, -90, 90)


func puede_soltar(p: Palet) -> bool:
	if p.tipo.placa:
		return _destino_placa(traspaleta.punto_horquilla(), p) != Vector2.INF
	return not _destino(traspaleta.punto_horquilla(), p).is_empty()


## Se pasa del límite o va encima de una torre: cae la pila. Un pesado sobre cajas: las aplasta.
func _se_cae(pila: Array, p: Palet) -> bool:
	if not pila.is_empty() and pila[-1].tipo.nada_encima:
		return true
	var todos := pila + [p]
	if todos.all(func(x: Palet) -> bool: return x.tipo.vacio()):
		return todos.size() > Ajustes.MAX_VACIOS_APILADOS
	return todos.filter(func(x: Palet) -> bool: return not x.tipo.vacio()).size() > Ajustes.MAX_CARGADOS_APILADOS


func _aplasta(pila: Array, p: Palet) -> bool:
	return p.tipo.aplasta_cajas and not pila.is_empty() and not pila[-1].tipo.aplasta_cajas and not pila[-1].tipo.vacio()


func palet_soltado(p: Palet) -> void:
	if p.tipo.placa:
		_soltar_placa(p)
		return
	var d := _destino(traspaleta.punto_horquilla(), p)
	var pila: Array = d.pila
	p.scale = Vector2.ONE * escala_en(d.sitio)
	if _se_cae(pila, p):
		p.apoyar(d.sitio, pila.size(), _alto_pila(pila))
		for x: Palet in pila + [p]:
			_tirar(x, 1.0 if x.piso % 2 else -1.0)
		_contar_caida()
		_actualizar_marcadores()
		return
	if _aplasta(pila, p):
		_tirar(pila.pop_back(), 1.0)
		_contar_caida()
		if estado != Estado.JUGANDO:
			return
	p.apoyar(d.sitio, pila.size(), _alto_pila(pila))
	p.casilla = d.casilla
	p.zona = d.zona
	_actualizar_marcadores()
	Sonido.sonar("palet_colocado" if _colocado(p) else "palet_suelto")
	if palets_cargados() == tipos.size():
		_ganar()


func _tirar(p: Palet, lado: float) -> void:
	p.casilla = NINGUNA
	p.zona = -1
	p.levantar(0)
	_al_caer_carga(p, p.volcar(lado))


## Se apunta en la partida: salir y volver a entrar no las borra.
func _contar_caida() -> void:
	Guardado.sumar("pedido_caidas", 1)
	Guardado.guardar()
	if Guardado.leer("pedido_caidas") < Ajustes.MAX_CAIDAS or estado != Estado.JUGANDO:
		return
	estado = Estado.FIN
	_fin_de_partida()
	_actualizar_marcadores()
	Partida.game_over(cajas_rotas)
	await get_tree().create_timer(1.4).timeout
	_panel = Ui.game_over(_interfaz, "¡DESPEDIDO!", "Se te ha caído la carga %d veces.\nHay que repetir el pedido." % Ajustes.MAX_CAIDAS, [
		["REPETIR PEDIDO", _seguir], ["MENÚ", _ir_al_menu]])


func sitios_para_reponer(origen: Vector2) -> Array[Vector2]:
	var lista: Array[Vector2] = RESERVA.duplicate()
	if not descarga:
		lista.push_front(origen)
	return lista


# --- Cuadrícula del camión ---------------------------------------------------

static func _mitad_camion(y: float) -> float:
	var t := inverse_lerp(CAMION_FILAS_Y[0], CAMION_FILAS_Y[5], y)
	return lerpf(CAMION_MITAD_FONDO, CAMION_MITAD_PUERTA, clampf(t, 0, 1))


## Altura en pantalla de una línea de la cuadrícula (0: fondo).
static func _y_de_fila(fila: float) -> float:
	var t := clampf(fila / Ajustes.CAMION_FILAS * 5.0, 0, 5)
	var i := mini(int(t), 4)
	return lerpf(CAMION_FILAS_Y[i], CAMION_FILAS_Y[i + 1], t - i)


static func _x_de_columna(columna: float, y: float) -> float:
	return CAMION_X + (columna / Ajustes.CAMION_COLUMNAS * 2.0 - 1.0) * _mitad_camion(y)


static func _centro_casilla(c: Vector2i, tam: Vector2i) -> Vector2:
	var y := _y_de_fila(c.y + tam.y / 2.0)
	return Vector2(_x_de_columna(c.x + tam.x / 2.0, y), y)


## Dentro del camión las cosas se ven más pequeñas cuanto más al fondo.
func escala_en(p: Vector2) -> float:
	if p.y > CAMION_FILAS_Y[5] or absf(p.x - CAMION_X) > CAMION_MITAD_PUERTA:
		return 1.0
	return escala_camion(p)


static func escala_camion(p: Vector2) -> float:
	return minf(1.0, _mitad_camion(p.y) / 84.0)


func _cerca_camion(p: Vector2) -> bool:
	return p.y < RAMPA.end.y + 18 and absf(p.x - CAMION_X) < RAMPA.size.x / 2 + 20


## Casilla que vale bajo ese punto, o NINGUNA.
func casilla_para(punto: Vector2, p: Palet) -> Vector2i:
	if punto.y > CAMION_FILAS_Y[5] + 8:
		return NINGUNA
	var c := _casilla_cercana(punto, p)
	return c if _casilla_libre(c, p) else NINGUNA


func _casilla_cercana(punto: Vector2, p: Palet) -> Vector2i:
	var tam := p.tipo.casillas_camion
	var mejor := Vector2i.ZERO
	var dist := INF
	for f in Ajustes.CAMION_FILAS - tam.y + 1:
		for c in Ajustes.CAMION_COLUMNAS - tam.x + 1:
			var d := _centro_casilla(Vector2i(c, f), tam).distance_to(punto)
			if d < dist:
				dist = d
				mejor = Vector2i(c, f)
	return mejor


## Libre o, con el toro, justo encima de otro palet.
func _casilla_libre(c: Vector2i, p: Palet) -> bool:
	var r := Rect2i(c, p.tipo.casillas_camion)
	for o in palets:
		if o == p or o.casilla.x < 0 or (con_toro and o.casilla == c):
			continue
		if Rect2i(o.casilla, o.tipo.casillas_camion).intersects(r):
			return false
	return true


func _carriles_libres(p: Palet) -> Array[float]:
	var libres: Array[float] = []
	var tam := p.tipo.casillas_camion
	for c in Ajustes.CAMION_COLUMNAS - tam.x + 1:
		if _casilla_libre(Vector2i(c, Ajustes.CAMION_FILAS - tam.y), p):
			libres.append(_x_de_columna(c + tam.x / 2.0, clampf(p.position.y, CAMION_FILAS_Y[0], CAMION_FILAS_Y[5])))
	return libres


## Si hay palets más cerca de la puerta que tapan el paso a esa casilla.
func _tapada(c: Vector2i, sin: Palet) -> bool:
	return palets.any(func(o: Palet) -> bool:
		return o != sin and o.casilla.y > c.y and absi(o.casilla.x - c.x) < 2)


func _marcar_casilla() -> void:
	var p := traspaleta.palet
	_casilla.visible = false
	if p == null:
		return
	var punto := traspaleta.punto_horquilla()
	if p.tipo.placa:
		var sitio := _destino_placa(punto, p)
		if sitio in huecos or sitio in baches:
			_pintar_casilla(Rect2(sitio - Vector2(55, 25), Vector2(110, 50)))
			_casilla.color = Color(Ui.VERDE, 0.45)
		return
	var d := _destino(punto, p)
	var mal: bool = d.is_empty() or _se_cae(d.pila, p) or _aplasta(d.pila, p)
	if _cerca_camion(punto):
		if punto.y > CAMION.end.y:
			return
		var c := _casilla_cercana(punto, p)
		var tam := p.tipo.casillas_camion
		var y0 := _y_de_fila(c.y)
		var y1 := _y_de_fila(c.y + tam.y)
		_casilla.polygon = PackedVector2Array([
			Vector2(_x_de_columna(c.x, y0), y0), Vector2(_x_de_columna(c.x + tam.x, y0), y0),
			Vector2(_x_de_columna(c.x + tam.x, y1), y1), Vector2(_x_de_columna(c.x, y1), y1)])
	elif not d.is_empty() and (d.zona >= 0 or not d.pila.is_empty() or d.has("flejes")):
		_pintar_casilla(Rect2(d.sitio - HUECO_SUELO / 2, HUECO_SUELO))
	else:
		return
	_casilla.visible = true
	if avisa or d.is_empty():
		_casilla.color = Color(Ui.ROJO if mal else Ui.VERDE, 0.45)
	else:
		_casilla.color = Color(Ui.AMARILLO, 0.35)  # ya no dice si se cae


func _pintar_casilla(r: Rect2) -> void:
	_casilla.polygon = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	_casilla.visible = true


# --- Qué toca hacer ----------------------------------------------------------

func _objetivo() -> Array[String]:
	var titulo := "NIVEL 1 - EL TETRIS DEL CAMIONERO" if pedido == 1 and not descarga else "PEDIDO %d: %s" % [pedido, "DESCARGA" if descarga else "CARGA"]
	var maquina := "el toro" if con_toro else "la traspaleta"
	var texto := "OBJETIVO: con %s, mete los %d palets en el camión." % [maquina, tipos.size()]
	if descarga:
		texto = "OBJETIVO: con %s, saca los %d palets\ny déjalos en los sitios marcados." % [maquina, tipos.size()]
	if con_toro and descarga:
		texto += " Hay %d: apila." % _zonas.size()
	elif con_toro:
		texto += "\nLlena desde el fondo y apila de dos en dos. Los grises, abajo.\nEncima de una torre no se puede poner nada."
	elif not descarga:
		texto += "\nEmpieza por el fondo. Después, a la carretera."
	if _herramientas and not (baches + huecos).is_empty():
		texto += "\nCon las herramientas, arregla los baches y los huecos."
	if not descarga and tipos[0].caja.fragilidad > 0:
		texto += "\nPrecinta los palets sueltos: si no, se romperán cajas por el camino."
	if not descarga and Partida.nivel() > 0:
		texto += "\nPor tus méritos, este pedido es de nivel %d: +%d %%." % [Partida.nivel() + 1, Partida.tanto_por_ciento()]
	texto += "\nSi se te caen %d veces, ¡despedido!" % Ajustes.MAX_CAIDAS
	return [titulo, texto]


func _que_toca() -> Array:
	if en_sala:
		return ["TU ALMACÉN, VACÍO. SAL AL MUELLE POR UN LADO", SALA + Vector2(1280 - _pared(545) - 30, 430)]
	var llevado := traspaleta.palet
	var delante: Palet = null if llevado else palet_en(traspaleta.punto_horquilla())
	if llevado and llevado.tipo.placa:
		return _que_toca_placa(llevado)
	if _explica.paso() == Explicaciones.MUELLE and llevado == null and not huecos_sin_tapar().is_empty() and quedan_placas():
		if delante and delante.tipo.placa and not _sobre_agujero(delante.position):
			return [_con_horquilla("PARA COGERLA"), Vector2.ZERO]
		return ["VE A POR UNA PLACA", _placa_libre() - Vector2(0, 150)]
	if _para_arreglar() != Vector2.INF:
		return ["MANTÉN PULSADO %s PARA ARREGLARLO" % ("EL BOTÓN" if Ui.tactil else "ESPACIO"), Vector2.ZERO]
	if flejes == 0 and not descarga:
		var suelto := llevado if llevado else delante
		if suelto and not suelto.tipo.placa and not suelto.precintado and suelto.casilla.x < 0 and punto_en_flejes():
			return ["NO QUEDA FLEJE: COMPRA UN ROLLO EN LA TIENDA", Vector2.ZERO]
	if llevado and not llevado.precintado and llevado.tipo.se_rompe() and _avisa_flejes():
		var va := _destino(traspaleta.punto_horquilla(), llevado)
		if va.has("flejes"):
			return [_con_horquilla("PARA DEJARLO"), Vector2.ZERO]
		if not va.is_empty() and va.casilla.x >= 0:
			return ["VA SUELTO: SE ROMPERÁN CAJAS POR EL CAMINO", FLEJES - Vector2(0, 60)]
		if palet_en_flejes() == null and not (not va.is_empty() and not va.pila.is_empty()):
			return ["VA SUELTO: LLÉVALO A LOS FLEJES", FLEJES - Vector2(0, 60)]
	if _para_precintar():
		if _enflejadora:
			return ["LA MÁQUINA LO HACE SOLA", Vector2.ZERO]
		return ["MANTÉN PULSADO %s PARA PRECINTARLO" % ("EL BOTÓN" if Ui.tactil else "ESPACIO"), Vector2.ZERO]
	if llevado:
		var d := _destino(traspaleta.punto_horquilla(), llevado)
		var donde := Vector2.ZERO
		if avisa:
			donde = _zona_para(llevado) if descarga else _hueco_camion_para(llevado)
		if not d.is_empty() and (d.zona >= 0 or d.casilla.x >= 0 or not d.pila.is_empty()):
			if avisa and (_se_cae(d.pila, llevado) or _aplasta(d.pila, llevado)):
				return ["AHÍ SE CAE: BUSCA OTRO SITIO", donde]
			if d.zona >= 0 if descarga else d.casilla.x >= 0:
				return [_con_horquilla("PARA DEJARLO"), Vector2.ZERO]
		return ["LLEVA EL PALET A UN SITIO MARCADO" if descarga else "LLEVA EL PALET DENTRO DEL CAMIÓN", donde]
	if delante and not delante.tipo.placa and not _colocado(delante):
		return [_con_horquilla("PARA COGERLO"), Vector2.ZERO]
	var p := siguiente_palet()
	if p == null:
		return ["", Vector2.ZERO]
	return ["SACA UN PALET DEL CAMIÓN" if p.casilla.x >= 0 else "VE HASTA UN PALET",
		p.position - Vector2(0, (p.apoyo + p.alto_para_apilar()) * p.scale.y + 40)]


func punto_en_flejes() -> bool:
	var d := (traspaleta.punto_horquilla() - FLEJES).abs()
	return d.x < 52 and d.y < 40


func _avisa_flejes() -> bool:
	return not descarga and flejes > 0 and (pedido <= Ajustes.PEDIDOS_CON_AVISO_FLEJES or _explica.paso() >= 0)


func _que_toca_placa(p: Palet) -> Array:
	var punto := traspaleta.punto_horquilla()
	var sitio := _destino_placa(punto, p)
	if sitio in huecos or sitio in baches:
		return [_con_horquilla("PARA DEJARLA"), Vector2.ZERO]
	var mejor := Vector2.INF
	for h in huecos_sin_tapar():
		if h.distance_to(punto) < mejor.distance_to(punto):
			mejor = h
	var donde := Vector2.ZERO if mejor == Vector2.INF else mejor - Vector2(0, 60)
	if con_toro and not p.tipo.aguanta_toro:
		return ["OJO: EL TORO ROMPE LAS DE MADERA", donde]
	return ["DEJA LA PLACA SOBRE UN HUECO O UN BACHE", donde]


## Una que se pueda coger. Con el toro, mejor la de metal.
func _placa_libre() -> Vector2:
	var mejor := ESTANTE_MADERA
	for p in placas:
		if p.zona == EN_ESTANTE or (p.zona == EN_SUELO and not _sobre_agujero(p.position)):
			mejor = p.position
			if p.tipo.aguanta_toro == con_toro:
				break
	return mejor


func _colocado(p: Palet) -> bool:
	return p.zona >= 0 if descarga else p.casilla.x >= 0


## El que conviene coger: de los que no tienen nada encima ni delante, el más cercano.
## Al cargar con el toro, los pesados y los bajos van antes que las torres, salvo que ya
## haya dónde ponerlas encima.
func siguiente_palet() -> Palet:
	var mejor: Palet = null
	var coste := INF
	var base := con_toro and not descarga and _hay_base_para_torre()
	for p in palets:
		if _colocado(p) or _pila(p.position)[-1] != p or (p.casilla.x >= 0 and _tapada(p.casilla, p)):
			continue
		var c := p.position.distance_to(traspaleta.position)
		if p.position.distance_to(FLEJES) < 6:
			c -= 20000.0  # el que se ha dejado en los flejes
		elif p.precintado and _explica.paso() >= 0 and _explica.paso() < Explicaciones.RAMPA:
			c += 3000.0  # para aprender a precintar hace falta uno suelto
		if con_toro and not descarga:
			if p.tipo.nada_encima:
				c -= 9000.0 if base else 0.0
			else:
				c -= 5000.0 if p.tipo.aplasta_cajas and not base else 2500.0
		if c < coste:
			mejor = p
			coste = c
	return mejor


## Si en el camión hay un palet suelto y a mano que aguanta una torre encima.
func _hay_base_para_torre() -> bool:
	return palets.any(func(o: Palet) -> bool:
		return o.casilla.x >= 0 and o.piso == 0 and not o.tipo.nada_encima and _pila(o.position).size() == 1 and not _tapada(o.casilla, o))


## La casilla del camión que conviene: encima de otro si se puede y, si no, al fondo.
func casilla_que_conviene(p: Palet) -> Vector2i:
	var mejor := NINGUNA
	var coste := INF
	for fila in Ajustes.CAMION_FILAS:
		for col in [0, 2]:
			var c := Vector2i(col, fila)
			if not _casilla_libre(c, p) or _tapada(c, p):
				continue
			var pila := _pila_sin(_centro_casilla(c, p.tipo.casillas_camion), p)
			if _se_cae(pila, p) or _aplasta(pila, p):
				continue
			var valor := fila - 10.0 * pila.size()
			if valor < coste:
				coste = valor
				mejor = c
	return mejor


func _hueco_camion_para(p: Palet) -> Vector2:
	var c := casilla_que_conviene(p)
	if c == NINGUNA:
		return Vector2(CAMION_X, 330)
	return Vector2(_x_de_columna(c.x + 1, CAMION_FILAS_Y[5]), 330)


## El sitio del suelo que conviene al descargar. Los bajos van a un sitio vacío mientras
## falten torres por salir, para poder ponerlas encima.
func zona_que_conviene(p: Palet) -> int:
	var torres := 0
	var bases := 0
	for o in palets:
		if o != p and o.tipo.nada_encima and not _colocado(o):
			torres += 1
		elif o.zona >= 0 and o.piso == 0 and not o.tipo.nada_encima and _pila(o.position).size() == 1:
			bases += 1
	var reservar := not p.tipo.nada_encima and torres > bases - 1
	var mejor := -1
	var coste := INF
	for i in _zonas.size():
		var pila := _pila_sin(_zonas[i], p)
		if (not pila.is_empty() and not con_toro) or _se_cae(pila, p) or _aplasta(pila, p):
			continue
		var c := _zonas[i].distance_to(traspaleta.position) - (-2000.0 if reservar else 2000.0) * pila.size()
		if c < coste:
			coste = c
			mejor = i
	return mejor


func _zona_para(p: Palet) -> Vector2:
	var i := zona_que_conviene(p)
	return Vector2.ZERO if i < 0 else _zonas[i] - Vector2(0, _alto_pila(_pila_sin(_zonas[i], p)) + 46)


# --- Partida -----------------------------------------------------------------

func palets_cargados() -> int:
	return palets.filter(_colocado).size()


func apilados() -> int:
	return palets.filter(func(p: Palet) -> bool: return _colocado(p) and p.piso > 0).size()


func puntos() -> int:
	return maxi(0, Partida.puntos_almacen(palets_cargados(), apilados(), cajas_rotas))


## La partida se guarda antes de enseñar nada, por si se cierra el juego.
func _ganar() -> void:
	estado = Estado.FIN
	_fin_de_partida()
	if descarga:
		var c := Partida.acabar_descarga(tipos.size(), apilados(), cajas_rotas, tiempo, tiempo_total)
		await get_tree().create_timer(0.8).timeout
		Sonido.sonar("puntos")
		_panel = Ui.cuadro(_interfaz, "PEDIDO %d ENTREGADO" % pedido, c.filas, [["COBRAR", _ver_cobro.bind(c)]], c.estrellas, false)
		return
	Sonido.sonar("claxon")
	var carga := palets.map(func(p: Palet) -> Array: return [String(p.tipo.id), p.casilla.x, p.casilla.y, p.piso, p.precintado, p.rotas])
	var sueltos := palets.filter(func(p: Palet) -> bool: return not p.precintado).size()
	Guardado.escribir("flejes", float(flejes), false)
	var ganados := Partida.acabar_carga(carga, apilados(), cajas_rotas, tiempo, tiempo_total)
	await get_tree().create_timer(1.6).timeout
	if pedido == 1:
		var d := Dialogo.new(LINEA_FINAL)
		_interfaz.add_child(d)
		await d.terminado
		d.queue_free()
	Sonido.sonar("puntos")
	_panel = Ui.cuadro(_interfaz, "¡CAMIÓN CARGADO!", [
		["Palets precintados", str(palets.size() - sueltos), "cajas_enflejadas"],
		["Palets sueltos: cuidado en la carretera" if palets.any(func(p: Palet) -> bool: return not p.precintado and p.tipo.se_rompe()) else "Palets sueltos", str(sueltos), "cajas_desordenadas"],
		["Queda fleje para" if flejes else "Sin fleje: compra un rollo", "%d palets" % flejes, "rollo_fleje"],
		["Cajas rotas", str(cajas_rotas), "icono_caja_rota"],
		["Puntos", "+%d" % ganados, "estrella"],
	], [["A LA CARRETERA", _seguir]])


## La primera vez el jefe explica el recibo y, al salir, se enseña la tienda.
func _ver_cobro(c: Dictionary) -> void:
	_panel.queue_free()
	var explica: bool = not Guardado.leer("cobro_explicado")
	Guardado.escribir("cobro_explicado", true)
	var botones := [["SIGUIENTE PEDIDO", _seguir], ["TIENDA", _a_la_tienda], ["MENÚ", _ir_al_menu]]
	if not Guardado.leer("tienda_avisada"):
		botones = [["CONTINUAR", _avisar_tienda]]
	_panel = Recibo.mostrar(_interfaz, "COBRO", c, explica, botones)


func _avisar_tienda() -> void:
	Guardado.escribir("tienda_avisada", true)
	_panel.queue_free()
	if not _enflejadora:
		Partida.producto_senalado = "maquina_flejes"
	_panel = Ui.cuadro(_interfaz, "MEJORAS", [], [["IR A LA TIENDA", _a_la_tienda]], -1, false)
	Ui.poner_mensaje(_panel, "Con tu dinero puedes mejorar el almacén\npara trabajar más rápido y mejor.")


func _botones_pausa() -> Array:
	var lista := super()
	if not descarga:
		lista.insert(2, ["EXPLICACIONES", _repetir_explicaciones])
	return lista


func _repetir_explicaciones() -> void:
	_explica.reiniciar()
	_continuar()


func _fin_de_partida() -> void:
	super()
	_barra.visible = false
	_explica.ver_boton(false)


func _poner_dedo(dedo: int, pos: Vector2) -> void:
	if not _explica.en_boton(pos):
		super(dedo, pos)


func _seguir() -> void:
	Partida.continuar(get_tree())


func _a_la_tienda() -> void:
	Partida.a_la_tienda = true
	get_tree().change_scene_to_file("res://escenas/tienda.tscn")
