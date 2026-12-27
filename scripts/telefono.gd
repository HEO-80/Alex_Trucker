class_name Telefono
extends Control
## El móvil en la carretera: suena, se coge, se habla y se contesta sin parar el juego.
## No sabe nada del viaje: avisa con `acabada` y viaje.gd hace lo que toque.

## `fin`: "no" si no se ha cogido, "cortada" si se ha colgado a medias y "oida" si no.
## `respuesta`: la elegida, desde 0, o -1.
signal acabada(llamada: Dictionary, fin: String, respuesta: int)

signal excusada(id: String, juicio: Dictionary)  ## Ha dado una excusa, o se le ha pasado el tiempo

enum { NADA, SUENA, HABLA, CONTESTA, REPLICA, MENSAJE, EXCUSA }

const ANCHO := 640.0

var estado := NADA
var llamada := {}

var _tiempo := 0.0
var _letras := 0.0
var _movil := Control.new()  # el aparato, con la cara en la pantalla
var _foto: TextureRect
var _nombre: Label
var _coger: BotonTactil
var _colgar: BotonTactil
var _opciones: Array[BotonTactil] = []
var _panel: PanelContainer
var _cara: TextureRect
var _quien: Label
var _texto: Label
var _corazones := HBoxContainer.new()
var _nota: PanelContainer
var _txt_nota: Label
var _timbre: AudioStreamPlayer
var _elegida := -1
var _excusa := ""  # la situación
var _lista := []  # lo que se puede contestar
var _dura := 4.0  # segundos que se queda el mensaje
var _gesto: TextureRect
var _bueno := Partida.tiene("movil_bueno")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_montar_movil()
	_coger = _boton("icono_coger", "inclinar_derecha", -262, coger)
	_colgar = _boton("icono_colgar", "inclinar_izquierda", -142, colgar)
	# Lo que dice, arriba
	_panel = Ui.panel(0.86)
	add_child(_panel)
	_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.offset_left = 0
	_panel.offset_right = 0
	_panel.offset_top = 82
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 14)
	_panel.add_child(fila)
	_cara = Ui.imagen("cara_amigo", Vector2(84, 84))
	fila.add_child(_cara)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", -2)
	fila.add_child(columna)
	var cabeza := HBoxContainer.new()
	cabeza.add_theme_constant_override("separation", 12)
	columna.add_child(cabeza)
	_quien = Ui.texto("", 21, Ui.AMARILLO)
	cabeza.add_child(_quien)
	_corazones.add_theme_constant_override("separation", 3)
	cabeza.add_child(_corazones)
	_gesto = Ui.imagen("cara_contento", Vector2(30, 30))
	_gesto.visible = false
	cabeza.add_child(_gesto)
	_texto = Ui.texto("", 21)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.custom_minimum_size = Vector2(ANCHO, 58)
	_texto.add_theme_constant_override("line_spacing", -4)
	_texto.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	columna.add_child(_texto)
	# Lo que queda escrito al colgar, debajo de los contadores
	_nota = Ui.panel(0.82)
	add_child(_nota)
	_nota.position = Vector2(4, 378)
	_txt_nota = Ui.texto("", 20, Ui.AMARILLO)
	_txt_nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_txt_nota.custom_minimum_size.x = 262
	_txt_nota.add_theme_constant_override("line_spacing", -5)
	_nota.add_child(_txt_nota)
	_nota.visible = false
	_timbre = Sonido.bucle(self, "timbre")
	_pintar()


## El viejo tiene una pantalla pequeña y no dice quién es. El bueno, sí.
func _montar_movil() -> void:
	var alto := 226.0
	var aparato := Ui.imagen("movil_bueno" if _bueno else "movil_viejo", Vector2(140, alto))
	if _movil.get_parent() == null:
		add_child(_movil)
	_movil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_movil.anchor_left = 1
	_movil.anchor_right = 1
	_movil.offset_left = -152
	_movil.offset_right = -12
	_movil.offset_top = 124
	_movil.offset_bottom = 124 + alto
	_movil.pivot_offset = Vector2(70, alto / 2)
	_movil.add_child(aparato)
	_foto = Ui.imagen("cara_desconocido", Vector2(100, 100) if _bueno else Vector2(56, 40))
	_foto.position = Vector2(20, 56) if _bueno else Vector2(41, 66)
	_movil.add_child(_foto)
	_nombre = Ui.texto("", 21 if _bueno else 19, Color.WHITE, 9)
	_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_movil.add_child(_nombre)
	_nombre.size = Vector2(180, 30)
	_nombre.position = Vector2(-20, 154) if _bueno else Vector2(-20, alto - 8)


func _boton(icono: String, accion: String, x: float, al_tocar: Callable) -> BotonTactil:
	var b := BotonTactil.crear(icono, Vector2(112, 112))
	b.poner_en(self, 1.0, Vector2(x, -262))
	if not Ui.tactil:
		b.letrero("", accion)
	b.tocado.connect(al_tocar)
	return b


# --- Desde el viaje ----------------------------------------------------------

func ocupado() -> bool:
	return estado != NADA


## Con el teléfono en la oreja, para la policía y para el volante.
func hablando() -> bool:
	return estado == HABLA or estado == CONTESTA


## Suena o está a medias.
func sin_acabar() -> bool:
	return estado == SUENA or hablando()


func excusa_pendiente() -> String:
	return _excusa if estado == EXCUSA else ""


func nota() -> String:
	return _txt_nota.text if _nota.visible else ""


func sonar(l: Dictionary) -> void:
	llamada = l
	estado = SUENA
	_tiempo = 0.0
	_elegida = -1
	_ensenar_quien(_bueno)
	_timbre.play()
	_pintar()


func _ensenar_quien(si: bool) -> void:
	var p := Llamadas.persona(llamada.quien)
	_foto.texture = load("res://assets/sprites/%s.png" % (p.cara if si else "cara_desconocido"))
	_nombre.text = p.nombre if si else "LLAMADA ENTRANTE"


## Móvil nuevo, comprado a medio viaje. Si está sonando, ya dice quién es.
func estrenar() -> void:
	_bueno = true
	for c in _movil.get_children():
		c.queue_free()
	_montar_movil()
	if ocupado() and not llamada.is_empty():
		_ensenar_quien(true)


## Un mensaje escrito: no hay que cogerlo.
func mensaje(quien: String, contenido: String, tipo := "MENSAJE", cara := "", gesto := "") -> void:
	estado = MENSAJE
	_tiempo = 0.0
	_dura = 2.5 + contenido.length() / 20.0
	var p := Llamadas.persona(quien)
	_decir(cara if cara != "" else p.cara, p.nombre + ": " + tipo, contenido)
	_texto.visible_ratio = 1.0
	_ver_corazones(quien == "novia")
	_gesto.visible = gesto != ""
	if gesto != "":
		_gesto.texture = load("res://assets/sprites/%s.png" % gesto)
	Sonido.sonar("puntos", -8)
	_pintar()


## Le echan la bronca por mensaje y hay unos segundos para la excusa. No es una llamada:
## no lleva el móvil en la oreja.
func excusar(id: String, antes := "") -> void:
	var x: Dictionary = Llamadas.datos().excusas[id]
	_excusa = id
	estado = EXCUSA
	_tiempo = 0.0
	_decir(Llamadas.persona(x.quien).cara, Llamadas.persona(x.quien).nombre + ": MENSAJE", (antes + " " + x.pregunta).strip_edges())
	_texto.visible_ratio = 1.0
	_ver_corazones(x.quien == "novia")
	Sonido.sonar("puntos", -8)
	_pintar()
	_poner_opciones(Llamadas.excusas(id))


func _dar_excusa(r: Dictionary) -> void:
	var id := _excusa
	estado = NADA
	_pintar()
	var j := Llamadas.juzgar(id, r)
	mensaje(Llamadas.datos().excusas[id].quien, j.texto, "MENSAJE", j.cara, j.gesto)
	excusada.emit(id, j)


func anotar(contenido: String) -> void:
	_txt_nota.text = contenido
	_nota.visible = contenido != ""
	_nota.reset_size()


## Se corta la llamada sin que nadie toque nada: la policía, el final del viaje.
func cortar() -> void:
	match estado:
		SUENA:
			_acabar("no")
		HABLA, CONTESTA:
			_acabar("cortada")
		EXCUSA:
			_dar_excusa({})
		_:
			callar()


## Con el juego parado no suena.
func mudo() -> void:
	_timbre.volume_linear = 0.0


## Se quita de en medio. Una excusa a medias cuenta como normal.
func callar() -> void:
	if estado == EXCUSA:
		_dar_excusa({})
	estado = NADA
	_pintar()


## `tranquilo`: sin curva, piquete ni animales. Si no, el timbre no gasta su tiempo.
func tic(tranquilo: bool, delta: float) -> void:
	_timbre.volume_linear = 0.8 if estado == SUENA else 0.0
	match estado:
		SUENA:
			if tranquilo:
				_tiempo += delta
			var t := Time.get_ticks_msec() / 1000.0
			var vibra := fmod(t, 1.5) < 0.8
			_movil.rotation = sin(t * 70) * 0.05 if vibra else 0.0
			if vibra and fmod(t, 0.5) < delta:
				Input.vibrate_handheld(120)
			_coger.pintar(true)
			if _tiempo > Ajustes.SEGUNDOS_TIMBRE:
				_acabar("no")
		HABLA:
			_letras += delta * Ajustes.LETRAS_LLAMADA
			_texto.visible_characters = int(_letras)
			if _letras >= _texto.text.length():
				_tiempo += delta
				if not llamada.get("respuestas", []).is_empty():
					_preguntar()
				elif _tiempo > Ajustes.SEGUNDOS_LEER:
					_acabar("oida")
		CONTESTA:
			_tiempo += delta
			if _tiempo > Ajustes.SEGUNDOS_CONTESTAR:
				_acabar("cortada")
		REPLICA:
			_tiempo += delta
			if _tiempo > 1.4:
				_acabar("oida")
		MENSAJE:
			_tiempo += delta
			if _tiempo > _dura:
				callar()
		EXCUSA:
			_tiempo += delta
			_quien.text = "%s: MENSAJE  %d" % [Llamadas.persona(Llamadas.datos().excusas[_excusa].quien).nombre, ceili(Ajustes.SEGUNDOS_EXCUSA - _tiempo)]
			if _tiempo > Ajustes.SEGUNDOS_EXCUSA:
				_dar_excusa({})


# --- Botones -----------------------------------------------------------------

func coger() -> void:
	if estado != SUENA:
		return
	estado = HABLA
	_tiempo = 0.0
	_letras = 0.0
	_movil.rotation = 0.0
	var p := Llamadas.persona(llamada.quien)
	_foto.texture = load("res://assets/sprites/%s.png" % p.cara)
	_nombre.text = p.nombre
	_decir(p.cara, p.nombre, llamada.texto)
	_ver_corazones(llamada.quien == "novia")
	Llamadas.cogida(llamada)
	_pintar()


func colgar() -> void:
	if estado == SUENA:
		_acabar("no")
	elif estado == HABLA and _letras >= _texto.text.length():
		_acabar("oida")  # ya lo ha dicho todo
	elif hablando():
		_acabar("cortada")


func _preguntar() -> void:
	estado = CONTESTA
	_tiempo = 0.0
	_poner_opciones(llamada.respuestas)


func _poner_opciones(lista: Array) -> void:
	_lista = lista
	for i in lista.size():
		var b := BotonTactil.new()
		b.add_theme_stylebox_override("panel", Ui.estilo_panel(0.88))
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.custom_minimum_size = Vector2(390, 96)
		b.size = b.custom_minimum_size
		var t := Ui.texto(lista[i].texto, 24)
		if not Ui.tactil:
			Mando.rotular(t, str(i), ". " + lista[i].texto)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		t.add_theme_constant_override("line_spacing", -5)
		b.add_child(t)
		t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
		b.poner_en(self, 1.0, Vector2(-552, -112 - 104 * (lista.size() - 1 - i)))
		b.tocado.connect(contestar.bind(i))
		_opciones.append(b)


func contestar(i: int) -> void:
	if i >= _lista.size() or estado not in [CONTESTA, EXCUSA]:
		return
	if estado == EXCUSA:
		_dar_excusa(_lista[i])
		return
	_elegida = i
	estado = REPLICA
	_tiempo = 0.0
	_decir("cara_alex_movil", "ALEX", llamada.respuestas[i].texto)
	_texto.visible_ratio = 1.0
	_ver_corazones(false)
	_pintar()


func _unhandled_input(evento: InputEvent) -> void:
	if not evento.is_pressed() or evento.is_echo() or not is_visible_in_tree():
		return
	if evento.is_action_pressed("inclinar_derecha"):
		coger()
	elif evento.is_action_pressed("inclinar_izquierda"):
		colgar()
	else:
		var n := Mando.respuesta(evento)
		if n >= 0:
			contestar(n)


## La tecla 1, 2 o 3, desde 0, o -1.
static func numero(evento: InputEventKey) -> int:
	var n: int = [KEY_1, KEY_2, KEY_3].find(evento.physical_keycode)
	return n if n >= 0 else [KEY_KP_1, KEY_KP_2, KEY_KP_3].find(evento.physical_keycode)


# --- Pintar ------------------------------------------------------------------

func _acabar(fin: String) -> void:
	estado = NADA
	_pintar()
	acabada.emit(llamada, fin, _elegida)


func _decir(cara: String, quien: String, contenido: String) -> void:
	_cara.texture = load("res://assets/sprites/%s.png" % cara)
	_quien.text = quien
	_texto.text = contenido
	_texto.visible_characters = 0


func _ver_corazones(si: bool) -> void:
	_corazones.visible = si
	if si:
		pintar_corazones(_corazones, 28)


func pintar_novia() -> void:
	if _corazones.visible:
		pintar_corazones(_corazones, 28)


static func pintar_corazones(fila: Container, tam: float) -> void:
	for c in fila.get_children():
		c.queue_free()
	var quedan := int(Guardado.leer("corazones"))
	for i in Ajustes.CORAZONES:
		var cual := "corazon" if i < quedan else ("corazon_roto" if quedan == 0 else "corazon_vacio")
		fila.add_child(Ui.imagen(cual, Vector2(tam, tam)))


func _pintar() -> void:
	var libre := estado in [NADA, MENSAJE, REPLICA, EXCUSA]
	_gesto.visible = _gesto.visible and estado == MENSAJE
	_movil.visible = not libre
	_coger.visible = estado == SUENA
	_colgar.visible = not libre
	_panel.visible = estado not in [NADA, SUENA]
	if estado not in [CONTESTA, EXCUSA]:
		for b in _opciones:
			b.queue_free()
		_opciones.clear()
	_coger.pintar(false)
	_colgar.pintar(false)
	if estado != SUENA:
		_timbre.volume_linear = 0.0


## Hasta dónde baja el texto: los avisos van debajo.
func fondo() -> float:
	return 196.0 if _panel.visible else 86.0
