class_name Averia
extends CanvasLayer
## Una avería: se arregla con el puzle de los tubos o se llama al mecánico. Se abre encima
## del almacén o de la carretera, que se quedan parados, o sola, como reto. El tablero y el
## líquido están en tuberias.gd y los valores, en ajustes.gd.

signal acabada

const MECANICO_LLEGA := [{"nombre": "MECÁNICO", "cara": "cara_mecanico", "texto": "Uy, uy, uy... Esto te va a salir caro."}]
const MECANICO_ACABA := {"nombre": "MECÁNICO", "cara": "cara_mecanico", "texto": "Arreglado. Son %d euros. Sin factura no, ¿eh?"}
const MECANICO_SIN_DINERO := {"nombre": "MECÁNICO", "cara": "cara_mecanico_apurado", "texto": "¿Que no tienes? Pues se lo cobro a tu jefe."}

const TIPOS := {
	"hidraulico": {"titulo": "FALLA EL HIDRÁULICO", "pasa": "La horquilla del toro no sube.", "tono": Color("a8540c")},
	"tuberia": {"titulo": "SE HA ROTO LA TUBERÍA", "pasa": "El almacén se está inundando.", "tono": Color("3aa8ff")},
	"motor": {"titulo": "FALLA EL MOTOR", "pasa": "El camión echa humo y hay que parar en el arcén.", "tono": Color("4fd43c")},
	"frio": {"titulo": "FALLA EL FRÍO", "pasa": "El camión ha dejado de enfriar la carga.", "tono": Color("3aa8ff")},
}
const CARTELES := ["Toca las tapas para descubrir los tubos.", "Toca un tubo y luego otro: cambian de sitio. Lleva el líquido al manómetro. GIRAR: hasta %d tubos."]
const CARTELES_TECLAS := ["Muévete con %s y descubre los tubos con %s.", "Elige un tubo y luego otro: cambian de sitio. Lleva el líquido al manómetro. Con %s giras hasta %d."]

var tipo := "motor"
var nivel := 0
var reto := false  ## Suelta, desde el menú: cuenta para el récord y no da ni quita nada
var tubos: Tuberias
var tiempo := 0.0  ## Lo que se lleva
var espera := 0.0  ## Lo que falta para que salga el líquido
var suelto := false
var viene := Callable()  ## Cómo llega el mecánico, si se le ve llegar

var _raiz := Control.new()
var _tablero: Control
var _centro: Control
var _casillas := {}
var _elegida := Vector2i(-1, -1)
var _valvula: Sprite2D
var _manometro: Sprite2D
var _reloj: Contador
var _soltar: Button
var _girar: Button
var _pausa: Button
var _titulo: Label
var _cuadro: Control
var _cartel: Cartel
var _explica := -1  # por qué cartel va. -1: ninguno
var _jugando := false
var _sin_mecanico := false
var _sonido: AudioStreamPlayer


# --- Cuándo hay una ----------------------------------------------------------

## La que toca en este pedido, o nada.
static func toca(pedido: int, _semilla: int) -> String:
	if Probar.averia() != "":
		return Probar.averia()
	if Probar.activa or Pedido.especial(pedido) != "averia":
		return ""
	# La primera vez, la tubería. En las demás vueltas, por turno: el motor, el toro y la tubería
	var cual: String = ["tuberia", "motor", "hidraulico"][Vueltas.vuelta(pedido) % 3]
	return "tuberia" if cual == "hidraulico" and not Partida.tiene("toro") else cual


static func _este(pedido: int, semilla: int) -> Dictionary:
	var a: Dictionary = Guardado.leer("averia")
	return a if a.get("pedido", 0) == pedido and a.get("semilla", 0) == semilla else {}


## Ya se ha arreglado la de este pedido.
static func hecha(pedido: int, semilla: int) -> bool:
	return _este(pedido, semilla).get("hecha", false)


## Ya ha avisado, pero no se ha arreglado: salir del juego no la quita.
static func pendiente(pedido: int, semilla: int) -> bool:
	return not _este(pedido, semilla).get("hecha", true)


static func anotar(pedido: int, semilla: int, esta_hecha: bool) -> void:
	Guardado.escribir("averia", {"pedido": pedido, "semilla": semilla, "hecha": esta_hecha})


static func nivel_del(pedido: int) -> int:
	if Probar.averia() != "":
		return Probar.averia_nivel()
	if not Guardado.leer("averia_explicada"):
		return 0
	return Ajustes.NIVEL_AVERIA[Vueltas.grado(pedido)]


## Para la escena y no la deja seguir hasta que está arreglada, de una forma o de otra.
static func abrir(escena: Node, p_tipo: String, pedido: int, p_viene := Callable()) -> void:
	var a := Averia.new()
	a.viene = p_viene
	a.tipo = p_tipo
	a.nivel = nivel_del(pedido)
	a.process_mode = Node.PROCESS_MODE_PAUSABLE  # la escena está parada, pero esto no
	a.layer = 5
	escena.process_mode = Node.PROCESS_MODE_DISABLED
	escena.add_child(a)
	await a.acabada
	anotar(pedido, int(Guardado.leer("semilla")), true)
	escena.process_mode = Node.PROCESS_MODE_INHERIT
	a.queue_free()


func _ready() -> void:
	add_child(_raiz)
	Ui.ajustar_a_zona_segura(_raiz)
	var velo := ColorRect.new()
	velo.color = Color(0.02, 0.04, 0.1, 0.72)
	_raiz.add_child(velo)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -200)
	# La primera tubería hay que arreglarla: el mecánico solo se ofrece si se derrama
	_sin_mecanico = tipo == "tuberia" and not Guardado.leer("averia_jugada") and not Probar.activa
	Guardado.escribir("averia_jugada", true)
	if reto:
		_empezar()
	else:
		_preguntar(TIPOS[tipo].titulo, TIPOS[tipo].pasa + ("" if tipo == "tuberia" else "\nEl tiempo del pedido está parado."), "ARREGLARLO")


## Arreglarla o pagar.
func _preguntar(titulo: String, mensaje: String, boton: String) -> void:
	if _sin_mecanico:
		_sin_mecanico = false
		_cuadro = Ui.cuadro(_raiz, titulo, [], [[boton, _empezar]], -1, false)
		Ui.poner_mensaje(_cuadro, mensaje)
		return
	_cuadro = Ui.cuadro(_raiz, titulo, [], Probar.al_pausar([[boton, _empezar], ["MECÁNICO: %s" % Ui.euros(Ajustes.AVERIA_MECANICO), _mecanico]]), -1, false)
	mensaje += "\nLo del mecánico %s." % ("se descuenta del cobro" if Partida.propio() else "se suma a la deuda")
	Ui.poner_mensaje(_cuadro, mensaje)


func _mecanico() -> void:
	_cuadro.queue_free()
	if _tablero:
		_tablero.visible = false
	if viene.is_valid():
		_raiz.visible = false
		await viene.call(self)
		_raiz.visible = true
	await _habla(MECANICO_LLEGA)
	for i in 3:
		Sonido.sonar("palet_colocado", -6)
		await get_tree().create_timer(0.3).timeout
	var acaba := [MECANICO_ACABA.merged({"texto": MECANICO_ACABA.texto % Ajustes.AVERIA_MECANICO}, true)]
	if Guardado.leer("dinero") < Ajustes.AVERIA_MECANICO and not Partida.propio():
		acaba.append(MECANICO_SIN_DINERO)
	await _habla(acaba)
	Partida.a_deber(Ajustes.AVERIA_MECANICO, "Mecánico")
	Sonido.sonar("puntos")
	acabada.emit()


func _habla(lineas: Array) -> void:
	var d := Dialogo.new(lineas)
	_raiz.add_child(d)
	await d.terminado
	d.queue_free()


# --- El tablero --------------------------------------------------------------

func _empezar() -> void:
	if is_instance_valid(_cuadro):
		_cuadro.queue_free()
	_montar(randi())


func _montar(semilla: int) -> void:
	if _tablero:
		_tablero.queue_free()
	var a := Ajustes.AVERIAS[nivel]
	tubos = Tuberias.crear(a, semilla)
	espera = a.espera + (Ajustes.AVERIA_HERRAMIENTAS if Partida.tiene("herramientas") else 0.0)
	tiempo = 0.0
	suelto = false
	_elegida = Vector2i(-1, -1)
	_casillas.clear()
	_tablero = Control.new()
	_tablero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(_tablero)
	_tablero.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centro := Control.new()
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tablero.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_centro = centro
	var n := tubos.n
	var lado := minf(132.0, floorf(600.0 / n))
	var esquina := Vector2(-lado * n / 2, -lado * n / 2 + 40)
	for y in n:
		for x in n:
			var c := Vector2i(x, y)
			var b := CasillaTubo.new(lado, TIPOS[tipo].tono)
			b.position = esquina + Vector2(c) * lado
			b.poner(tubos.en(c))
			b.pressed.connect(tocar.bind(c))
			centro.add_child(b)
			_casillas[c] = b
	_valvula = _fuera("valvula", centro, esquina + Vector2(-lado, tubos.entrada * lado), lado)
	_manometro = _fuera("manometro", centro, esquina + Vector2(n * lado, tubos.salida * lado), lado)

	_titulo = Ui.texto("", 28, Ui.AMARILLO)
	var marco := Ui.panel()
	marco.add_child(_titulo)
	_tablero.add_child(marco)
	marco.set_anchors_preset(Control.PRESET_CENTER_TOP)
	marco.grow_horizontal = Control.GROW_DIRECTION_BOTH
	marco.offset_left = 0
	marco.offset_right = 0
	marco.offset_top = 6
	_reloj = Contador.new("icono_tiempo", 176)
	_tablero.add_child(_reloj)
	_reloj.position = Vector2(4, 4)
	_soltar = Ui.boton("SOLTAR EL\nLÍQUIDO", 216)
	_soltar.add_theme_font_size_override("font_size", 32)
	_soltar.add_theme_constant_override("line_spacing", -8)
	_soltar.pressed.connect(soltar)
	_tablero.add_child(_soltar)
	_soltar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_soltar.offset_left = -228
	_soltar.offset_right = -12
	_soltar.offset_top = -116
	_soltar.offset_bottom = -12
	_girar = Ui.boton("", 200)
	_girar.focus_mode = Control.FOCUS_NONE
	_girar.pressed.connect(girar)
	_tablero.add_child(_girar)
	_girar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_girar.offset_left = -212
	_girar.offset_right = -12
	_girar.offset_top = -232
	_girar.offset_bottom = -136
	var tecla := Ui.texto("", 26, Ui.AMARILLO, 10)
	Mando.rotular(tecla, "girar")
	tecla.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_girar.add_child(tecla)
	tecla.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	tecla.offset_top = -34
	tecla.offset_bottom = 0
	_pausa = Ui.boton_icono("icono_pausa")
	_pausa.focus_mode = Control.FOCUS_NONE
	_pausa.pressed.connect(pausar)
	_tablero.add_child(_pausa)
	_pausa.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_pausa.offset_left = -112
	_pausa.offset_right = -16
	_pausa.offset_top = 10
	_pausa.offset_bottom = 106
	_enlazar_foco()
	_casillas[Vector2i(0, tubos.entrada)].grab_focus()
	_explica = -1 if Guardado.leer("averia_explicada") else 0
	if _explica == 0:
		_centro.position.x += 190  # sitio para el cartel, a la izquierda
	_ver_cartel()
	_jugando = true
	_marcar()


## Con las flechas no se sale del tablero, salvo a "Soltar", a la derecha.
func _enlazar_foco() -> void:
	var n := tubos.n
	for c: Vector2i in _casillas:
		var b: Control = _casillas[c]
		var va := func(d: Vector2i) -> NodePath: return (_casillas[c + d] if tubos.dentro(c + d) else b).get_path()
		b.focus_neighbor_left = va.call(Vector2i.LEFT)
		b.focus_neighbor_top = va.call(Vector2i.UP)
		b.focus_neighbor_bottom = va.call(Vector2i.DOWN)
		b.focus_neighbor_right = va.call(Vector2i.RIGHT) if c.x < n - 1 else _soltar.get_path()
	var vuelta: NodePath = _casillas[Vector2i(n - 1, n - 1)].get_path()
	for lado in ["left", "top", "right", "bottom"]:
		_soltar.set("focus_neighbor_" + lado, vuelta)


## La válvula o el manómetro, al lado del tablero. El tubo queda a la altura de su fila.
func _fuera(imagen: String, padre: Control, sitio: Vector2, lado: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/sprites/%s.png" % imagen)
	s.scale = Vector2.ONE * lado / s.texture.get_width()
	s.position = sitio + Vector2(lado / 2, lado * 0.25)
	s.material = CasillaTubo.nuevo_liquido(TIPOS[tipo].tono)
	padre.add_child(s)
	return s


func _ver_cartel() -> void:
	if _cartel:
		_cartel.cerrar()
		_cartel = null
	if _explica < 0:
		return
	if _explica >= CARTELES.size():
		_explica = -1
		_centro.create_tween().tween_property(_centro, "position:x", _centro.position.x - 190, 0.3).set_trans(Tween.TRANS_SINE)
		Guardado.escribir("averia_explicada", true)
		return
	var texto: String = CARTELES[_explica]
	if not Ui.tactil:
		texto = CARTELES_TECLAS[_explica]
		if _explica == 0:
			texto %= ["la palanca" if Mando.activo else "las flechas", Mando.tecla("horquilla")]
		else:
			texto %= [Mando.tecla("girar"), Ajustes.TUBOS_GIRADOS]
	elif _explica == 1:
		texto %= Ajustes.TUBOS_GIRADOS
	_cartel = Cartel.new(texto)
	Mando.al_cambiar(_cartel, _ver_cartel)
	_tablero.add_child(_cartel)
	_cartel.position = Vector2(4, 80)


## Tocar una casilla: la descubre, la elige o la cambia por la que estaba elegida.
func tocar(c: Vector2i) -> void:
	if not _jugando or tubos.estado in [Tuberias.GANA, Tuberias.PIERDE]:
		return
	if tubos.destapar(c):
		_casillas[c].poner(tubos.en(c))
		_casillas[c]._tapa.visible = true
		_casillas[c].destapar()
		Sonido.sonar("palet_suelto", -8)
		if _explica == 0:
			_explica = 1
			_ver_cartel()
		return
	if not tubos.se_mueve(c):
		return
	if _elegida == Vector2i(-1, -1):
		_elegir(c)
		return
	var antes := _elegida
	_elegir(Vector2i(-1, -1))
	if tubos.cambiar(antes, c):
		var d: Vector2 = _casillas[antes].position - _casillas[c].position
		_casillas[antes].poner(tubos.en(antes))
		_casillas[c].poner(tubos.en(c))
		_casillas[c].llegar_desde(d)
		_casillas[antes].llegar_desde(-d)
		Sonido.sonar("palet_colocado", -6)
		if _explica == 1:
			_explica = 2
			_ver_cartel()


## Gira el tubo elegido; con teclado o mando, si no hay ninguno, el que está señalado.
func girar() -> void:
	var c := _a_girar()
	if _jugando and tubos.dentro(c) and tubos.girar(c):
		_casillas[c].poner(tubos.en(c))
		_casillas[c].girar()
		Sonido.sonar("palet_colocado", -6)


func _a_girar() -> Vector2i:
	if _elegida == Vector2i(-1, -1) and not Ui.tactil:
		for c: Vector2i in _casillas:
			if _casillas[c].has_focus():
				return c
	return _elegida


func _elegir(c: Vector2i) -> void:
	if _casillas.has(_elegida):
		_casillas[_elegida].marcar(false)
	_elegida = c
	if _casillas.has(c):
		_casillas[c].marcar(true)


func soltar() -> void:
	if _jugando and not suelto and _explica < 0:
		suelto = true
		if _soltar.has_focus():
			_casillas[Vector2i(tubos.n - 1, tubos.n - 1)].grab_focus()


func _process(delta: float) -> void:
	if not _jugando:
		return
	if _explica < 0:  # con un cartel abierto, el líquido no sale
		tiempo += delta
		if tubos.estado == Tuberias.ESPERA:
			espera -= Probar.pasa(delta)
			if espera <= 0 or suelto:
				tubos.soltar()
				_sonido = Sonido.bucle(self, "liquido")
				_sonido.volume_linear = 0.5
		else:
			_correr(delta)
	_marcar()


func _correr(delta: float) -> void:
	var antes := tubos.casilla
	tubos.correr(delta / Ajustes.AVERIAS[nivel].paso * (Ajustes.TUBO_SUELTO if suelto else 1.0))
	if tubos.casilla != antes:
		_pintar(antes, 1.0)
		if tubos.tiene_liquido(_elegida):
			_elegir(Vector2i(-1, -1))
	# Si en un paso cruza varias, las de en medio también quedan llenas
	for c: Vector2i in tubos.llenas:
		if c != tubos.casilla:
			for lado: int in tubos.llenas[c]:
				_casillas[c].llenar(tubos.en(c), lado, 1.0)
	_pintar(tubos.casilla, tubos.avance)
	if tubos.estado == Tuberias.GANA:
		_ganar()
	elif tubos.estado == Tuberias.PIERDE:
		_perder()


func _pintar(c: Vector2i, cuanto: float) -> void:
	if c.x < 0 or c.x >= tubos.n:
		# El tubo de la válvula y del manómetro está más abajo que el centro de su dibujo
		var m: ShaderMaterial = (_valvula if c.x < 0 else _manometro).material
		m.set_shader_parameter("h", cuanto)
		return
	for lado: int in tubos.llenas[c]:
		_casillas[c].llenar(tubos.en(c), lado, 1.0 if lado != tubos.viene or c != tubos.casilla else cuanto)


func _marcar() -> void:
	var sale := tubos.estado != Tuberias.ESPERA
	_reloj.poner("%.1f s" % tiempo if reto and sale else "%d s" % maxi(0, ceili(espera)))
	_reloj.color(Ui.ROJO if not sale and espera < 8.0 else Color.WHITE)
	_soltar.visible = _explica < 0 and not suelto
	_girar.visible = _explica < 0
	_girar.text = "GIRAR: %d" % tubos.giros()
	var c := _a_girar()
	_girar.modulate.a = 1.0 if tubos.dentro(c) and tubos.se_gira(c) else 0.5
	_titulo.text = "¡YA SALE EL LÍQUIDO!" if sale else ("SALDRÁ CUANDO ACABES DE PROBAR" if _explica >= 0 else "EL LÍQUIDO SALE EN %d s" % maxi(0, ceili(espera)))


# --- Final -------------------------------------------------------------------

func _callar() -> void:
	_jugando = false
	if is_instance_valid(_sonido):
		_sonido.queue_free()
	_soltar.visible = false
	_girar.visible = false
	_pausa.visible = false


func _ganar() -> void:
	_callar()
	Tiempos.anotar(TIPOS[tipo].titulo, tiempo)
	Sonido.sonar("record")
	var t := _manometro.create_tween().set_loops(3)
	t.tween_property(_manometro, "scale", _manometro.scale * 1.2, 0.13)
	t.tween_property(_manometro, "scale", _manometro.scale, 0.13)
	await get_tree().create_timer(1.3).timeout
	if reto:
		_fin_del_reto()
		return
	var filas := [["Méritos", "+%d" % Ajustes.AVERIA_MERITOS, "icono_trofeo"]]
	Guardado.sumar("meritos", Ajustes.AVERIA_MERITOS)
	if suelto:
		filas.append(["Has soltado el líquido: al cobrar", "+" + Ui.euros(Ajustes.AVERIA_SOLTAR), "icono_moneda"])
		Partida.apuntar("Reparación rápida", Ajustes.AVERIA_SOLTAR)
	Guardado.guardar()
	_cuadro = Ui.cuadro(_raiz, "¡ARREGLADO!", filas, Probar.al_pausar([["SEGUIR", func() -> void: acabada.emit()]]), -1, false)


func _perder() -> void:
	_callar()
	Sonido.sonar("cajas_rotas")
	# El charco, donde se ha roto
	var charco := Sprite2D.new()
	charco.texture = load("res://assets/sprites/charco.png")
	charco.modulate = TIPOS[tipo].tono * 1.5
	charco.modulate.a = 0.95
	var donde: Control = _casillas[tubos.casilla if tubos.dentro(tubos.casilla) else Vector2i(0, tubos.entrada)]
	charco.position = donde.position + donde.size / 2
	donde.get_parent().add_child(charco)
	charco.scale = Vector2.ONE * 0.1
	var t := charco.create_tween()
	t.tween_property(charco, "scale", Vector2.ONE * 1.1, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 8:
		_tablero.position = Vector2(randf_range(-9, 9), randf_range(-9, 9))
		await get_tree().create_timer(0.04).timeout
	_tablero.position = Vector2.ZERO
	await get_tree().create_timer(1.1).timeout
	if reto:
		_cuadro = Ui.cuadro(_raiz, "SE HA DERRAMADO", [], Probar.al_acabar([["SEGUIR", func() -> void: acabada.emit()], ["OTRA VEZ", _empezar]]), -1, false)
	else:
		_preguntar("SE HA DERRAMADO", "El líquido ha llegado a un tubo que no conecta.", "OTRA VEZ")


func _fin_del_reto() -> void:
	Cortos.ganado = Cortos.activo
	var id: String = Ajustes.AVERIAS[nivel].id
	var record: Dictionary = Guardado.leer("record_averia")
	var batido: bool = record[id] == 0.0 or tiempo < record[id]
	if batido:
		record[id] = snappedf(tiempo, 0.1)
		Guardado.guardar()
	_cuadro = Ui.cuadro(_raiz, "¡NUEVO RÉCORD!" if batido else "¡ARREGLADO!", [
		["Tiempo", "%.1f s" % tiempo, "icono_tiempo"], ["Récord, %s" % Ajustes.AVERIAS[nivel].nombre.to_lower(), "%.1f s" % record[id], "icono_trofeo"],
	], Probar.al_acabar([["SEGUIR", func() -> void: acabada.emit()], ["OTRA VEZ", _empezar]]), -1, false)


# --- Pausa -------------------------------------------------------------------

func pausar() -> void:
	if _jugando:
		_jugando = false
		if is_instance_valid(_sonido):
			_sonido.stream_paused = true
		_cuadro = Pausa.cuadro(self, _raiz, pausar, [], true, reto)
	elif is_instance_valid(_cuadro) and _pausa.visible:
		_cuadro.queue_free()
		if is_instance_valid(_sonido):
			_sonido.stream_paused = false
		_jugando = true
		_casillas[Vector2i(0, tubos.entrada)].grab_focus()


## Con las herramientas recién compradas, el líquido tarda más en salir.
func al_comprar(id: String) -> void:
	if id == "herramientas" and tubos.estado == Tuberias.ESPERA:
		espera += Ajustes.AVERIA_HERRAMIENTAS
	if get_parent().has_method("al_comprar"):
		get_parent().al_comprar(id)


func _input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausa") and _tablero:
		get_viewport().set_input_as_handled()
		pausar()
	elif evento.is_action_pressed("girar") and _tablero:
		girar()


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_PAUSED and _jugando:
		pausar()
