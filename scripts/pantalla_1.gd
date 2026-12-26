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
	["caja_suelta", Vector2(1078, 420), Vector2(42, 24)],
	["cono", Vector2(508, 372), Vector2(26, 14)],
	["cono", Vector2(772, 372), Vector2(26, 14)],
	["cono", Vector2(1086, 372), Vector2(26, 14)],
	["cono", Vector2(96, 548), Vector2(26, 14)],
	["pila_palets", Vector2(112, 290), Vector2(80, 40)],
	["caja_abierta", Vector2(190, 308), Vector2(52, 24)],
	["estanteria", Vector2(1168, 262), Vector2(80, 36)],
	["palet_gris_deco", Vector2(1160, 330), Vector2(80, 36)],
	["caja_abierta", Vector2(448, 268), Vector2(50, 24)],
]
## El toro es más ancho: menos estorbos en el centro
const OBJETOS_TORO := [
	["cajas_monton", Vector2(150, 430), Vector2(74, 34)],
	["caja_suelta", Vector2(1120, 420), Vector2(42, 24)],
	["pila_palets", Vector2(112, 290), Vector2(80, 40)],
	["caja_abierta", Vector2(190, 308), Vector2(52, 24)],
	["estanteria", Vector2(1168, 262), Vector2(80, 36)],
	["palet_gris_deco", Vector2(1160, 330), Vector2(80, 36)],
	["cono", Vector2(96, 548), Vector2(26, 14)],
	["caja_abierta", Vector2(420, 268), Vector2(50, 24)],
]

var descarga := false
var con_toro := false
var pedido := 1
var avisa := true  ## Dice si lo que se va a apilar se caerá

var _zonas: Array[Vector2] = []  ## Al descargar, los sitios marcados en el suelo
var _motor: AudioStreamPlayer


func _ready() -> void:
	pedido = int(Guardado.leer("pedido"))
	descarga = Guardado.leer("fase") == "descarga"
	con_toro = Partida.tiene("toro")
	var semilla := int(Guardado.leer("semilla"))
	var carga: Array = Guardado.leer("carga").duplicate()
	objetos = OBJETOS_TORO if con_toro else OBJETOS
	var suelo := Pedido.suelo(pedido, semilla, descarga)
	baches = suelo.baches
	huecos = suelo.huecos
	if descarga:
		carga.sort_custom(func(a: Array, b: Array) -> bool: return a[3] < b[3])
		for c in carga:
			tipos.append(Pedido.TIPOS[c[0]])
			sitios.append(_centro_casilla(Vector2i(c[1], c[2]), Vector2i(2, 1)))
		@warning_ignore("integer_division")
		var cuantas := mini(Ajustes.SITIOS_ALMACEN, (carga.size() + 1) / 2 + 2) if con_toro else carga.size()
		for i in cuantas:
			_zonas.append(_sitio_suelo(i, cuantas))
	else:
		tipos = Pedido.palets(pedido, semilla, con_toro)
		if pedido == 1 and not con_toro:
			baches = BACHES_1
			huecos = HUECOS_1
		var abajo := mini(tipos.size(), Ajustes.SITIOS_ALMACEN)
		for i in tipos.size():
			sitios.append(_sitio_suelo(i % abajo, abajo))
	tiempo_total = Pedido.segundos_almacen(pedido, tipos.size())
	_montar()

	# Los que van encima de otros o dentro del camión
	for i in palets.size():
		var p := palets[i]
		var pila := _pila(p.origen).filter(func(o: Palet) -> bool: return palets.find(o) < i)
		if descarga:
			p.casilla = Vector2i(carga[i][1], carga[i][2])
			p.scale = Vector2.ONE * escala_en(p.origen)
		p.apoyar(p.origen, pila.size(), _alto_pila(pila))
	_guiar()
	traspaleta.carga_caida.connect(func(_p: Palet, _r: int) -> void: _contar_caida())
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
	t.position = Vector2(640, 440) if con_toro else Vector2(600, 390)
	return t


func _pintar_suelo() -> void:
	for z in _zonas:
		var l := Line2D.new()
		var r := Rect2(z - HUECO_SUELO / 2, HUECO_SUELO)
		l.points = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		l.closed = true
		l.width = 4
		l.default_color = Color("d9a934", 0.9)
		add_child(l)


# --- Lo que la máquina pregunta al nivel -------------------------------------

func _cabe_en_camion(r: Rect2) -> bool:
	if r.position.y < CAMION_FILAS_Y[0]:
		return false
	var mitad := _mitad_camion(r.position.y) + 6.0
	return r.position.x >= CAMION_X - mitad and r.end.x <= CAMION_X + mitad


## Para el palet que el toro lleva en alto: solo estorban paredes, camión y objetos.
func cabe_en_alto(r: Rect2) -> bool:
	return cabe(r, palets)


func en_camion(t: Traspaleta) -> bool:
	return t.dir == Vector2i.UP and t.punto_horquilla().y < CAMION.end.y + 10 and absf(t.position.x - CAMION_X) < CAMION_MITAD_PUERTA


## Coge siempre el de arriba de la pila.
func palet_en(punto: Vector2) -> Palet:
	var p := super(punto)
	return _pila(p.position)[-1] if p else null


func palet_cogido(p: Palet) -> void:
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
	var d := _destino(punto, traspaleta.palet)
	return 0.0 if d.is_empty() else _alto_pila(d.pila)


func altura_para_coger(punto: Vector2) -> float:
	var p := palet_en(punto)
	return p.apoyo if p else 0.0


## Encara el palet, la columna del camión o el sitio que tiene delante al ir recto hacia él.
func ayuda(t: Traspaleta, entrada: Vector2) -> float:
	if t.dir.y == 0 or absf(entrada.x) > 0.3 or entrada.y * t.dir.y < 0.3:
		return 0.0
	var punto := t.punto_horquilla()
	var mejor := INF
	if t.palet and t.dir.y < 0:
		if punto.y > 390 or absf(punto.x - CAMION_X) > 130:
			return 0.0
		for x in _carriles_libres(t.palet):
			if absf(x - punto.x) < absf(mejor):
				mejor = x - punto.x
	else:
		var objetivos: Array[Vector2] = _zonas.duplicate()
		if t.palet == null:
			objetivos.assign(palets.map(func(p: Palet) -> Vector2: return p.position))
		for o in objetivos:
			var d := o - punto
			if absf(d.x) < minf(45, absf(mejor)) and d.y * t.dir.y > -20 and absf(d.y) < 130:
				mejor = d.x
	return 0.0 if mejor == INF else clampf(mejor * 6.0, -90, 90)


func puede_soltar(p: Palet) -> bool:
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

func _mitad_camion(y: float) -> float:
	var t := inverse_lerp(CAMION_FILAS_Y[0], CAMION_FILAS_Y[5], y)
	return lerpf(CAMION_MITAD_FONDO, CAMION_MITAD_PUERTA, clampf(t, 0, 1))


## Altura en pantalla de una línea de la cuadrícula (0: fondo).
func _y_de_fila(fila: float) -> float:
	var t := clampf(fila / Ajustes.CAMION_FILAS * 5.0, 0, 5)
	var i := mini(int(t), 4)
	return lerpf(CAMION_FILAS_Y[i], CAMION_FILAS_Y[i + 1], t - i)


func _x_de_columna(columna: float, y: float) -> float:
	return CAMION_X + (columna / Ajustes.CAMION_COLUMNAS * 2.0 - 1.0) * _mitad_camion(y)


func _centro_casilla(c: Vector2i, tam: Vector2i) -> Vector2:
	var y := _y_de_fila(c.y + tam.y / 2.0)
	return Vector2(_x_de_columna(c.x + tam.x / 2.0, y), y)


## Dentro del camión las cosas se ven más pequeñas cuanto más al fondo.
func escala_en(p: Vector2) -> float:
	if p.y > CAMION_FILAS_Y[5] or absf(p.x - CAMION_X) > CAMION_MITAD_PUERTA:
		return 1.0
	return minf(1.0, _mitad_camion(p.y) / 84.0)


func _cerca_camion(p: Vector2) -> bool:
	return p.y < 345 and absf(p.x - CAMION_X) < 140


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
	elif not d.is_empty() and (d.zona >= 0 or not d.pila.is_empty()):
		var r := Rect2(d.sitio - HUECO_SUELO / 2, HUECO_SUELO)
		_casilla.polygon = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	else:
		return
	_casilla.visible = true
	if avisa or d.is_empty():
		_casilla.color = Color(Ui.ROJO if mal else Ui.VERDE, 0.45)
	else:
		_casilla.color = Color(Ui.AMARILLO, 0.35)  # ya no dice si se cae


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
	texto += "\nSi se te caen %d veces, ¡despedido!" % Ajustes.MAX_CAIDAS
	return [titulo, texto]


func _que_toca() -> Array:
	var llevado := traspaleta.palet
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
	var delante := palet_en(traspaleta.punto_horquilla())
	if delante and not _colocado(delante):
		return [_con_horquilla("PARA COGERLO"), Vector2.ZERO]
	var p := siguiente_palet()
	if p == null:
		return ["", Vector2.ZERO]
	return ["SACA UN PALET DEL CAMIÓN" if p.casilla.x >= 0 else "VE HASTA UN PALET",
		p.position - Vector2(0, (p.apoyo + p.alto_para_apilar()) * p.scale.y + 40)]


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
		_panel = Ui.cuadro(_interfaz, "PEDIDO %d ENTREGADO" % pedido, c.filas, [["CONTINUAR", _ver_cobro.bind(c)]], c.estrellas, false)
		return
	Sonido.sonar("claxon")
	var carga := palets.map(func(p: Palet) -> Array: return [String(p.tipo.id), p.casilla.x, p.casilla.y, p.piso])
	var c := Partida.acabar_carga(carga, apilados(), cajas_rotas, tiempo, tiempo_total)
	await get_tree().create_timer(1.6).timeout
	if pedido == 1:
		var d := Dialogo.new(LINEA_FINAL)
		_interfaz.add_child(d)
		await d.terminado
		d.queue_free()
	_ensenar_cobro("¡CAMIÓN CARGADO!", c, [["A LA CARRETERA", _seguir]])


func _ver_cobro(c: Dictionary) -> void:
	_panel.queue_free()
	_ensenar_cobro("COBRO", c, [["SIGUIENTE PEDIDO", _seguir], ["TIENDA", _a_la_tienda], ["MENÚ", _ir_al_menu]])


func _seguir() -> void:
	Partida.continuar(get_tree())


func _a_la_tienda() -> void:
	Partida.a_la_tienda = true
	get_tree().change_scene_to_file("res://escenas/tienda.tscn")
