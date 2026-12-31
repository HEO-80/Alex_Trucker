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
const TROZO := 700.0  ## Px de lado de cada trozo del bosque
const TRONCO := Vector2(14, 8)  ## Lo que ocupa un tronco a cada lado
const RATON_CERCA := 30.0  ## Px del cursor al camión: más cerca no se sabe hacia dónde
const CERCA := 190.0  ## Px hasta la ruta: más lejos, va campo a través
const MITAD_CARRIL := 44.0  ## De la mitad del carril a la línea del centro
const CARRIL := 88.0  ## Del centro de un carril al de al lado
const DA_LA_VUELTA := 2.2  ## Radianes: si lo que hay que girar pasa de esto, va al revés
const CAJAS := ["caja_suelta", "caja_abierta", "caja_rota", "caja_suelta", "caja_rota", "caja_abierta", "caja_suelta", "caja_rota"]

var nevada := false  ## Carretera helada
var estado := Estado.CONDUCIENDO
var camion: CamionReparto
var carretera: Carretera
var coches: Array[Coche] = []
var recorrido := 0.0

var _ida: Curve2D
var _conos: Array[Sprite2D] = []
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
const PEDALES: Array[String] = ["acelerar", "frenar"]
var _palanca := Palanca.new()
var _raton := false  # mantiene pulsado el botón izquierdo
var _cursor := Vector2.ZERO
var _apunta := true  # va hacia donde se pulsa. Si no, con volante
var _btn_pausa: Button
var _motor: AudioStreamPlayer
var _pitido: AudioStreamPlayer
var _chirrido := false
var _frenando := false
var _desvio := 0.0  # px hasta la ruta
var _lateral := 0.0  # px a la izquierda del centro de su carril
var _muros: Array[Vector2] = []  # lo que corta la carretera
var _solidos: Array[Rect2] = []  # edificios y vallas: lo que ocupan en el suelo
var _trozos := {}  # celda -> sus plantas
var _troncos := {}  # celda -> dónde hay un tronco
var _tapon := 0.0  # segundos detrás de un coche lento
var _perdido := 0.0  # segundos sin avanzar por la ruta
var _mejor := 0.0  # hasta dónde ha llegado


func _ready() -> void:
	_preparar()
	Sonido.tocar("carretera")
	carretera = Carretera.new()
	carretera.nevada = nevada
	add_child(carretera)
	_poner_tierra()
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
			_poner_cono(p)

	if _con_plantas():
		_plantar()
	_camara.zoom = Vector2.ONE * ZOOM
	_camara.position = _punto_camara()
	add_child(_camara)
	_montar_interfaz()
	_motor = Sonido.bucle(self, "motor_camion")
	_pitido = Sonido.bucle(self, "marcha_atras")
	Sonido.sonar("arranque")
	if Ayuda.toca(_clave_ayuda()):
		_ver_controles("EMPEZAR")
	elif Ayuda.automatica and _apunta and not Guardado.leer("conducir_explicado"):
		Guardado.escribir("conducir_explicado", true)
		_cartel("CONDUCIR", _como_se_conduce())


## Mapa, salida y llegada. En el primer trayecto son fijos.
func _preparar() -> void:
	pass


## Por dónde van los coches.
func _ruta_trafico() -> Array[Vector2i]:
	return mapa.ruta_completa()


## Antes de mover el camión. Aquí viaje.gd mira por dónde ha tirado y cambia de camino.
func _elegir_camino() -> void:
	pass


func _trafico(_largo: float, vuelta: bool) -> Array:
	return Ajustes.TRAFICO_VUELTA if vuelta else Ajustes.TRAFICO_IDA


func _clave_ayuda() -> String:
	return "trayecto"


## Un choque con un coche. `fuerza`: px/s entre los dos. En el primer trayecto no pasa nada.
func _golpe(_fuerza: float) -> void:
	pass


## El camión ha embestido a la patrulla.
func embestida(_fuerza: float) -> void:
	pass


func cerca_del_final() -> bool:
	return false


## El accidente espera a que no haya coches en pantalla.
func _ha_llegado() -> bool:
	return recorrido >= _s_accidente and _desvio < CERCA and (_sin_trafico() or recorrido > _s_accidente + 1500)


func _final() -> void:
	_accidente()


func _objetivo() -> Array[String]:
	return ["PRIMER TRAYECTO", "OBJETIVO: lleva el pedido.\nSigue la flecha del suelo."]


func _poner_coche(c: Coche) -> void:
	c.numero = coches.size()
	coches.append(c)
	_mundo.add_child(c)


## Los tramos de tierra, antes de montar la carretera. El primer trayecto no tiene.
func _poner_tierra() -> void:
	pass


## El bosque: árboles y matorrales a los dos lados, hasta donde alcanza la vista, con claros. Los
## troncos paran al camión. Van en trozos, y solo están a la vista los de alrededor.
func _plantar() -> void:
	var semilla := _semilla_plantas()
	var d := Pedido._dado(semilla, 15)
	var ruido := FastNoiseLite.new()
	ruido.seed = semilla
	ruido.frequency = 1.0 / 1300.0
	var paso := Ajustes.HUECO_ARBOLES
	var sitios := {}
	for s in range(maxi(0, int(recorrido) - 1200), int(_ida.get_baked_length()), 400):
		var c := Vector2i(_ida.sample_baked(s) / paso)
		var r := ceili(Ajustes.BOSQUE_ANCHO / paso)
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				sitios[c + Vector2i(x, y)] = true
	for c: Vector2i in sitios:
		var p := (Vector2(c) + Vector2(d.randf_range(-0.36, 0.36), d.randf_range(-0.36, 0.36))) * paso
		var toca := d.randf()
		var cual_arbol := d.randi() % 10
		var cual_mata := d.randi() % 4
		var es_arbol := d.randf() < 0.68
		var espejo := d.randf() < 0.5
		var espeso := ruido.get_noise_2dv(p) > -0.16
		if toca > (0.92 if espeso else Ajustes.BOSQUE_CLAROS):
			continue
		# Donde un árbol taparía la carretera, una mata
		var arbol := es_arbol and _vale_para_planta(p, 170.0)
		if not arbol and not _vale_para_planta(p, 70.0) or _cerca_de_muro(p):
			continue
		var i := _imagen(["arbol_encina", "arbol_encina", "arbol_encina", "arbol_pino", "arbol_pino", "arbol_pino", "arbol_pino", "arbol_olivo", "arbol_olivo", "arbol_cipres"][cual_arbol] if arbol
			else ["mata_grande", "mata_flores", "mata_seto", "mata_seca"][cual_mata], p, 0.96)
		i.flip_h = espejo
		_trozo_de(p).add_child(i)
		if arbol:
			_troncos.get_or_add(_celda(p), []).append(p)
	_ver_trozos()


static func _celda(p: Vector2) -> Vector2i:
	return Vector2i((p / TROZO).floor())


func _trozo_de(p: Vector2) -> Node2D:
	var c := _celda(p)
	if not _trozos.has(c):
		var n := Node2D.new()
		n.y_sort_enabled = true
		_mundo.add_child(n)
		_trozos[c] = n
	return _trozos[c]


## Los que se ven desde la cámara, con lo que suben los dibujos.
func _ver_trozos() -> void:
	var medio := get_viewport_rect().size / 2 / _camara.zoom + Vector2(200, 260)
	var ve := Rect2(_camara.position - medio, medio * 2)
	for c: Vector2i in _trozos:
		_trozos[c].visible = ve.intersects(Rect2(Vector2(c) * TROZO, Vector2.ONE * TROZO))


## Alrededor de un piquete hay que poder rodear por el campo.
func _cerca_de_muro(p: Vector2) -> bool:
	return _muros.any(func(m: Vector2) -> bool: return m.distance_to(p) < 750)


func _con_plantas() -> bool:
	return true


func _semilla_plantas() -> int:
	return 1


## En la hierba, sin tapar la carretera ni la llegada. `alto`: lo que sube el dibujo.
func _vale_para_planta(p: Vector2, alto: float) -> bool:
	for q in [Vector2(-110, 30), Vector2(110, 30), Vector2(-110, -alto), Vector2(110, -alto), Vector2(0, -alto / 2), Vector2(0, 30)]:
		if carretera.suelo_en(p + q) != Carretera.Suelo.FUERA:
			return false
	return Carretera.centro(llegada).distance_to(p) > 420


## Algo que para el camión: su centro en el suelo y lo que ocupa a cada lado.
func solido(centro: Vector2, medio: Vector2) -> void:
	_solidos.append(Rect2(centro - medio, medio * 2))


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
	_elegir_camino()
	_medir_desvio()
	var antes := camion.position
	var rumbo_antes := camion.rumbo
	var gas: bool
	if _apunta:
		var hacia := apuntado()
		var freno := frena()
		gas = acelera()
		_frenando = freno and camion.vel > 0
		camion.apuntar(hacia, freno, delta, gas)
	else:
		var m := mandos()
		gas = m[0]
		_frenando = m[1] or (m[2] and camion.vel > 0)
		camion.conducir(m[0], m[1], m[2], m[3], delta)
	_chocar(antes, rumbo_antes)
	recorrido = _ida.get_closest_offset(camion.position)
	_camara.position = _camara.position.lerp(_punto_camara(), 1.0 - exp(-3.0 * delta))
	_ver_trozos()
	_avisar(gas, delta)
	_poner_flecha()
	if _ha_llegado():
		_final()


## Hacia qué lado de la pantalla se pulsa. Cero: hacia ninguno. La palanca de la pantalla solo
## dirige: da igual cuánto se empuje.
func apuntado() -> Vector2:
	var v := _sin_dedo()
	return v if v != Vector2.ZERO else _palanca.hacia().normalized()


## Con teclas, ratón o mando, apuntar ya acelera. Con el dedo, hay que pisar el botón.
func acelera() -> bool:
	return _botones.acelerar.pulsado or _sin_dedo() != Vector2.ZERO


## Lo que se apunta con teclas, ratón o mando.
func _sin_dedo() -> Vector2:
	var v := Vector2(Input.get_action_raw_strength("derecha") - Input.get_action_raw_strength("izquierda"),
		Input.get_action_raw_strength("abajo") - Input.get_action_raw_strength("arriba"))
	if v != Vector2.ZERO and Palanca.sin_holgura(v) != Vector2.ZERO:
		return Palanca.sin_holgura(v)
	_raton = _raton and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if _raton:
		var va := _cursor - camion.get_global_transform_with_canvas().origin
		return va.normalized() if va.length() > RATON_CERCA else Vector2.ZERO
	return Vector2.ZERO


## El freno, que con el camión parado es la marcha atrás.
func frena() -> bool:
	return Input.is_action_pressed("horquilla") or Input.is_action_pressed("atras") or _botones.frenar.pulsado or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)


## Con volante. Lo que se pulsa: gas, freno, freno y marcha atrás, y volante de -1 a 1. Izquierda y
## derecha son siempre las del camión.
func mandos() -> Array:
	var giro := _fuerza("derecha") - _fuerza("izquierda")
	giro = clampf(giro + float(_botones.derecha.pulsado) - float(_botones.izquierda.pulsado), -1, 1)
	var gas: bool = _fuerza("arriba") > 0.3 or Input.is_action_pressed("acelerar") or _botones.acelerar.pulsado
	var atras: bool = _fuerza("abajo") > 0.3 or Input.is_action_pressed("atras") or _botones.frenar.pulsado
	return [gas, Input.is_action_pressed("horquilla"), atras, giro]


## La palanca, sin la holgura del centro. Una tecla es todo o nada.
func _fuerza(accion: String) -> float:
	return clampf((Input.get_action_raw_strength(accion) - 0.15) / 0.75, 0, 1)


func _medir_desvio() -> void:
	var d := camion.position - _ida.sample_baked(recorrido)
	_desvio = d.length()
	_lateral = d.dot(_izquierda(recorrido))


## La oveja se cruza cuando no hay ningún coche en pantalla.
func _sin_trafico() -> bool:
	return coches.all(func(c: Coche) -> bool: return c.position.distance_to(camion.position) > 800)


func _izquierda(s: float) -> Vector2:
	return Vector2.from_angle(_direccion(s) - PI / 2)


## Si va por el carril de al lado.
func _adelanta() -> bool:
	return _lateral > MITAD_CARRIL and _lateral < 170


## El coche lento que lleva delante en su carril.
func _coche_delante() -> bool:
	return not _adelanta() and coches.any(func(c: Coche) -> bool:
		if not c.ida or c.position.distance_to(camion.position) > 300:
			return false
		var s := _ida.get_closest_offset(c.position)
		return s > recorrido and s - recorrido < 260 and c.position.distance_to(_ida.sample_baked(s)) < 60)


func _direccion(s: float) -> float:
	return (_ida.sample_baked(s + 20) - _ida.sample_baked(s - 20)).angle()


## Hacia qué lado queda ese ángulo: de la pantalla si se apunta, o del camión con volante.
func _lado_de(a: float) -> String:
	if _apunta:
		return ["derecha", "abajo", "izquierda", "arriba"][posmod(roundi(a / (PI / 2)), 4)]
	return "derecha" if angle_difference(camion.rumbo, a) > 0 else "izquierda"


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


## Vale mientras no cruce la línea del centro. Por el arcén no estorba a nadie.
func en_su_carril() -> bool:
	return _lateral < MITAD_CARRIL


## Acaba de recibir un golpe: los coches lo atraviesan.
func _ha_dado(_c: Coche) -> void:
	pass


func _inmune() -> bool:
	return false


func _chocar(antes: Vector2, rumbo_antes: float) -> void:
	_tirar_conos()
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
						_rebotar(antes, rumbo_antes, b)
					if fuerza > 60:
						_golpe(fuerza)
						_ha_dado(c)
					return
	for muro in _muros:
		for a in camion.circulos():
			if a.distance_to(muro) < CamionReparto.RADIO + 40:
				_rebotar(antes, rumbo_antes, muro)
				return
	for r in _solidos + _troncos_cerca():
		for a in camion.circulos():
			var cerca := a.clamp(r.position, r.end)
			if a.distance_to(cerca) < CamionReparto.RADIO:
				_rebotar(antes, rumbo_antes, cerca if a != cerca else r.get_center())
				return


func _troncos_cerca() -> Array[Rect2]:
	var lista: Array[Rect2] = []
	var c := _celda(camion.position)
	for y in range(-1, 2):
		for x in range(-1, 2):
			for p: Vector2 in _troncos.get(c + Vector2i(x, y), []):
				if p.distance_to(camion.position) < 250:
					lista.append(Rect2(p - TRONCO, TRONCO * 2))
	return lista


func _poner_cono(p: Vector2) -> void:
	var c := _imagen("cono", p, 0.85)
	_conos.append(c)
	_mundo.add_child(c)


## Los conos no paran a nadie: salen volando.
func _tirar_conos() -> void:
	for c: Sprite2D in _conos.duplicate():
		if c.position.distance_squared_to(camion.position) > 14400:
			continue
		for a in camion.circulos():
			if a.distance_to(c.position) < CamionReparto.RADIO + 8:
				_conos.erase(c)
				Sonido.sonar("palet_suelto", -8)
				var va := (c.position - camion.position).normalized() * 90 + Vector2.from_angle(camion.rumbo) * camion.vel * 0.4
				var t := c.create_tween().set_parallel()
				t.tween_property(c, "position", c.position + va, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				t.tween_property(c, "rotation", PI / 2 * (1 if va.x > 0 else -1), 0.3)
				break


## Vuelve atrás y se separa del obstáculo, para no quedarse enganchado. El morro se queda
## como estaba: girar contra una pared no la atraviesa.
func _rebotar(antes: Vector2, rumbo_antes: float, obstaculo: Vector2) -> void:
	camion.position = antes + (antes - obstaculo).normalized() * 3
	camion.rumbo = rumbo_antes
	camion.vel = -camion.vel * 0.25
	camion.dibujar()


func _avisar(gas: bool, delta: float) -> void:
	var aviso := ""
	# Lo que hay que girar para ir hacia donde sigue la carretera
	var hacia := (_ida.sample_baked(recorrido + (260 if _desvio < CERCA else 60)) - camion.position).angle()
	var falta := absf(angle_difference(camion.rumbo, hacia))
	var lado := _lado_de(hacia)
	_tapon = _tapon + delta if _coche_delante() else 0.0
	if recorrido > _mejor + 8 or recorrido < _mejor - 500:
		_mejor = recorrido
		_perdido = 0.0
	else:
		_perdido += delta
	if not _aviso_dado.acelera:
		aviso = "acelera"
		_aviso_dado.acelera = gas and camion.vel > 110
		lado = _lado_de(_direccion(recorrido + 60))
	elif not _aviso_dado.frena and recorrido > _s_curva - 720:
		aviso = "frena"
		_aviso_dado.frena = _frenando or recorrido > _s_curva - 330
	elif not _aviso_dado.gira and recorrido > _s_curva - 330:
		aviso = "gira"
		lado = _lado_de(_direccion(_s_curva + 400))
		_aviso_dado.gira = recorrido > _s_curva + 250
	elif _perdido > 2.5:
		aviso = "vuelta" if falta > DA_LA_VUELTA else ("sigue" if falta < 0.35 else "gira")
	elif _tapon > 0.8:
		aviso = "adelanta"
	_aviso.visible = aviso != ""
	match aviso:
		"acelera":
			_txt_aviso.text = "PULSA " + _hacia(lado) if _apunta and not Ui.tactil else "MANTÉN PULSADO: " + _pedal("acelerar")
		"frena":
			_txt_aviso.text = "VIENE UNA CURVA. FRENA: " + _pedal("freno" if _apunta and not Ui.tactil else "atras")
		"gira":
			_txt_aviso.text = ("LA CARRETERA ESTÁ %s" if _desvio > CERCA else "VE %s" if _apunta else "GIRA %s") % _hacia(lado)
		"vuelta":
			_txt_aviso.text = "VAS AL REVÉS: " + ("VE " + _hacia(lado) if _apunta else "DA LA VUELTA")
		"sigue":
			_txt_aviso.text = "SIGUE RECTO"
		"adelanta":
			_txt_aviso.text = "ADELANTA: VE UN POCO " + _hacia(_lado_de(_izquierda(recorrido).angle())) if _apunta else "ADELANTA POR LA IZQUIERDA"
	# Se ilumina el botón que toca
	for b: String in ["izquierda", "derecha"]:
		_botones[b].pintar(b == lado and aviso in ["gira", "vuelta"])
	_botones.acelerar.pintar(aviso in ["acelera", "sigue"])
	_botones.frenar.pintar(aviso == "frena")
	_palanca.pintar(aviso in ["sigue", "gira", "vuelta"])


## "A LA DERECHA", o "HACIA ARRIBA" si se apunta.
func _hacia(lado: String) -> String:
	return ("HACIA LA " if lado in ["izquierda", "derecha"] else "HACIA ") + lado.to_upper() if _apunta else "A LA " + lado.to_upper()


## Cómo se llama el pedal en lo que se esté usando.
func _pedal(cual: String) -> String:
	return {"acelerar": "ACELERAR", "atras": "MANTÉN FRENAR"}[cual] if Ui.tactil else Mando.tecla(cual)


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
	_soltar_mandos()
	for b: BotonTactil in _botones.values():
		b.visible = false
	_palanca.visible = false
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
	# Con un pulgar, la palanca o, con volante, las flechas. Con el otro, los pedales
	_palanca.poner_en(_interfaz)
	for b: Array in [["izquierda", "izquierda", 0.0, Vector2(12, -150)], ["derecha", "derecha", 0.0, Vector2(156, -150)],
			["frenar", "icono_frenar", 1.0, Vector2(-306, -146)], ["acelerar", "icono_acelerar", 1.0, Vector2(-152, -170)]]:
		_botones[b[0]] = BotonTactil.crear(b[1], Vector2(134, 134))
		_botones[b[0]].poner_en(_interfaz, b[2], b[3])
	_botones.frenar.letrero("FRENAR")
	_botones.acelerar.letrero("ACELERAR")
	_poner_mandos()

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
	Mando.al_cambiar(_interfaz, _poner_mandos)


## Los botones del modo de conducir elegido en Opciones. Se puede cambiar en la pausa.
func _poner_mandos() -> void:
	_apunta = Ayuda.apunta()
	# Solo en pantallas táctiles: con teclado, ratón o mando no pintan nada
	_palanca.visible = _apunta and Ui.tactil
	for b: String in _botones:
		_botones[b].visible = Ui.tactil and (not _apunta or b in PEDALES)


func _soltar_mandos() -> void:
	_raton = false
	_palanca.soltar()
	for b: BotonTactil in _botones.values():
		b.soltar()


## Dónde está el cursor. Los toques también llegan como ratón: esos no cuentan.
func _input(evento: InputEvent) -> void:
	if evento is InputEventMouse and evento.device != InputEvent.DEVICE_ID_EMULATION:
		_cursor = evento.position


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.device != InputEvent.DEVICE_ID_EMULATION and evento.button_index == MOUSE_BUTTON_LEFT and evento.pressed:
		# Encima de un botón de la pantalla, el ratón hace de dedo
		_raton = _apunta and not _interfaz.find_children("*", "", true, false).any(func(c: Node) -> bool:
			return (c is BotonTactil or c is Palanca) and c.is_visible_in_tree() and c.get_global_rect().has_point(evento.position))
	if evento.is_action_pressed("pausa"):
		_pausar()


func _pausar() -> void:
	if estado == Estado.CONDUCIENDO:
		estado = Estado.PAUSA
		_soltar_mandos()
		_cuadro = _cuadro_pausa()
	elif estado == Estado.PAUSA:
		estado = Estado.CONDUCIENDO
		_cuadro.queue_free()
		_poner_mandos()
		if _apunta and Ayuda.automatica and not Guardado.leer("conducir_explicado"):
			Guardado.escribir("conducir_explicado", true)
			_cartel("CONDUCIR", _como_se_conduce())


## Lo que cambia según se juegue con el dedo o no.
func _como_se_conduce() -> String:
	return "La palanca dice hacia dónde vas.\nPara avanzar, mantén ACELERAR." if Ui.tactil else "Pulsa hacia donde quieres ir."


## Una explicación con el juego parado.
func _cartel(titulo: String, contenido: String) -> void:
	estado = Estado.PAUSA
	_soltar_mandos()
	_cuadro = Ui.cuadro(_interfaz, titulo, [], [["CONTINUAR", _pausar]], -1, false)
	Ui.poner_mensaje(_cuadro, contenido)


func _cuadro_pausa() -> Control:
	return Pausa.cuadro(self, _interfaz, _pausar, [["SALTAR", _al_almacen]], true, true)


func _al_menu() -> void:
	get_tree().change_scene_to_file("res://escenas/menu.tscn")


func _ver_controles(texto_boton := "CONTINUAR") -> void:
	estado = Estado.PAUSA
	if is_instance_valid(_cuadro):
		_cuadro.queue_free()
	_cuadro = Ayuda.mostrar(_interfaz, _objetivo()[0], _objetivo()[1],
		Ayuda.controles_trayecto, texto_boton, _pausar)


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_PAUSED and estado == Estado.CONDUCIENDO:
		_pausar()
