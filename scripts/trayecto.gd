extends Node2D
## Primer trayecto: conducir, el accidente, la bronca y la deuda.
## Textos de docs/progresion.md.

signal _deuda_vista

# Lo que cambia viaje.gd en _preparar()
var mapa: Recorrido = Ajustes.RECORRIDO_INICIAL
var salida := Ajustes.CASILLA_SALIDA
var llegada := Ajustes.CASILLA_ACCIDENTE  ## Donde acaba el trayecto
var cortes := CORTES

enum Estado { CONDUCIENDO, PAUSA, ESCENA }

const BRONCA := [{"nombre": "JEFE", "cara": "jefe_cara_furioso", "tipo": "grito",
	"texto": "¡Aaah! ¡Si es que eres un inútil! Ahora me vas a pagar todos los desperfectos hasta que recupere lo que he perdido."}]
const ENCARGO := [{"nombre": "JEFE", "cara": "jefe_cara_serio",
	"texto": "Antes de que vuelvas a tocar un volante, necesito que demuestres que sabes cargar el camión sin hacer una torre de Pisa. Toma las llaves de la traspaleta. La carga está en el muelle 3. Y Alex... intenta que la mercancía llegue en una sola pieza, ¿vale?"}]
## Conos que cierran las salidas que no son de la ruta: [casilla, lado, distancia al centro]
const CORTES := [
	[Vector2i(7, 4), Vector2i.UP, 300.0], [Vector2i(7, 4), Vector2i.DOWN, 300.0],
	[Vector2i(10, 4), Vector2i.RIGHT, 400.0], [Vector2i(10, 4), Vector2i.DOWN, 400.0],
]
const ZOOM := 0.85
const CERCA := 190.0  ## Px hasta la ruta: más lejos, el camión va a su aire
const MITAD_CARRIL := 44.0  ## De la mitad del carril a la línea del centro
const CARRIL := 88.0  ## Del centro de un carril al de al lado
const TECLAS := {"arriba": "W", "abajo": "S", "izquierda": "A", "derecha": "D"}
const CAJAS := ["caja_suelta", "caja_abierta", "caja_rota", "caja_suelta", "caja_rota", "caja_abierta", "caja_suelta", "caja_rota"]

var nevada := false  ## Carretera helada
var estado := Estado.CONDUCIENDO
var camion: CamionReparto
var carretera: Carretera
var coches: Array[Coche] = []
var recorrido := 0.0

var _ida: Curve2D
var _conos: Array[Vector2] = []
var _s_curva := 0.0
var _s_accidente := 0.0
var _aviso_dado := {"acelera": false, "frena": false, "gira": false}

var _mundo := Node2D.new()
var _camara := Camera2D.new()
var _flecha := Sprite2D.new()
var _interfaz: Control
var _aviso: PanelContainer
var _txt_aviso: Label
var _cuadro: Control
var _botones := {}
var _btn_pausa: Button
var _motor: AudioStreamPlayer
var _pitido: AudioStreamPlayer
var _chirrido := false
var _frenando := false
var _desvio := 0.0  # px hasta la ruta
var _adelanta := false  # va por el carril contrario
var _libre := 0.0  # segundos con sitio para volver a su carril
var _media_vuelta := false  # aquí atrás es dar la vuelta, no marcha atrás
var _muros: Array[Vector2] = []  # lo que corta la carretera
var _tapon := 0.0  # segundos detrás de un coche lento
var _perdido := 0.0  # segundos sin avanzar por la ruta


func _ready() -> void:
	_preparar()
	Sonido.tocar("carretera")
	carretera = Carretera.new()
	carretera.nevada = nevada
	add_child(carretera)
	carretera.montar(mapa)
	_ida = carretera.trazar(mapa.ruta_completa())
	var casillas := _ruta_trafico()
	var coches_ida := carretera.trazar(casillas)
	var al_reves := casillas.duplicate()
	al_reves.reverse()
	var vuelta := carretera.trazar(al_reves)
	_s_curva = _ida.get_closest_offset(Carretera.centro(Ajustes.CASILLA_PRIMERA_CURVA))
	_s_accidente = _ida.get_closest_offset(Carretera.centro(llegada))

	_flecha.texture = load("res://assets/sprites/flecha_ruta.png")
	_flecha.scale = Palet.MEDIA_ESCALA
	add_child(_flecha)
	_mundo.y_sort_enabled = true
	add_child(_mundo)

	camion = CamionReparto.new()
	camion.carretera = carretera
	camion.hielo = nevada
	recorrido = _ida.get_closest_offset(Carretera.centro(salida))
	camion.position = _ida.sample_baked(recorrido)
	camion.rumbo = _direccion(recorrido)
	_mundo.add_child(camion)
	for c in _trafico(coches_ida.get_baked_length(), false):
		_poner_coche(Coche.crear(c[0], coches_ida, c[1], Ajustes.TRAFICO_VELOCIDAD_IDA))
	for c in _trafico(vuelta.get_baked_length(), true):
		var coche := Coche.crear(c[0], vuelta, c[1], Ajustes.TRAFICO_VELOCIDAD_VUELTA)
		coche.ida = false
		_poner_coche(coche)
	for c in cortes:
		var lado := Vector2(c[1])
		for i in 5:
			var p: Vector2 = Carretera.centro(c[0]) + lado * c[2] + lado.orthogonal() * (i - 2) * 38
			_conos.append(p)
			_mundo.add_child(_imagen("cono", p, 0.85))

	_camara.zoom = Vector2.ONE * ZOOM
	_camara.position = _punto_camara()
	add_child(_camara)
	_montar_interfaz()
	_motor = Sonido.bucle(self, "motor_camion")
	_pitido = Sonido.bucle(self, "marcha_atras")
	Sonido.sonar("arranque")
	if Ayuda.toca(_clave_ayuda()):
		_ver_controles("EMPEZAR")


## Mapa, salida y llegada. En el primer trayecto son fijos.
func _preparar() -> void:
	pass


## Por dónde van los coches.
func _ruta_trafico() -> Array[Vector2i]:
	return mapa.ruta_completa()


## Lo que pide el jugador, antes de mover el camión. Aquí viaje.gd cambia de camino.
func _al_pedir(_pide: Vector2) -> void:
	pass


func _trafico(_largo: float, vuelta: bool) -> Array:
	return Ajustes.TRAFICO_VUELTA if vuelta else Ajustes.TRAFICO_IDA


func _clave_ayuda() -> String:
	return "trayecto"


## Un choque con un coche. `fuerza`: px/s entre los dos. En el primer trayecto no pasa nada.
func _golpe(_fuerza: float) -> void:
	pass


## El accidente espera a que no haya coches en pantalla.
func _ha_llegado() -> bool:
	return recorrido >= _s_accidente and (_sin_trafico() or recorrido > _s_accidente + 1500)


func _final() -> void:
	_accidente()


func _objetivo() -> Array[String]:
	return ["PRIMER TRAYECTO", "OBJETIVO: lleva el pedido.\nSigue la flecha del suelo."]


func _poner_coche(c: Coche) -> void:
	c.numero = coches.size()
	coches.append(c)
	_mundo.add_child(c)


## Imagen apoyada en el suelo: `pie` es la altura del dibujo que toca el punto.
func _imagen(nombre: String, pos: Vector2, pie: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/sprites/%s.png" % nombre)
	s.scale = Palet.MEDIA_ESCALA
	s.position = pos
	s.offset.y = s.texture.get_height() * (0.5 - pie)
	return s


# --- Conducir ----------------------------------------------------------------

## Motor según la velocidad, pitido de marcha atrás y chirrido al frenar fuerte.
func _process(delta: float) -> void:
	var f := absf(camion.vel) / Ajustes.CAMION_VELOCIDAD
	var rueda := estado == Estado.CONDUCIENDO
	_motor.volume_linear = move_toward(_motor.volume_linear, 0.25 + 0.35 * f if rueda else 0.0, delta)
	_motor.pitch_scale = 0.75 + 0.5 * f
	_pitido.volume_linear = 0.3 if rueda and camion.vel < -15 else 0.0
	var frena := rueda and _frenando
	if frena and not _chirrido and camion.vel > 170:
		_chirrido = true
		Sonido.sonar("frenada", -8)
	elif not frena:
		_chirrido = false


func _physics_process(delta: float) -> void:
	if estado == Estado.PAUSA:
		return
	_mover_trafico(delta)
	if estado != Estado.CONDUCIENDO:
		return
	var pide := _lado_pedido()
	_al_pedir(pide)
	var freno: bool = Input.is_action_pressed("horquilla") or _botones.frenar.pulsado
	_desvio = camion.position.distance_to(_ida.sample_baked(recorrido))
	var sigue := pide != Vector2.ZERO and _desvio < CERCA and _es_la_ruta(pide)
	# Campo a través se puede dar la vuelta; en la carretera, atrás es marcha atrás
	var atras := pide != Vector2.ZERO and not sigue and _desvio < CERCA and absf(angle_difference(camion.rumbo, pide.angle())) > 2.3 and not _media_vuelta
	_frenando = freno or atras
	# Pulsando hacia donde va la carretera, el camión toma la curva por su carril
	_elegir_carril(sigue, delta)
	var s := recorrido + 50 + absf(camion.vel) * 0.2
	var punto := _ida.sample_baked(s) + (_izquierda(s) * CARRIL if _adelanta else Vector2.ZERO)
	var objetivo := (punto - camion.position).angle() if sigue else pide.angle()
	var antes := camion.position
	camion.conducir(pide != Vector2.ZERO and not atras, freno, atras, objetivo, delta)
	_chocar(antes)
	recorrido = _ida.get_closest_offset(camion.position)
	_camara.position = _camara.position.lerp(_punto_camara(), 1.0 - exp(-3.0 * delta))
	_avisar(pide, sigue, delta)
	_poner_flecha()
	if _ha_llegado():
		_final()


## La oveja se cruza cuando no hay ningún coche en pantalla.
func _sin_trafico() -> bool:
	return coches.all(func(c: Coche) -> bool: return c.position.distance_to(camion.position) > 800)


## Hacia dónde pulsa el jugador, visto en la pantalla.
func _lado_pedido() -> Vector2:
	var v := Input.get_vector("izquierda", "derecha", "arriba", "abajo")
	for lado: String in Ayuda.GIROS:
		if _botones[lado].pulsado:
			v += Vector2.from_angle(Ayuda.GIROS[lado])
	return Mando.a_ocho(v).snappedf(0.01).limit_length()


## Si ese lado es el de la carretera aquí o en la curva que llega. Con dos flechas a la
## vez el camión va en diagonal, para cambiar de carril.
func _es_la_ruta(pide: Vector2) -> bool:
	if absf(pide.x) > 0.3 and absf(pide.y) > 0.3:
		return false
	for d: float in [-140.0, 0.0, 120.0, 240.0]:
		if absf(angle_difference(pide.angle(), _direccion(recorrido + d))) < Ajustes.CAMION_AYUDA:
			return true
	return false


func _izquierda(s: float) -> Vector2:
	return Vector2.from_angle(_direccion(s) - PI / 2)


## Si el camión ha pasado al carril de al lado, sigue por él hasta tener sitio para volver.
func _elegir_carril(sigue: bool, delta: float) -> void:
	var lateral := (camion.position - _ida.sample_baked(recorrido)).dot(_izquierda(recorrido))
	if not _adelanta:
		# Solo si lo pide: al salirse un poco en una curva, vuelve solo a su carril
		_adelanta = not sigue and _lado_pedido() != Vector2.ZERO and lateral > 46 and lateral < 150
		_libre = 0.0
		return
	var al_lado := coches.any(func(c: Coche) -> bool: return c.ida and c.position.distance_to(camion.position) < 250)
	_libre = _libre + delta if sigue and not al_lado else 0.0
	if _libre > 0.6 or lateral > 170 or lateral < 20:
		_adelanta = false


## El coche lento que lleva delante en su carril.
func _coche_delante() -> bool:
	return not _adelanta and coches.any(func(c: Coche) -> bool:
		if not c.ida or c.position.distance_to(camion.position) > 300:
			return false
		var s := _ida.get_closest_offset(c.position)
		return s > recorrido and s - recorrido < 260 and c.position.distance_to(_ida.sample_baked(s)) < 60)


func _direccion(s: float) -> float:
	return (_ida.sample_baked(s + 20) - _ida.sample_baked(s - 20)).angle()


## La flecha que hay que pulsar para seguir la ruta.
func _lado_de_la_ruta(s: float) -> String:
	return _lado_del_angulo(_direccion(s))


func _lado_del_angulo(a: float) -> String:
	var mejor := "derecha"
	for lado: String in Ayuda.GIROS:
		if absf(angle_difference(a, Ayuda.GIROS[lado])) < absf(angle_difference(a, Ayuda.GIROS[mejor])):
			mejor = lado
	return mejor


func _punto_camara() -> Vector2:
	return camion.position + Vector2.from_angle(camion.rumbo) * (90 + camion.vel * 0.6)


func _poner_flecha() -> void:
	var s := recorrido + 300 + 12 * sin(Time.get_ticks_msec() / 160.0)
	_flecha.position = _ida.sample_baked(s)
	_flecha.rotation = _direccion(s)


func _mover_trafico(delta: float) -> void:
	var final := recorrido > _s_accidente - 2300
	for c: Coche in coches.duplicate():
		var sigue := c.avanzar(_paso_libre(c), delta)
		var lejos := c.position.distance_to(_camara.position) > 1150
		# Cerca del accidente se despeja la carretera: los de delante se alejan
		# y los que no se ven ya no llegan a entrar
		if final and c.ida:
			c.velocidad = Ajustes.CAMION_VELOCIDAD * 1.5
		if not sigue or (final and lejos):
			coches.erase(c)
			c.queue_free()


func _paso_libre(c: Coche) -> bool:
	var obstaculos := PackedVector2Array() if _inmune() else camion.circulos()
	obstaculos.append_array(_cruzando())
	for otro in coches:
		if otro != c and otro.position.distance_to(c.position) < 320:
			obstaculos.append_array(otro.circulos())
	for d: float in [85.0, 125.0, 165.0]:
		var p := c.linea.sample_baked(c.recorrido + d)
		for o in obstaculos:
			if o.distance_to(p) < 46:
				return false
	return true


## Dónde hay alguien cruzando.
func _cruzando() -> PackedVector2Array:
	return PackedVector2Array()


## En las curvas el camión se abre un poco: vale mientras no cruce la línea del centro.
func en_su_carril() -> bool:
	return _desvio < MITAD_CARRIL and not _adelanta


## Acaba de recibir un golpe: los coches lo atraviesan.
func _inmune() -> bool:
	return false


func _chocar(antes: Vector2) -> void:
	for c in coches:
		if _inmune():
			break
		# En las curvas el morro asoma del carril aunque se vaya bien: no cuenta como choque
		var margen := 16.0 if en_su_carril() and not c.ida else 0.0
		for a in camion.circulos():
			for b in c.circulos():
				if a.distance_to(b) < CamionReparto.RADIO + Coche.RADIO - margen:
					var fuerza := (c.rumbo() * c.vel).distance_to(Vector2.from_angle(camion.rumbo) * camion.vel)
					if c.rumbo().dot(camion.position - c.position) < 0:
						# Le damos por detrás: el coche sigue y el camión pierde velocidad
						camion.position = antes
						camion.vel = minf(camion.vel, c.vel * 0.5)
						c.espera = 0
					else:
						if c.atasco <= 0:
							c.espera = 1.2
							c.atasco = 3.0
						c.vel = 0
						_rebotar(antes, b)
					if fuerza > 60:
						_golpe(fuerza)
					return
	for muro in _muros:
		for a in camion.circulos():
			if a.distance_to(muro) < CamionReparto.RADIO + 40:
				_rebotar(antes, muro)
				return
	for cono in _conos:
		for a in camion.circulos():
			if a.distance_to(cono) < CamionReparto.RADIO + 8:
				_rebotar(antes, cono)
				return


## Vuelve atrás y se separa del obstáculo, para no quedarse enganchado.
func _rebotar(antes: Vector2, obstaculo: Vector2) -> void:
	var aparta := antes + (antes - obstaculo).normalized() * 3
	# Si va por el carril contrario, el golpe lo echa hacia el suyo: de frente no hay otra salida
	var izquierda := _izquierda(recorrido)
	var lateral := (antes - _ida.sample_baked(recorrido)).dot(izquierda)
	if absf(lateral) < CERCA:
		aparta -= izquierda * clampf(lateral, -12, 12)
	_adelanta = false
	camion.position = aparta
	camion.vel = -camion.vel * 0.25
	camion.dibujar()


func _avisar(pide: Vector2, sigue: bool, delta: float) -> void:
	var aviso := ""
	var lado := _lado_de_la_ruta(recorrido + 60)
	_tapon = _tapon + delta if _coche_delante() else 0.0
	_perdido = 0.0 if sigue and camion.vel > 25 else _perdido + delta
	if not _aviso_dado.acelera:
		aviso = "acelera"
		_aviso_dado.acelera = sigue and camion.vel > 110
	elif not _aviso_dado.frena and recorrido > _s_curva - 720:
		aviso = "frena"
		_aviso_dado.frena = _frenando or recorrido > _s_curva - 330
	elif not _aviso_dado.gira and recorrido > _s_curva - 330:
		aviso = "gira"
		lado = _lado_de_la_ruta(_s_curva + 400)
		_aviso_dado.gira = recorrido > _s_curva + 250
	elif _perdido > 2.5:
		aviso = "sigue" if _desvio < CERCA else "vuelve"
		if aviso == "vuelve":
			lado = _lado_del_angulo((_ida.sample_baked(recorrido) - camion.position).angle())
	elif _tapon > 0.8:
		aviso = "adelanta"
	_aviso.visible = aviso != ""
	var flecha := "PALANCA " + Mando.hacia(lado) if Mando.activo else "FLECHA " + lado.to_upper()
	var tecla := "" if Ui.tactil or Mando.activo else "  (o %s)" % TECLAS[lado]
	match aviso:
		"acelera":
			_txt_aviso.text = "MANTÉN %sLA %s%s" % ["" if Mando.activo else "PULSADA ", flecha, tecla]
		"frena":
			_txt_aviso.text = "VIENE UNA CURVA. FRENA: " + ("BOTÓN FRENAR" if Ui.tactil else Mando.tecla("horquilla"))
		"gira":
			_txt_aviso.text = "GIRA: %s%s%s" % ["" if Mando.activo else "PULSA LA ", flecha, tecla]
		"sigue":
			_txt_aviso.text = "SIGUE POR AQUÍ: %s%s" % [flecha, tecla]
		"vuelve":
			_txt_aviso.text = "LA CARRETERA ESTÁ POR AQUÍ: %s" % flecha
		"adelanta":
			var otro := _lado_del_angulo(_direccion(recorrido + 60) - PI / 2)
			_txt_aviso.text = ("ADELANTA: PALANCA ENTRE %s Y %s" if Mando.activo else "ADELANTA: FLECHAS %s Y %s A LA VEZ") % [lado.to_upper(), otro.to_upper()]
	# Se ilumina el botón que toca
	for b: String in Ayuda.GIROS:
		_botones[b].pintar(b == lado and aviso in ["acelera", "gira", "sigue", "vuelve"])
	_botones.frenar.pintar(aviso == "frena")


# --- Accidente y deuda -------------------------------------------------------

func _accidente() -> void:
	estado = Estado.ESCENA
	_recoger_mandos()
	var y := _ida.sample_baked(recorrido).y
	var final := Vector2(camion.position.x + 60 + camion.vel * 0.55, y)

	var oveja := _imagen("cruza_oveja", Vector2(final.x + 200, y - 300), 0.95)
	_mundo.add_child(oveja)
	var cruce := create_tween()
	cruce.tween_property(oveja, "position", Vector2(final.x + 225, y + 175), 1.5)
	var salto := create_tween().set_loops(8)
	salto.tween_property(oveja, "offset:y", oveja.offset.y - 26, 0.1)
	salto.tween_property(oveja, "offset:y", oveja.offset.y, 0.1)

	Sonido.sonar("frenazo")
	var frenazo := create_tween().set_parallel()
	frenazo.tween_property(camion, "position", final, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	frenazo.tween_property(camion, "rumbo", 0.0, 0.5)
	frenazo.tween_method(func(_f: float) -> void: camion.dibujar(), 0.0, 1.0, 1.0)
	frenazo.tween_property(_camara, "position", final + Vector2(-70, 0), 1.0)
	await frenazo.finished
	camion.vel = 0
	camion.romper_carga()
	Sonido.sonar("cajas_accidente")
	_esparcir_cajas()
	for i in 8:
		_camara.offset = Vector2(randf_range(-9, 9), randf_range(-9, 9)) * (1 - i / 8.0)
		await get_tree().create_timer(0.04).timeout
	_camara.offset = Vector2.ZERO
	await get_tree().create_timer(1.6).timeout

	await _hablar(BRONCA)
	_poner_deuda()
	await _ensenar_deuda()
	await _hablar(ENCARGO)
	_al_almacen()


func _recoger_mandos() -> void:
	_flecha.visible = false
	for b: BotonTactil in _botones.values():
		b.soltar()
		b.visible = false
	_btn_pausa.visible = false
	_aviso.visible = false


func _esparcir_cajas() -> void:
	var salida := camion.position + Vector2(-95, 0)
	for i in CAJAS.size():
		var c := _imagen(CAJAS[i], salida, 0.85)
		_mundo.add_child(c)
		var destino := salida + Vector2(-90 - i * 46, -78 + (i * 67) % 165)
		var alto := c.offset.y
		var dur := 0.45 + i * 0.05
		var t := create_tween().set_parallel()
		t.tween_property(c, "position", destino, dur)
		t.tween_property(c, "rotation", TAU * (1 if i % 2 else -1), dur)
		var bote := create_tween()
		bote.tween_property(c, "offset:y", alto - 130, dur / 2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		bote.tween_property(c, "offset:y", alto, dur / 2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _hablar(lineas: Array) -> void:
	var d := Dialogo.new(lineas)
	_interfaz.add_child(d)
	await d.terminado
	d.queue_free()


func _ensenar_deuda() -> void:
	_cuadro = Ui.cuadro(_interfaz, "DEUDA", [], [["CONTINUAR", _deuda_vista.emit]])
	var cifra := Contador.new("icono_factura", 340)
	var columna: Control = _cuadro.get_meta("columna")
	columna.add_child(cifra)
	columna.move_child(cifra, 1)
	cifra.color(Ui.ROJO)
	cifra.contar(0, Guardado.leer("deuda"), Ui.euros)
	await _deuda_vista
	_cuadro.queue_free()


## Solo la primera vez: repetir el trayecto no vuelve a sumar la deuda.
func _poner_deuda() -> void:
	if not Guardado.leer("deuda_puesta"):
		Guardado.escribir("deuda_puesta", true, false)
		Guardado.escribir("deuda", float(Ajustes.DEUDA_INICIAL))


func _al_almacen() -> void:
	_poner_deuda()
	Guardado.escribir("fase", "carga")
	Partida.continuar(get_tree())


# --- Interfaz ----------------------------------------------------------------

func _montar_interfaz() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	_interfaz = Control.new()
	_interfaz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_interfaz)
	Ui.ajustar_a_zona_segura(_interfaz)
	# Cruz de flechas a la izquierda y freno a la derecha
	_botones = BotonTactil.cruz(_interfaz)
	_botones.frenar = BotonTactil.crear("icono_frenar", Vector2(130, 130))
	_botones.frenar.poner_en(_interfaz, 1.0, Vector2(-142, -142))
	_botones.frenar.letrero("FRENAR", "" if Ui.tactil else "horquilla")

	_aviso = Ui.panel()
	_aviso.visible = false
	_txt_aviso = Ui.texto("", 32, Ui.AMARILLO)
	_aviso.add_child(_txt_aviso)
	_interfaz.add_child(_aviso)
	_aviso.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_aviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aviso.offset_left = 0
	_aviso.offset_right = 0
	_aviso.offset_top = 20

	_btn_pausa = Ui.boton_icono("icono_pausa")
	_btn_pausa.focus_mode = Control.FOCUS_NONE
	_btn_pausa.pressed.connect(_pausar)
	_interfaz.add_child(_btn_pausa)
	_btn_pausa.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_btn_pausa.offset_left = -112
	_btn_pausa.offset_right = -16
	_btn_pausa.offset_top = 16
	_btn_pausa.offset_bottom = 112


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausa"):
		_pausar()


func _pausar() -> void:
	if estado == Estado.CONDUCIENDO:
		estado = Estado.PAUSA
		for b: BotonTactil in _botones.values():
			b.soltar()
		_cuadro = Ui.cuadro(_interfaz, "PAUSA", [], Probar.al_pausar(_botones_pausa()))
	elif estado == Estado.PAUSA:
		estado = Estado.CONDUCIENDO
		_cuadro.queue_free()


func _botones_pausa() -> Array:
	return [["CONTINUAR", _pausar], ["CONTROLES", _ver_controles], ["SALTAR", _al_almacen], ["MENÚ", _al_menu]]


func _al_menu() -> void:
	get_tree().change_scene_to_file("res://escenas/menu.tscn")


func _ver_controles(texto_boton := "CONTINUAR") -> void:
	estado = Estado.PAUSA
	if is_instance_valid(_cuadro):
		_cuadro.queue_free()
	_cuadro = Ayuda.mostrar(_interfaz, _objetivo()[0], _objetivo()[1],
		Ayuda.controles_trayecto(), texto_boton, _pausar)


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_PAUSED and estado == Estado.CONDUCIENDO:
		_pausar()
