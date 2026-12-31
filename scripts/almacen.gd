class_name Almacen
extends Node2D
## Base del almacén: escenario, controles, marcadores, tiempo y paneles.
## Coordenadas: 1280x720. pantalla_1.gd pone los palets, la máquina y las reglas.

enum Estado { JUGANDO, PAUSA, FIN }

# Límites del suelo por el que se puede andar
const SUELO := Rect2(62, 232, 1156, 440)
const PARED := 175.0  ## Donde acaba la nave: los camiones están detrás, en la calle
# Por dónde se entra al camión, desde su fondo hasta el suelo de la nave
const CAMION := Rect2(540, -60, 200, 292)
const VISTA := Vector2(640, 312)  ## Centro de la cámara: sube para que se vea el camión
const PUERTAS: Array[float] = [319.5, 640.0, 971.0]
const TRASERA := Vector2(-131.6, -79)  ## Esquina de la trasera de un camión, desde el centro de su puerta
const RAMPA_TAM := Vector2(200, 104)
const PERSIANA := Rect2(-83.5, 47, 167, 128)
## Los bolardos del fondo, que van delante de los camiones
const BOLARDOS: Array[Rect2] = [Rect2(298, 203, 26, 80), Rect2(569, 203, 26, 80), Rect2(747, 203, 26, 80),
	Rect2(1031, 203, 26, 80), Rect2(1212, 203, 26, 80), Rect2(1481, 203, 26, 80)]
const RADIO_SUELO := Vector2(46, 24)

var estado := Estado.JUGANDO
var tiempo := 0.0
var cajas_rotas := 0
var perdidos := 0  ## Palets sueltos que se han caído: no salen otra vez ni se cobran
var palets: Array[Palet] = []
var traspaleta: Traspaleta  ## La máquina que se maneja: la traspaleta o el toro

# Lo que rellena cada prueba antes de llamar a _montar()
var tiempo_total := 0.0
var tipos: Array[TipoPalet] = []
var sitios: Array[Vector2] = []  ## Dónde sale cada palet
var baches: Array[Vector2] = []
var huecos: Array[Vector2] = []
var suelo := SUELO
var objetos: Array = []  ## [imagen, centro del suelo, huella que bloquea el paso]

var _por_salir := 0  # precintados caídos que aún no han vuelto a salir
var _solidos: Array[Rect2] = []
var _puertas: Array[Node2D] = []
var _techos: Array[Node2D] = []
var _abiertas: Array[int] = [1]  ## Las puertas con un camión en el que se puede entrar
var _toques := {}  # dedo -> "mover" | "inclinar" | "horquilla"
var _inicio_mover := Vector2.ZERO
var _inicio_inclinar := 0.0
var _arrastre := Vector2.ZERO
var _cruz := {}  # lado -> BotonTactil. Solo se ve jugando con el dedo
var _inclinar_tactil := 0.0

var _mundo: Node2D
var _casilla: Polygon2D
var _agujeros := {}  # sitio -> su dibujo
var _camara := Camera2D.new()
var _ras := Node2D.new()  ## Lo que se pisa: las placas
var _medidor: Medidor
var _interfaz: Control
var _panel: Control
var _titulo: Control
var _ritmo := 1.0  # baja a Ajustes.DESPACIO con la C
var _pista: Label  ## Lo que toca hacer ahora
var _flecha := Sprite2D.new()  ## Señala dónde
var _c_tiempo: Contador
var _c_palets: Contador
var _c_rotas: Contador
var _c_caidas: Contador  ## Palets caídos en este pedido
var _txt_estado: Label
var _btn_pausa: Button
var _btn_horquilla: Control
var _btn_inclinar: Control


func _montar() -> void:
	tiempo = tiempo_total
	Sonido.tocar("almacen")
	_montar_almacen()
	_montar_interfaz()
	_actualizar_marcadores()
	_guiar()
	if Ayuda.toca(_clave_ayuda()):
		_ver_controles("EMPEZAR")


# --- Lo que decide cada prueba -----------------------------------------------

## La pantalla de controles sale una vez por cada una de estas.
func _clave_ayuda() -> String:
	return "%s%d" % [Guardado.leer("fase"), Guardado.leer("pedido")]


func palets_cargados() -> int:
	return palets.filter(func(p: Palet): return p.casilla.x >= 0).size()


## Si es el muelle de Alex, y no el del jefe ni el de un cliente.
func en_casa() -> bool:
	return false


func puntos() -> int:
	return 0


## Lo que se dibuja en el suelo, debajo de los objetos.
func _pintar_suelo() -> void:
	pass


func _maquina() -> Traspaleta:
	return null


## Si la zona del camión deja pasar este rectángulo.
func _cabe_en_camion(_r: Rect2) -> bool:
	return false


func en_camion(_t: Traspaleta) -> bool:
	return false


func escala_en(_p: Vector2) -> float:
	return 1.0


## El que ha comprado Alex. Si tiene los dos, el ágil.
static func _toro_de_alex() -> Toro:
	return Toro.new() if Partida.toro_agil() else ToroBarato.new()


## Empujón lateral suave para encarar un sitio, en px/s.
func ayuda(_t: Traspaleta, _entrada: Vector2) -> float:
	return 0.0


## Al perder del todo el equilibrio: si dice que sí, la carga no se cae entera.
func aguanta(_equilibrio: float) -> bool:
	return false


func puede_soltar(_p: Palet) -> bool:
	return true


func palet_soltado(_p: Palet) -> void:
	_actualizar_marcadores()


func _marcar_casilla() -> void:
	pass


func _poner_puestos() -> void:
	pass


## Las puertas de los lados que hoy tienen la persiana bajada: 0 izquierda, 2 derecha.
func _persianas() -> Array[int]:
	return []


func _ganar() -> void:
	pass


## Lo que toca hacer: [texto, sitio que señala la flecha].
func _que_toca() -> Array:
	return ["", Vector2.ZERO]


## Lo que ocupa cada tick además de mover la máquina.
func _trabajar(_delta: float) -> void:
	pass


## Si Alex está con las manos ocupadas y no se mueve.
func _quieto() -> bool:
	return false


## El reloj se para mientras hay una explicación abierta.
func _tiempo_parado() -> bool:
	return false


## El botón de la horquilla, que en los flejes se mantiene pulsado.
func _pulsar_accion() -> void:
	traspaleta.usar_horquilla()


## Con teclado y con mando, un botón sube las palas y otro las baja. Con el dedo, el mismo hace las dos cosas.
func _pulsar_subir() -> void:
	_pulsar_accion()


func _pulsar_bajar() -> void:
	pass


func _tecla_palas() -> String:
	return "palas"


func _soltar_accion() -> void:
	pass


## Título y objetivo de la prueba, para la pantalla de controles.
func _objetivo() -> Array[String]:
	return ["", ""]


# --- Escenario ---------------------------------------------------------------

func _montar_almacen() -> void:
	# El fondo se prolonga por los bordes en pantallas más anchas o más altas
	var fondo := Polygon2D.new()
	fondo.texture = load("res://assets/fondos/muelle.png")
	var escala := 1280.0 / fondo.texture.get_width()
	var esquinas := PackedVector2Array([Vector2(-1600, -1800), Vector2(2880, -1800), Vector2(2880, 1220), Vector2(-1600, 1220)])
	fondo.polygon = esquinas
	var uv := PackedVector2Array()
	for p in esquinas:
		uv.append((p + Vector2(0, 6)) / escala)
	fondo.uv = uv
	add_child(fondo)

	_texto_suelo(_rotulo_muelle(), Vector2(640, PARED + RAMPA_TAM.y + 16))
	_pintar_suelo()

	_poner_puertas(fondo.texture)
	_poner_puestos()
	for i in baches:
		_poner_agujero("bache", i)
	for i in huecos:
		_poner_agujero("hueco", i)

	add_child(_ras)
	_casilla = Polygon2D.new()
	add_child(_casilla)

	_mundo = Node2D.new()
	_mundo.y_sort_enabled = true
	add_child(_mundo)

	for o in objetos:
		_poner_objeto(o[0], o[1], o[2])

	for i in sitios.size():
		_poner_palet(tipos[i], sitios[i])
	traspaleta = _maquina()
	traspaleta.nivel = self
	traspaleta.carga_caida.connect(_al_caer_carga)
	_mundo.add_child(traspaleta)

	_medidor = Medidor.new()
	_medidor.visible = false
	add_child(_medidor)

	_flecha.texture = load("res://assets/sprites/flecha_ruta.png")
	_flecha.scale = Palet.MEDIA_ESCALA
	_flecha.rotation = PI / 2
	_flecha.z_index = 20
	add_child(_flecha)

	_camara.position = VISTA
	add_child(_camara)


## En cada puerta, la trasera de un camión que está fuera y su rampa. El nuestro, en el centro.
func _poner_puertas(tex_fondo: Texture2D) -> void:
	var cerradas := _persianas()
	for i in PUERTAS.size():
		var x := PUERTAS[i]
		for lista: Array[Node2D] in [_puertas, _techos]:
			var n := Node2D.new()
			n.position.x = x
			add_child(n)
			lista.append(n)
		_techos[i].z_index = 10
		vestir_puerta(i, "trasera_abierta" if i in _abiertas else ("persiana" if i in cerradas else ["trasera_verde", "", "trasera_naranja"][i]))
		var rampa := _esquina("rampa_corta", Vector2(x - RAMPA_TAM.x / 2, PARED))
		rampa.scale = RAMPA_TAM / rampa.texture.get_size()
	for r in BOLARDOS:
		var trozo := AtlasTexture.new()
		trozo.atlas = tex_fondo
		trozo.region = r
		var s := _sprite(trozo, r.position * 1280.0 / tex_fondo.get_width() - Vector2(0, 6))
		s.scale = Vector2.ONE * 1280.0 / tex_fondo.get_width()
		s.centered = false
		add_child(s)


## Lo que se ve en una puerta: "persiana", "trasera_abierta" o la trasera cerrada de un color.
## `mueve`: segundos que tarda en arrimarse. Negativo: en irse.
func vestir_puerta(i: int, que: String, mueve := 0.0) -> void:
	for n: Node2D in [_puertas[i], _techos[i]]:
		for h in n.get_children():
			h.queue_free()
	var s := _sprite(load("res://assets/sprites/%s.png" % que), PERSIANA.position if que == "persiana" else TRASERA)
	s.centered = false
	if que == "persiana":
		s.scale = PERSIANA.size / s.texture.get_size()
	_puertas[i].add_child(s)
	if que == "trasera_abierta":
		# El marco de arriba tapa lo que hay dentro
		var marco := AtlasTexture.new()
		marco.atlas = s.texture
		marco.region = Rect2(0, 0, marco.atlas.get_width(), 78)
		var techo := _sprite(marco, TRASERA)
		techo.centered = false
		_techos[i].add_child(techo)
	if mueve != 0.0:
		var lejos := TRASERA.y - 260.0
		s.position.y = lejos if mueve > 0 else TRASERA.y
		create_tween().tween_property(s, "position:y", TRASERA.y if mueve > 0 else lejos, absf(mueve)).set_trans(Tween.TRANS_SINE)


func _esquina(imagen: String, sitio: Vector2) -> Sprite2D:
	var s := _sprite(load("res://assets/sprites/%s.png" % imagen), sitio)
	s.centered = false
	add_child(s)
	return s


func _poner_agujero(imagen: String, sitio: Vector2) -> void:
	var s := _sprite(load("res://assets/sprites/%s.png" % imagen), sitio)
	add_child(s)
	_agujeros[sitio] = s


func _poner_objeto(imagen: String, pos: Vector2, huella: Vector2, tam := 1.0) -> Sprite2D:
	var s := _sprite(load("res://assets/sprites/%s.png" % imagen), pos)
	s.offset.y = -s.texture.get_height() / 2.0 + huella.y / tam  # apoyado en el suelo
	s.scale *= tam
	_mundo.add_child(s)
	_solidos.append(Rect2(pos - huella / 2, huella))
	return s


func _sprite(tex: Texture2D, pos: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.scale = Palet.MEDIA_ESCALA
	s.position = pos
	return s


func _rotulo_muelle() -> String:
	return "TU MUELLE" if en_casa() else "MUELLE 3"


func _texto_suelo(contenido: String, centro: Vector2, letra := 22) -> void:
	var t := Label.new()
	t.text = contenido
	t.add_theme_font_override("font", Ui.fuente())
	t.add_theme_font_size_override("font_size", letra)
	t.add_theme_color_override("font_color", Color("d9a934", 0.9))
	t.size = Vector2(300, letra + 8)
	t.position = centro - t.size / 2
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(t)


func _poner_palet(tipo: TipoPalet, pos: Vector2, precintado := false, rotas := 0, film := false) -> void:
	var p := Palet.crear(tipo, pos, precintado, rotas)
	p.film = film
	palets.append(p)
	_mundo.add_child(p)


# --- Lo que la máquina pregunta al nivel --------------------------------------

func cabe(r: Rect2, ignorar: Array[Palet]) -> bool:
	var dentro := false
	for i in _abiertas:
		if r.intersects(Rect2(CAMION.position + Vector2(PUERTAS[i] - PUERTAS[1], 0), CAMION.size)):
			dentro = true
	if dentro:
		if not _cabe_en_camion(r):
			return false
	elif not suelo.encloses(r):
		return false
	for s in _solidos:
		if s.intersects(r):
			return false
	for p in palets:
		if p not in ignorar and p.huella().grow(-3).intersects(r):
			return false
	return true


## Si con la horquilla ahí, la máquina atraviesa un palet que tiene delante.
func topa(_t: Traspaleta, _punto: Vector2) -> bool:
	return false


## Los palets que hay que dejar en su sitio para acabar.
func por_cargar() -> int:
	return tipos.size() - perdidos


func pisa_alguna(zona: Rect2) -> bool:
	return traspaleta.pisa(zona)


func factor_suelo(p: Vector2) -> float:
	for h in huecos:
		if _pisa(p, h) and not _tapado(h):
			return Ajustes.VELOCIDAD_HUECO
	return 1.0


## Lo que corre la máquina de lo suyo: menos, si se ha quedado sin batería.
func factor_maquina() -> float:
	return 1.0


func bache_en(p: Vector2) -> int:
	for i in baches.size():
		if _pisa(p, baches[i]) and not _tapado(baches[i]):
			return i
	return -1


## Si una placa tapa ese bache o ese hueco.
func _tapado(_centro: Vector2) -> bool:
	return false


func _pisa(p: Vector2, centro: Vector2) -> bool:
	return ((p - centro) / RADIO_SUELO).length() < 1.0


func palet_en(punto: Vector2) -> Palet:
	var mejor: Palet = null
	for p in palets:
		var d := (p.position - punto).abs()
		if d.x < 30 and d.y < 26 and (mejor == null or d.length() < (mejor.position - punto).length()):
			mejor = p
	return mejor


## El palet que se puede coger además de los que ya se llevan. Aquí, ninguno.
func para_juntar() -> Palet:
	return null


func palet_cogido(_p: Palet) -> void:
	_actualizar_marcadores()


# --- Partida -----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if estado != Estado.JUGANDO:
		return
	var entrada := Input.get_vector("izquierda", "derecha", "arriba", "abajo") + _arrastre
	for lado: String in _cruz:
		_cruz[lado].pintar(false)
		if _cruz[lado].pulsado:
			entrada += Vector2.from_angle(Ayuda.GIROS[lado])
	_trabajar(delta)
	if _quieto():
		entrada = Vector2.ZERO
	var inclinar := Input.get_axis("inclinar_izquierda", "inclinar_derecha") + _inclinar_tactil
	if traspaleta.palet and traspaleta.palet.tipo.placa:
		inclinar = 0.0  # no se cae
	_ritmo = move_toward(_ritmo, Ajustes.DESPACIO if Input.is_action_pressed("despacio") and not traspaleta is AlexAPie else 1.0, (1.0 - Ajustes.DESPACIO) / Ajustes.DESPACIO_CAMBIO * delta)
	traspaleta.mover(entrada.limit_length() * _ritmo, clampf(inclinar, -1, 1), delta)
	_marcar_casilla()
	if traspaleta.palet and not traspaleta.palet.tipo.placa:
		_medidor.mostrar(traspaleta.equilibrio, Vector2(traspaleta.palet.position.x, maxf(traspaleta.parte_mas_alta() - 22, -20)))
	else:
		_medidor.visible = false
	if not _tiempo_parado():
		tiempo = maxf(tiempo - Probar.pasa(delta), 0)
	_actualizar_marcadores()
	_guiar()
	if tiempo <= 0:
		_perder()


## Dice qué hacer ahora y lo señala. Si la carga se inclina, eso va primero.
func _guiar() -> void:
	var toca := _que_toca()
	var e := traspaleta.equilibrio
	var peligro := traspaleta.palet != null and absf(e) >= Ajustes.EQUILIBRIO_CUIDADO
	_pista.text = toca[0]
	_un_solo_cartel(peligro or toca[1] == Vector2.ZERO)
	if peligro and Ui.tactil:
		_pista.text = "¡SE INCLINA! DESLIZA INCLINAR A LA " + ("IZQUIERDA" if e > 0 else "DERECHA")
	elif peligro:
		_pista.text = "¡SE INCLINA! MANTÉN %s " % ("PULSADO" if Mando.activo else "PULSADA LA") + Mando.tecla("inclinar_izquierda" if e > 0 else "inclinar_derecha")
	_pista.add_theme_color_override("font_color", Ui.ROJO if peligro else Ui.AMARILLO)
	_flecha.visible = toca[1] != Vector2.ZERO
	_flecha.position = toca[1] + Vector2(0, 8 * sin(Time.get_ticks_msec() / 160.0))


## Nunca dos carteles a la vez: el que explica o el de abajo. `ahora`: hay algo que pulsar.
func _un_solo_cartel(_ahora: bool) -> void:
	pass


## "PULSA ESPACIO..." o "TOCA SUBIR / BAJAR...".
func _con_horquilla(para: String) -> String:
	return ("TOCA SUBIR / BAJAR " if Ui.tactil else "PULSA %s " % Mando.tecla("horquilla")) + para


func _con_bajar(para: String) -> String:
	return ("TOCA SUBIR / BAJAR " if Ui.tactil else "PULSA %s " % Mando.tecla("bajar")) + para


func _al_caer_carga(p: Palet, rotas: int) -> void:
	Sonido.sonar("cajas_rotas" if rotas > 1 else "palet_suelto")
	palets.erase(p)
	# Uno precintado cae en bloque y se levanta con lo que se le haya roto. Uno suelto se pierde
	if p.precintado:
		cajas_rotas += rotas
		_por_salir += 1
		_reponer.call_deferred(p.tipo, p.origen, true, p.rotas, p.film, p.destino)
	else:
		if p.destino in [Palet.SIN_NUMERO, Camiones.NUESTRA]:  # los de otros no son del pedido
			perdidos += 1
		_al_perder(p.destino)


## Ha caído un palet suelto: hay uno menos.
func _al_perder(_destino_palet: int) -> void:
	pass


## Sale otra vez en su sitio o en uno de reserva, cuando esté despejado.
func _reponer(tipo: TipoPalet, pos: Vector2, precintado: bool, rotas: int, film: bool, destino := Palet.SIN_NUMERO) -> void:
	await get_tree().create_timer(1.0).timeout
	while true:
		for sitio in sitios_para_reponer(pos):
			var zona := Rect2(sitio - Palet.HUELLA / 2, Palet.HUELLA).grow(6)
			if cabe(zona, []) and not pisa_alguna(zona):
				_por_salir -= 1
				_poner_palet(tipo, sitio, precintado, rotas, film)
				palets[-1].numerar(destino)
				return
		await get_tree().create_timer(0.3).timeout


func sitios_para_reponer(origen: Vector2) -> Array[Vector2]:
	return [origen]


func _perder() -> void:
	estado = Estado.FIN
	Partida.tarde()
	Partida.anotar(0, cajas_rotas)
	_fin_de_partida()
	_panel = Ui.cuadro(_interfaz, "TIEMPO AGOTADO", [], Probar.al_acabar([["REINTENTAR", _repetir], ["MENÚ", _ir_al_menu]]))
	if _por_que() != "":
		Ui.poner_mensaje(_panel, _por_que())


## Por qué se ha perdido y qué hacer, si no es solo por ir lento.
func _por_que() -> String:
	return ""


func _fin_de_partida() -> void:
	_soltar_dedos()
	_casilla.visible = false
	_medidor.visible = false
	_flecha.visible = false
	for c: Control in [_titulo, _btn_pausa, _btn_horquilla, _btn_inclinar]:
		c.visible = false


func _pausar() -> void:
	if estado == Estado.JUGANDO:
		estado = Estado.PAUSA
		_soltar_dedos()
		_panel = _cuadro_pausa()
	elif estado == Estado.PAUSA:
		_continuar()


func _cuadro_pausa() -> Control:
	return Pausa.cuadro(self, _interfaz, _continuar)


func _ver_controles(texto_boton := "CONTINUAR") -> void:
	estado = Estado.PAUSA
	if is_instance_valid(_panel):
		_panel.queue_free()
	var o := _objetivo()
	_panel = Ayuda.mostrar(_interfaz, o[0], o[1], Ayuda.controles_almacen, texto_boton, _continuar)


func _continuar() -> void:
	_panel.queue_free()
	estado = Estado.JUGANDO


func _repetir() -> void:
	get_tree().reload_current_scene()


func _ir_al_menu() -> void:
	get_tree().change_scene_to_file("res://escenas/menu.tscn")


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_PAUSED and estado == Estado.JUGANDO:
		_pausar()


# --- Controles ---------------------------------------------------------------

func _input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausa"):
		_pausar()
	if evento.is_action_released("horquilla"):
		_soltar_accion()
	if estado != Estado.JUGANDO:
		return
	if evento.is_action_pressed("horquilla"):
		_pulsar_subir()
	elif evento.is_action_pressed("bajar"):
		_pulsar_bajar()
	elif evento is InputEventScreenTouch:
		if evento.pressed:
			_poner_dedo(evento.index, evento.position)
		else:
			_quitar_dedo(evento.index)
	elif evento is InputEventScreenDrag:
		match _toques.get(evento.index, ""):
			"mover":
				var d: Vector2 = evento.position - _inicio_mover
				_arrastre = Vector2.ZERO if d.length() < Ajustes.ARRASTRE_MINIMO else (d / Ajustes.ARRASTRE_MAXIMO).limit_length()
			"inclinar":
				_inclinar_tactil = clampf((evento.position.x - _inicio_inclinar) / Ajustes.ARRASTRE_INCLINAR, -1, 1)


func _poner_dedo(dedo: int, pos: Vector2) -> void:
	if _btn_pausa.get_global_rect().has_point(pos):
		return
	for b: BotonTactil in _cruz.values():
		if b.visible and b.get_global_rect().has_point(pos):
			return
	if _btn_horquilla.visible and _btn_horquilla.get_global_rect().has_point(pos):
		_toques[dedo] = "horquilla"
		_btn_horquilla.modulate = BotonTactil.tono(true)
		_pulsar_accion()
	elif _btn_inclinar.visible and _btn_inclinar.get_global_rect().has_point(pos):
		_toques[dedo] = "inclinar"
		_btn_inclinar.modulate = BotonTactil.tono(true)
		_inicio_inclinar = pos.x
	elif not _toques.values().has("mover"):
		_toques[dedo] = "mover"
		_inicio_mover = pos


func _quitar_dedo(dedo: int) -> void:
	match _toques.get(dedo, ""):
		"mover":
			_arrastre = Vector2.ZERO
		"inclinar":
			_inclinar_tactil = 0.0
			_btn_inclinar.modulate = BotonTactil.tono(false)
		"horquilla":
			_btn_horquilla.modulate = BotonTactil.tono(false)
			_soltar_accion()
	_toques.erase(dedo)


func _soltar_dedos() -> void:
	for dedo in _toques.keys():
		_quitar_dedo(dedo)
	for b: BotonTactil in _cruz.values():
		b.soltar()


# --- Interfaz ----------------------------------------------------------------

func _montar_interfaz() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	_interfaz = Control.new()
	_interfaz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_interfaz)
	Ui.ajustar_a_zona_segura(_interfaz)

	_titulo = Ui.panel()
	_pista = Ui.texto("", 28, Ui.AMARILLO)
	_titulo.add_child(_pista)
	_anclar(_titulo, 0.5, 1.0, Vector2(0, 6))

	# Pequeños y a los lados: el centro es del camión
	_c_tiempo = _contador("icono_tiempo", 134, 0.0, Vector2(4, 4))
	if Partida.cara_animo() != "":
		_anclar(Ui.imagen(Partida.cara_animo(), Vector2(40, 40)), 0.0, 0.0, Vector2(142, 5))
	_c_palets = _contador("nevera" if not tipos.is_empty() and tipos[0].id == &"nevera" else "icono_palet", 112, 1.0, Vector2(-4, 106))
	_c_rotas = _contador("icono_caja_rota", 112, 1.0, Vector2(-4, 150))
	_c_caidas = _contador("icono_palet_caido", 112, 1.0, Vector2(-4, 194))
	_txt_estado = _marcador("CARGA:", 0.0, Vector2(4, 48))

	# En el móvil, la cruz de flechas a la izquierda y los otros dos, uno sobre otro a la derecha
	_cruz = BotonTactil.cruz(_interfaz)
	_btn_horquilla = _boton_tactil("SUBIR / BAJAR", 1.0, -136.0)
	_btn_inclinar = _boton_tactil("INCLINAR", 1.0, -12.0)
	_letrero_tecla(_btn_horquilla, _tecla_palas())
	_letrero_tecla(_btn_inclinar, "inclinar")
	_colocar_botones()
	Mando.al_cambiar(_interfaz, _al_cambiar_mando)
	var icono := TextureRect.new()
	icono.texture = load("res://assets/sprites/icono_horquilla.png")
	_centrar_icono(_btn_horquilla, icono, Rect2(56, 8, 68, 68))
	icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_btn_horquilla.set_meta("icono", icono)
	for i in 2:
		var caja := TextureRect.new()
		caja.texture = load("res://assets/sprites/caja.png")
		_centrar_icono(_btn_inclinar, caja, Rect2(42 + i * 46, 22, 50, 42))
		caja.pivot_offset = Vector2(25, 21)
		caja.rotation = [-0.3, 0.45][i]

	_btn_pausa = Ui.boton_icono("icono_pausa")
	_btn_pausa.focus_mode = Control.FOCUS_NONE
	_btn_pausa.pressed.connect(_pausar)
	_anclar(_btn_pausa, 1.0, 0.0, Vector2(-8, 6))


## Con el dedo, los botones van a mano; con teclado o mando solo dicen qué tecla es.
func _colocar_botones() -> void:
	for b: BotonTactil in _cruz.values():
		b.visible = Ui.tactil and estado != Estado.FIN
	_recolocar(_btn_horquilla, 1.0 if Ui.tactil else 0.0, -136.0 if Ui.tactil else -12.0)
	_btn_inclinar.modulate = BotonTactil.tono(false)


## Se ha pasado del teclado al mando o al dedo, o al revés.
func _al_cambiar_mando() -> void:
	_soltar_dedos()
	_colocar_botones()


func _recolocar(b: Control, x: float, y: float) -> void:
	_pegar(b, x, 1.0, Vector2(12 if x == 0.0 else -12, y))
	b.modulate = BotonTactil.tono(false)


func _anclar(c: Control, x: float, y: float, desvio: Vector2) -> void:
	_interfaz.add_child(c)
	_pegar(c, x, y, desvio)


func _pegar(c: Control, x: float, y: float, desvio: Vector2) -> void:
	c.anchor_left = x
	c.anchor_right = x
	c.anchor_top = y
	c.anchor_bottom = y
	c.grow_horizontal = [Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN][int(x * 2)]
	c.grow_vertical = Control.GROW_DIRECTION_END if y == 0.0 else Control.GROW_DIRECTION_BEGIN
	c.offset_left = desvio.x
	c.offset_right = desvio.x
	c.offset_top = desvio.y
	c.offset_bottom = desvio.y


func _contador(icono: String, ancho: float, x: float, desvio: Vector2) -> Contador:
	var c := Contador.new(icono, ancho, 42)
	_anclar(c, x, 0.0, desvio)
	return c


func _marcador(titulo: String, x: float, desvio: Vector2) -> Label:
	var p := Ui.panel()
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	fila.add_child(Ui.texto(titulo, 20))
	var valor := Ui.texto("", 20, Ui.AMARILLO)
	fila.add_child(valor)
	p.add_child(fila)
	_anclar(p, x, 0.0, desvio)
	return valor


func _boton_tactil(contenido: String, x: float, y: float) -> Control:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Ui.estilo_panel(0.82))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size = Vector2(180, 112)
	_interfaz.add_child(p)
	_recolocar(p, x, y)
	var t := Ui.texto(contenido, 21)
	t.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	t.offset_top = -36
	t.offset_bottom = -8
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(t)
	return p


func _letrero_tecla(b: Control, accion: String) -> void:
	var t := Ui.texto("", 26, Ui.AMARILLO, 10)
	Mando.rotular(t, accion)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(t)
	t.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	t.offset_top = -34
	t.offset_bottom = 0


func _centrar_icono(padre: Control, t: TextureRect, r: Rect2) -> void:
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(t)
	t.position = r.position
	t.size = r.size


func _actualizar_marcadores() -> void:
	var s := ceili(tiempo)
	@warning_ignore("integer_division")
	_c_tiempo.poner("%02d:%02d" % [s / 60, s % 60])
	_c_tiempo.color(Ui.ROJO if tiempo < Ajustes.AVISO_TIEMPO else Color.WHITE)
	_c_palets.poner("%d/%d" % [palets_cargados(), por_cargar()])
	_c_rotas.poner(str(cajas_rotas))
	_c_rotas.visible = cajas_rotas > 0
	var caidas := int(Guardado.leer("pedido_caidas"))
	_c_caidas.poner("%d/%d" % [caidas, Ajustes.MAX_CAIDAS])
	_c_caidas.visible = caidas > 0
	_c_caidas.color(Ui.ROJO if caidas >= Ajustes.MAX_CAIDAS - 1 else Color.WHITE)
	var e := absf(traspaleta.equilibrio)
	var texto := "OK"
	var color := Ui.VERDE
	if e >= Ajustes.EQUILIBRIO_PELIGRO:
		texto = "PELIGRO"
		color = Ui.ROJO
	elif e >= Ajustes.EQUILIBRIO_CUIDADO:
		texto = "CUIDADO"
		color = Ui.AMARILLO
	_txt_estado.text = texto
	_txt_estado.add_theme_color_override("font_color", color)
