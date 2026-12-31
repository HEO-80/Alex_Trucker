extends Control
## Curling de neveras: así se descarga el último pedido en el Reino de Hielo. Se apunta,
## se elige la fuerza y la nevera resbala hasta las dianas. Las que ya están se empujan.
## El suelo va en largos de nave: x de -0.5 a 0.5 y z de 0 (Alex) a 1 (el fondo).

enum { APUNTA, CORRE, FIN, PAUSA }

const RADIO := 0.05
const MITAD := 0.45  ## Hasta las paredes
## Dianas: [x, z, radio, puntos, imagen]. Las de más puntos, más lejos o más pequeñas
const DIANAS := [[0.0, 0.52, 0.17, 20, "diana"], [-0.27, 0.78, 0.13, 30, "diana"], [0.29, 0.86, 0.075, 50, "diana_dorada"]]
const SALIDA := Vector2(0, 0.03)

var estado := APUNTA
var pedido := 1
var corto := false  ## Las del minijuego de entre dos pedidos: al acabar no se cobra, sigue el pedido
var angulo := 0.0
var fuerza := 0.0  ## La barra, de 0 a 1
var quedan := 0
var neveras: Array = []  ## {pos, vel, dibujo, rota}
var _panel: Control

var _antes := APUNTA
var _reloj := 0.0
var _rotas: Array[bool] = []
var _suelo := Node2D.new()
var _mundo := Node2D.new()
var _interfaz := Control.new()
var _flecha := Sprite2D.new()
var _barra := TextureRect.new()
var _relleno := ColorRect.new()
var _botones := {}
var _c_puntos: Contador
var _c_quedan: Contador
var _pista: Label
var _caja_pista: Control
var _btn_pausa: Button
var _cobro: Cobro


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	pedido = int(Guardado.leer("pedido"))
	Sonido.tocar("almacen")
	corto = Cortos.lanzando()
	if corto:
		_rotas.assign(Guardado.leer("corto").neveras.map(func(r: float) -> bool: return r > 0))
	else:
		_rotas.assign(Guardado.leer("carga").map(func(c: Array) -> bool: return int(c[5]) > 0))
	quedan = _rotas.size()
	var fondo := TextureRect.new()
	fondo.texture = load("res://assets/fondos/nave_hielo.png")
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fondo.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_suelo)
	_mundo.y_sort_enabled = true
	add_child(_mundo)
	resized.connect(_centrar)
	_centrar()
	for d: Array in DIANAS:
		var s := Sprite2D.new()
		s.texture = load("res://assets/sprites/%s.png" % d[4])
		s.position = en_pantalla(Vector2(d[0], d[1]))
		var ancho: float = en_pantalla(Vector2(d[0] + d[2], d[1])).x - en_pantalla(Vector2(d[0] - d[2], d[1])).x
		var alto: float = en_pantalla(Vector2(d[0], d[1] - d[2])).y - en_pantalla(Vector2(d[0], d[1] + d[2])).y
		s.scale = Vector2(ancho, alto) / s.texture.get_size()
		_suelo.add_child(s)
		var t := Ui.texto(str(d[3]), 30, Ui.AMARILLO, 10)
		t.size.x = 100
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.position = s.position + Vector2(-50, alto / 2 - 12)
		_suelo.add_child(t)
	_flecha.texture = load("res://assets/sprites/flecha_ruta.png")
	_suelo.add_child(_flecha)
	_montar_interfaz()
	_cobro = Cobro.new(self, _interfaz)
	if quedan == 0:
		_acabar()
		return
	_siguiente()
	if Ayuda.toca("curling%d" % pedido):
		_ver_controles("EMPEZAR")


func _centrar() -> void:
	for n: Node2D in [_suelo, _mundo]:
		n.position = Vector2(size.x / 2 - 640, size.y - 720)


## Del suelo a la pantalla, con la nave en perspectiva.
static func en_pantalla(p: Vector2) -> Vector2:
	var e := escala_en(p.y)
	return Vector2(640 + p.x * 1240 * e, lerpf(236, 690, (e - 0.5) / 0.5))


static func escala_en(z: float) -> float:
	return 1.0 / (1.0 + z)


func _montar_interfaz() -> void:
	_interfaz.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_interfaz)
	Ui.ajustar_a_zona_segura(_interfaz)
	_c_puntos = Contador.new("diana", 190)
	_interfaz.add_child(_c_puntos)
	_c_puntos.position = Vector2(4, 4)
	_c_quedan = Contador.new("nevera", 150)
	_interfaz.add_child(_c_quedan)
	_c_quedan.position = Vector2(4, 66)
	_caja_pista = Ui.panel()
	_pista = Ui.texto("", 28, Ui.AMARILLO)
	_caja_pista.add_child(_pista)
	_interfaz.add_child(_caja_pista)
	_caja_pista.set_anchors_preset(PRESET_CENTER_TOP)
	_caja_pista.grow_horizontal = GROW_DIRECTION_BOTH
	_caja_pista.offset_left = 0
	_caja_pista.offset_right = 0
	_caja_pista.offset_top = 8
	for lado: String in ["izquierda", "derecha"]:
		var b := BotonTactil.crear(lado, Vector2(130, 130))
		b.poner_en(_interfaz, 0.0, Vector2(12 if lado == "izquierda" else 154, -142))
		_botones[lado] = b
	var lanza := BotonTactil.crear("nevera", Vector2(190, 130))
	lanza.poner_en(_interfaz, 1.0, Vector2(-202, -142))
	lanza.letrero("LANZAR", "horquilla")
	lanza.tocado.connect(lanzar)
	_botones.lanzar = lanza
	# La barra de fuerza, encima del botón
	_barra.texture = load("res://assets/sprites/barra_vacia.png")
	_barra.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_barra.mouse_filter = MOUSE_FILTER_IGNORE
	_interfaz.add_child(_barra)
	_barra.set_anchors_preset(PRESET_BOTTOM_RIGHT)
	_barra.offset_left = -332
	_barra.offset_right = -12
	_barra.offset_top = -196
	_barra.offset_bottom = -152
	_relleno.mouse_filter = MOUSE_FILTER_IGNORE
	_relleno.position = Vector2(16, 13)
	_barra.add_child(_relleno)
	_btn_pausa = Ui.boton_icono("icono_pausa")
	_btn_pausa.focus_mode = FOCUS_NONE
	_btn_pausa.pressed.connect(_pausar)
	_interfaz.add_child(_btn_pausa)
	_btn_pausa.set_anchors_preset(PRESET_TOP_RIGHT)
	_btn_pausa.offset_left = -112
	_btn_pausa.offset_right = -16
	_btn_pausa.offset_top = 16
	_btn_pausa.offset_bottom = 112


# --- Lanzar ------------------------------------------------------------------

## La siguiente nevera, en la salida.
func _siguiente() -> void:
	estado = APUNTA
	_reloj = 0.0
	var rota: bool = _rotas[_rotas.size() - quedan]
	var s := Sprite2D.new()
	s.texture = load("res://assets/sprites/%s.png" % ("nevera_rota" if rota else "nevera"))
	s.offset.y = -s.texture.get_height() * 0.42
	_mundo.add_child(s)
	neveras.append({"pos": SALIDA, "vel": Vector2.ZERO, "dibujo": s, "rota": rota})
	_dibujar()


func lanzar() -> void:
	if estado != APUNTA:
		return
	estado = CORRE
	quedan -= 1
	neveras[-1].vel = Vector2(sin(angulo), cos(angulo)) * Ajustes.CURLING_FUERZA * (0.3 + 0.7 * fuerza)
	Sonido.sonar("frenada", -10)


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausa"):
		_pausar()
	elif evento.is_action_pressed("horquilla") and estado == APUNTA:
		get_viewport().set_input_as_handled()
		lanzar()


func _physics_process(delta: float) -> void:
	if estado == APUNTA:
		_reloj += delta
		fuerza = pingpong(_reloj / Ajustes.CURLING_BARRA[Vueltas.grado(int(Guardado.leer("pedido")))], 1.0)
		var gira := Input.get_axis("izquierda", "derecha") + float(_botones.derecha.pulsado) - float(_botones.izquierda.pulsado)
		angulo = clampf(angulo + gira * 0.7 * delta, -Ajustes.CURLING_APUNTAR, Ajustes.CURLING_APUNTAR)
	elif estado == CORRE:
		mover(delta)
		if neveras.all(func(n: Dictionary) -> bool: return n.vel == Vector2.ZERO):
			if quedan > 0:
				_siguiente()
			else:
				_acabar()
	if estado != PAUSA:
		_dibujar()


## Resbalan, rebotan en las paredes y se empujan unas a otras.
func mover(delta: float) -> void:
	for n: Dictionary in neveras:
		n.pos += n.vel * delta
		n.vel = n.vel.move_toward(Vector2.ZERO, Ajustes.CURLING_ROCE * delta)
		if absf(n.pos.x) > MITAD - RADIO:
			n.pos.x = signf(n.pos.x) * (MITAD - RADIO)
			n.vel.x *= -0.6
			Sonido.sonar("palet_suelto", -8)
		if n.pos.y > 1.0 - RADIO:
			n.pos.y = 1.0 - RADIO
			n.vel.y *= -0.4
			Sonido.sonar("palet_suelto", -8)
	for i in neveras.size():
		for j in range(i + 1, neveras.size()):
			var a: Dictionary = neveras[i]
			var b: Dictionary = neveras[j]
			var d: Vector2 = b.pos - a.pos
			if d.length() >= RADIO * 2 or d == Vector2.ZERO:
				continue
			var e := d.normalized()
			var junta := RADIO * 2 - d.length()
			a.pos -= e * junta / 2
			b.pos += e * junta / 2
			var choque: float = (a.vel - b.vel).dot(e)
			if choque > 0:
				a.vel -= e * choque * 0.9
				b.vel += e * choque * 0.9
				Sonido.sonar("palet_colocado", -4)


## Los de cada nevera: la mejor diana que pisa. Una rota vale la mitad.
func puntos_de(n: Dictionary) -> int:
	var mejor := 0
	for d: Array in DIANAS:
		if n.pos.distance_to(Vector2(d[0], d[1])) < d[2]:
			mejor = maxi(mejor, d[3])
	@warning_ignore("integer_division")
	return mejor / 2 if n.rota else mejor


func puntos() -> int:
	return neveras.reduce(func(t: int, n: Dictionary) -> int: return t + puntos_de(n), 0)


func _dibujar() -> void:
	for n: Dictionary in neveras:
		var s: Sprite2D = n.dibujo
		s.position = en_pantalla(n.pos)
		s.scale = Vector2.ONE * 0.62 * escala_en(n.pos.y) * (127.0 / s.texture.get_width() if not n.rota else 0.8)
	_flecha.visible = estado == APUNTA
	var hacia := SALIDA + Vector2(sin(angulo), cos(angulo)) * 0.17
	_flecha.position = en_pantalla(hacia)
	_flecha.rotation = (en_pantalla(hacia) - en_pantalla(SALIDA)).angle()
	_flecha.scale = Vector2.ONE * 0.8
	_barra.visible = estado == APUNTA
	_relleno.color = Ui.VERDE.lerp(Ui.ROJO, fuerza)
	_relleno.size = Vector2(288 * fuerza, 18)
	_c_puntos.poner(str(puntos()))
	_c_quedan.poner(str(quedan))
	_caja_pista.visible = estado == APUNTA
	_pista.text = "APUNTA CON %s Y LANZA" % ("LA PALANCA" if Mando.activo else "LAS FLECHAS") + ("" if Ui.tactil else " CON " + Mando.tecla("horquilla"))
	for b: BotonTactil in _botones.values():
		b.visible = estado == APUNTA
		b.pintar(false)


# --- Final -------------------------------------------------------------------

func _acabar() -> void:
	estado = FIN
	_dibujar()
	_btn_pausa.visible = false
	var total := puntos()
	var rotas := _rotas.count(true)
	if corto:
		Cortos.ganado = total > 0
	else:
		Partida.apuntar("Curling: %d puntos" % total, roundf(total * Ajustes.CURLING_EUROS * Partida.paga_vuelta()))
	_celebrar(total)
	await get_tree().create_timer(3.2).timeout
	if corto:
		_panel = Ui.cuadro(_interfaz, "NEVERAS EN EL ALMACÉN", [["Puntos", str(total), "diana"]], Cortos.botones(func() -> void: get_tree().reload_current_scene(), Callable(), get_tree()), -1, false)
		return
	var parte := await _cobro.broncas(0)
	var c := Partida.acabar_descarga(_rotas.size(), 0, 0, 0.0, Guardado.leer("pedido_usado"), parte)
	if rotas == 0:
		c.filas.insert(0, ["Ninguna nevera rota", "", "nevera"])
	_cobro.entregado(pedido, c)


## Suena la campana y aplauden los trabajadores.
func _celebrar(total: int) -> void:
	Sonido.sonar("puntos")
	var campana := Ui.imagen("campana", Vector2(120, 130))
	campana.pivot_offset = Vector2(60, 8)
	_interfaz.add_child(campana)
	campana.set_anchors_preset(PRESET_CENTER_TOP)
	campana.offset_left = -60
	campana.offset_right = 60
	campana.offset_top = 20
	var t := create_tween().set_loops(5)
	t.tween_property(campana, "rotation", 0.35, 0.14)
	t.tween_property(campana, "rotation", -0.35, 0.28)
	t.tween_property(campana, "rotation", 0.0, 0.14)
	var gente := Sprite2D.new()
	gente.texture = load("res://assets/sprites/trabajadores.png")
	gente.position = Vector2(250, 470)
	gente.z_index = 2
	_mundo.add_child(gente)
	var salta := gente.create_tween().set_loops(8)
	salta.tween_property(gente, "position:y", 456.0, 0.16)
	salta.tween_property(gente, "position:y", 470.0, 0.16)
	var cifra := Ui.texto("¡%d PUNTOS!" % total, 72, Ui.AMARILLO, 20)
	cifra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interfaz.add_child(cifra)
	cifra.set_anchors_preset(PRESET_TOP_WIDE)
	cifra.offset_left = 0
	cifra.offset_right = 0
	cifra.offset_top = 150


# --- Pausa -------------------------------------------------------------------

func _pausar() -> void:
	if estado == PAUSA:
		_panel.queue_free()
		estado = _antes
	elif estado != FIN:
		_antes = estado
		estado = PAUSA
		_panel = Pausa.cuadro(self, _interfaz, _pausar)


func _ver_controles(texto_boton := "CONTINUAR") -> void:
	if estado != PAUSA:
		_antes = estado
	estado = PAUSA
	if is_instance_valid(_panel):
		_panel.queue_free()
	var filas := func() -> Array: return [[["izquierda", "derecha"], "Apuntar"], [["LANZAR" if Ui.tactil else Mando.tecla("horquilla")], "Lanzar con la fuerza de la barra"]]
	var objetivo := "OBJETIVO: lanza las %d neveras a las dianas.\n" % _rotas.size() + ("" if corto else "Cada punto son %s. " % Ui.euros(Ajustes.CURLING_EUROS)) + "Puedes empujar las que ya están."
	_panel = Ayuda.mostrar(_interfaz, "CURLING DE NEVERAS" if corto else "PEDIDO %d: CURLING DE NEVERAS" % pedido, objetivo, filas, texto_boton, _pausar)
