class_name Bateria
extends CanvasLayer
## Cambiar la batería del toro, por el lateral, con otro toro que lleva Alex. Se abre encima del almacén, que se queda
## parado, o suelta, como reto. Las reglas están en cambio_bateria.gd y los valores, en ajustes.gd.

signal acabada

const TORO := Vector2(180, 415)  ## Centro de su dibujo
const SUELO := 578.0  ## Donde apoya la batería, dentro y en las palas
const DENTRO := 180.0
const MARCA := 630.0
## El otro toro y su horquilla, desde el centro de la batería que lleva
const OTRO := Vector2(311, 453)
const HORQUILLA := Vector2(18, 494)
## Las baterías llevan el cable colgando a la derecha: sitio de la caja y dónde se corta sin él
const CAJA := 25.0
const SIN_CABLE := 302.0
const ENCHUFES := Vector2(375, 400)
const SEPARADOS := 62.0
const LLAVE_PUESTA := Vector2(262, 350)
const LLAVE_QUITADA := Vector2(75, 660)
const PUERTA := Vector2(325, 500)
const CARGADAS: Array[Vector2] = [Vector2(640, 170), Vector2(790, 170), Vector2(940, 170)]
const GASTADA := Vector2(1090, 170)  ## Donde se deja, con su cargador
const DESLIZA := 45.0  ## Px que hay que arrastrar
const EXPLICA := {
	"chispazo": "¡CHISPAZO! LA LLAVE ESTABA PUESTA. 5 SEGUNDOS PERDIDOS",
	"golpe": "¡GOLPE! EL TORO SE HA PASADO DE LA MARCA. HAY QUE RECOLOCARLO",
	"roja": "HA ARRANCADO Y SE HA APAGADO: LUZ ROJA, SIN CARGA. OTRA VEZ",
	"sin_cargar": "LA GASTADA SE QUEDA SIN ENCHUFAR: LA PRÓXIMA VEZ NO HABRÁ NINGUNA CARGADA",
	"vacias": "NINGUNA CARGADA: LA ÚLTIMA SE QUEDÓ SIN ENCHUFAR. HAY QUE ESPERAR",
	"sin_enchufar": "NO ARRANCA: LA BATERÍA ESTÁ SIN ENCHUFAR",
}
const FRASE_BIEN := {"nombre": "JEFE", "cara": "jefe_cara_sonriente", "texto": "Mira tú, si al final sirves para algo."}
const FRASE_CHISPAZO := {"nombre": "JEFE", "cara": "jefe_cara_furioso", "tipo": "grito", "texto": "¡La llave, alma de cántaro! ¡Primero la llave!"}

@export var reto := false  ## Suelta, desde el menú: cuenta para el récord y no da nada
var cambio: CambioBateria
var estrellas := 0

var _raiz := Control.new()
var _escena: Control
var _toro: Sprite2D
var _otro: Sprite2D  # el que lleva Alex
var _horquilla: Sprite2D  # la suya, por debajo de la batería
var _bateria: Sprite2D
var _llave: Sprite2D
var _unidos: Sprite2D
var _macho: Sprite2D
var _hembra: Sprite2D
var _chispas: Sprite2D
var _flecha_puerta: Sprite2D
var _flecha_marca: Sprite2D
var _opciones: Array[Sprite2D] = []  # las tres y la gastada
var _cable: Sprite2D
var _reloj: Contador
var _pausa: Button
var _aviso: Label
var _marco: Control
var _ver_aviso := 0.0
var _ver_chispas := 0.0
var _cartel: Cartel
var _dice := ""  # lo que pone el cartel
var _cuadro: Control
var _jugando := false
var _explica := false
var _palancas := {}  # eje del mando -> está empujado
var _senalada := 1  # la que se elige con las flechas
var _dedo := -1
var _desde := Vector2.ZERO
var _empuja := false  # con el dedo
var _tecla := false
var _tira := 0.0  # lo que se lleva arrastrado el enchufe


# --- Cuándo toca -------------------------------------------------------------

static func queda() -> float:
	return Guardado.leer("bateria")


static func avisa() -> bool:
	return queda() <= Ajustes.BATERIA_AVISO


## Lo que se gasta moviéndose. Con tres estrellas en el último cambio, menos.
static func gastar(delta: float) -> void:
	Guardado.escribir("bateria", maxf(0.0, queda() - delta / Ajustes.BATERIA_DURA / float(Guardado.leer("bateria_dura"))), false)


## Para la escena, tiempo incluido, y no la deja seguir hasta que está cambiada.
static func abrir(escena: Node) -> void:
	var b := Bateria.new()
	b.process_mode = Node.PROCESS_MODE_PAUSABLE
	b.layer = 5
	escena.process_mode = Node.PROCESS_MODE_DISABLED
	escena.add_child(b)
	await b.acabada
	escena.process_mode = Node.PROCESS_MODE_INHERIT
	b.queue_free()


# --- Lo que se ve ------------------------------------------------------------

func _ready() -> void:
	Guardado.escribir("bateria_jugada", true)
	_explica = not Guardado.leer("bateria_explicada")
	add_child(_raiz)
	_raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Ui.ajustar_a_zona_segura(_raiz)
	var pared := AtlasTexture.new()
	pared.atlas = load("res://assets/fondos/almacen_pequeno.png")
	pared.region = Rect2(700, 280, 500, 281)
	var fondo := TextureRect.new()
	fondo.texture = pared
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fondo.modulate = Color(0.75, 0.77, 0.82)
	_raiz.add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -200)
	_reloj = Contador.new("icono_tiempo", 176)
	_raiz.add_child(_reloj)
	_reloj.position = Vector2(4, 4)
	_pausa = Ui.boton_icono("icono_pausa")
	_pausa.focus_mode = Control.FOCUS_NONE
	_pausa.pressed.connect(pausar)
	_raiz.add_child(_pausa)
	_pausa.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_pausa.offset_left = -112
	_pausa.offset_right = -16
	_pausa.offset_top = 10
	_pausa.offset_bottom = 106
	_marco = Ui.panel()
	_aviso = Ui.texto("", 26, Ui.AMARILLO)
	_marco.add_child(_aviso)
	_raiz.add_child(_marco)
	_marco.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_marco.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_marco.offset_left = 0
	_marco.offset_right = 0
	_marco.offset_top = 8
	empezar()


func empezar(semilla := randi()) -> void:
	if is_instance_valid(_cuadro):
		_cuadro.queue_free()
	if _escena:
		_escena.queue_free()
	_quitar_cartel()
	_opciones.clear()
	cambio = CambioBateria.new(semilla, reto or Guardado.leer("bateria_cargando"))
	cambio.fallo.connect(_al_fallar)
	_ver_aviso = 0.0
	_ver_chispas = 0.0
	_soltar_todo()
	_escena = Control.new()  # el sitio de 1280x720, centrado
	_escena.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(_escena)
	_raiz.move_child(_escena, 1)
	_escena.set_anchors_preset(Control.PRESET_CENTER)
	_escena.position = _raiz.size / 2 - Vector2(640, 360)
	_horquilla = _poner("bateria_horquilla", HORQUILLA, 0.5)
	_otro = _poner("bateria_otro_toro", OTRO, 0.5)
	_bateria = _poner("bateria_roja", Vector2(DENTRO, SUELO), 0.5)
	_bateria.offset.x = CAJA
	_bateria.offset.y = -_bateria.texture.get_height() / 2.0
	_toro = _poner("bateria_toro", TORO, 0.41)
	for sitio: Vector2 in CARGADAS + [GASTADA]:
		_poner("bateria_cargador", sitio - Vector2(0, 84), 0.5)
		_poner("bateria_soporte", sitio + Vector2(0, 70), 0.5)
		_opciones.append(_poner("bateria_roja", sitio, 0.38))
		_opciones[-1].offset.x = CAJA
	_cable = _poner("enchufes_unidos", GASTADA - Vector2(0, 54), 0.42)
	_unidos = _poner("enchufes_unidos", ENCHUFES, 0.62)
	_macho = _poner("enchufe_izquierdo", ENCHUFES, 0.62)
	_hembra = _poner("enchufe_derecho", ENCHUFES, 0.62)
	_chispas = _poner("enchufes_chispas", ENCHUFES, 0.8)
	_llave = _poner("bateria_llave", LLAVE_PUESTA, 0.5)
	_flecha_puerta = _poner("flecha_ruta", PUERTA, 0.6)
	_flecha_marca = _poner("flecha_ruta", Vector2(MARCA, 400), 0.5)
	_flecha_marca.rotation = PI / 2
	if cambio.baterias.count(true) == 0:
		_avisar("vacias")
	_jugando = true
	_dibujar()


func _poner(imagen: String, sitio: Vector2, tam: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/sprites/%s.png" % imagen)
	s.position = sitio
	s.scale = Vector2.ONE * tam
	_escena.add_child(s)
	return s


func _dibujar() -> void:
	var c := cambio
	var abierto := "res://assets/sprites/bateria_toro_abierto.png"
	# Cuando esté la imagen con el lateral abierto, se usa sola
	_toro.texture = load(abierto if c.puerta and ResourceLoader.exists(abierto) else "res://assets/sprites/bateria_toro.png")
	_bateria.visible = c.donde != CambioBateria.Donde.ELEGIR
	_bateria.texture = load("res://assets/sprites/bateria_%s.png" % ("verde" if c.verde else "roja"))
	var va := lerpf(DENTRO, MARCA, c.x)
	var en_palas := c.donde != CambioBateria.Donde.TORO
	_bateria.position = Vector2(va if en_palas else DENTRO, SUELO - (10 if en_palas else 0))
	_otro.position = Vector2(va + OTRO.x, OTRO.y)
	_horquilla.position = Vector2(va + HORQUILLA.x, HORQUILLA.y)
	_con_cable(_bateria, en_palas)
	_llave.position = LLAVE_PUESTA if c.llave else LLAVE_QUITADA
	_unidos.visible = c.puerta and c.enchufada and _tira == 0.0
	var sueltos := c.puerta and not _unidos.visible and _ver_chispas <= 0.0
	_macho.visible = sueltos
	_hembra.visible = sueltos and (c.enchufada or c.donde == CambioBateria.Donde.TORO and not c.empujando())
	_macho.position = ENCHUFES - Vector2(38, 0)
	_hembra.position = ENCHUFES + Vector2(38 + (_tira if c.enchufada else SEPARADOS + _tira), 0)
	_chispas.visible = _ver_chispas > 0.0
	if _chispas.visible:
		_unidos.visible = false
	var eligiendo := c.donde == CambioBateria.Donde.ELEGIR
	_opciones[3].visible = c.fuera
	_cable.visible = c.cargando
	_con_cable(_opciones[3], not c.cargando)
	for i in 4:
		_opciones[i].scale = Vector2.ONE * (0.43 if eligiendo and i == _senalada and not Ui.tactil else 0.38)
		if i < 3:
			_opciones[i].visible = i != c.elegida
			_opciones[i].texture = load("res://assets/sprites/bateria_%s.png" % ("verde" if c.baterias[i] else "roja"))
		_opciones[i].modulate = Color.WHITE if eligiendo else Color(0.6, 0.6, 0.6)
	var late := 6.0 * sin(Time.get_ticks_msec() / 160.0)
	_flecha_puerta.visible = not c.llave and not c.empujando() and not eligiendo and (not c.puerta if not c.nueva else c.puerta and c.enchufada)
	_flecha_puerta.rotation = PI / 2 if c.puerta else -PI / 2
	_flecha_puerta.position = PUERTA + Vector2(0, late + (90 if c.puerta else 0))
	_flecha_marca.visible = c.empujando()
	_flecha_marca.position = Vector2(lerpf(DENTRO + 110, MARCA, c.meta()), 400 + late)
	_reloj.poner("%.1f s" % c.tiempo)
	_marco.visible = _jugando and (_ver_aviso > 0.0 or not _explica)
	if _ver_aviso <= 0.0:
		_aviso.text = _controles()
		_aviso.add_theme_color_override("font_color", Ui.AMARILLO)
	_explicar()


## Con el enchufe colgando, o sin él si está enchufada a algo.
func _con_cable(s: Sprite2D, cuelga: bool) -> void:
	s.region_enabled = not cuelga
	s.region_rect = Rect2(0, 0, SIN_CABLE, s.texture.get_height())
	s.offset.x = CAJA if cuelga else CAJA - (s.texture.get_width() - SIN_CABLE) / 2


## Los gestos, siempre a la vista, sin decir cuál va antes.
func _controles() -> String:
	if cambio.empujando():
		return "MANTÉN PULSADO" if Ui.tactil else "MANTÉN %s" % Mando.tecla("horquilla")
	if cambio.donde == CambioBateria.Donde.ELEGIR:
		return "TOCA UNA BATERÍA" if Ui.tactil else "FLECHAS Y %s: ELEGIR" % Mando.tecla("horquilla")
	if Ui.tactil:
		return "TOCA LA LLAVE   ·   DESLIZA LA PUERTA   ·   ARRASTRA EL ENCHUFE"
	return "%s: LLAVE   ·   ARRIBA Y ABAJO: PUERTA   ·   A LOS LADOS: ENCHUFE" % Mando.tecla("horquilla")


## La primera vez, un cartel corto en cada paso.
func _paso() -> String:
	var c := cambio
	var boton := "pulsado" if Ui.tactil else Mando.tecla("horquilla")
	if c.donde == CambioBateria.Donde.ELEGIR and not c.cargando:
		return "Enchufa la gastada a su cargador: " + ("tócala" if Ui.tactil else "flechas y " + boton)
	if c.donde == CambioBateria.Donde.ELEGIR:
		return "Elige una batería cargada" + ("" if Ui.tactil else ": flechas y " + boton)
	if c.empujando():
		var para: String = {CambioBateria.Donde.TORO: "entrar con el otro toro", CambioBateria.Donde.SACAR: "sacarla", CambioBateria.Donde.METER: "meterla"}[c.donde]
		return "Mantén %s para %s. Suelta antes de la marca" % [boton, para]
	if not c.nueva:
		if c.llave:
			return "Toca la llave para quitar el contacto" if Ui.tactil else "Quita la llave con " + boton
		if not c.puerta:
			return "Abre la puerta lateral: " + ("desliza hacia arriba" if Ui.tactil else "flecha arriba")
		return "Desconecta el enchufe: " + ("arrástralo a la derecha" if Ui.tactil else "flecha derecha")
	if not c.enchufada:
		return "Une los enchufes: " + ("arrastra a la izquierda" if Ui.tactil else "flecha izquierda")
	if c.puerta:
		return "Cierra la puerta: " + ("desliza hacia abajo" if Ui.tactil else "flecha abajo")
	return "Da el contacto: " + ("toca la llave" if Ui.tactil else boton)


func _explicar() -> void:
	var dice := _paso() if _explica and _jugando else ""
	if dice == _dice:
		return
	_quitar_cartel()
	_dice = dice
	if dice != "":
		_cartel = Cartel.new(dice)
		_escena.add_child(_cartel)
		_cartel.position = Vector2(236, 90)


func _quitar_cartel() -> void:
	_dice = ""
	if is_instance_valid(_cartel):
		_cartel.queue_free()
	_cartel = null


func _avisar(cual: String) -> void:
	_ver_aviso = 4.0
	_aviso.text = EXPLICA[cual]
	_aviso.add_theme_color_override("font_color", Ui.ROJO)


func _al_fallar(cual: String) -> void:
	_avisar(cual)
	_soltar_todo()
	match cual:
		"chispazo":
			_ver_chispas = 0.7
			Sonido.sonar("cajas_rotas", -6)
		"golpe":
			Sonido.sonar("palet_suelto")
			var t := _escena.create_tween()
			for i in 6:
				t.tween_property(_escena, "position:x", _escena.position.x + (8 if i % 2 else -8), 0.04)
			t.tween_property(_escena, "position:x", _escena.position.x, 0.04)
		_:
			Sonido.sonar("frenada", -10)


# --- Jugar -------------------------------------------------------------------

func _process(delta: float) -> void:
	if not _jugando:
		return
	_ver_aviso -= delta
	_ver_chispas -= delta
	_tecla = _tecla and Input.is_action_pressed("horquilla")
	var antes := cambio.donde
	cambio.mover(_empuja or _tecla, delta)
	if cambio.donde != antes:
		Sonido.sonar("palet_colocado", -4)
		_soltar_todo()
	_dibujar()


func _soltar_todo() -> void:
	_empuja = false
	_tecla = false
	_dedo = -1
	_tira = 0.0


func _tocar_llave() -> void:
	cambio.tocar_llave()
	Sonido.sonar("palet_suelto", -12)
	if cambio.hecho:
		_ganar()


func _puerta(abrir: bool) -> void:
	if cambio.puerta != abrir:
		cambio.mover_puerta(abrir)
		Sonido.sonar("palet_suelto", -6)


func _enchufe(unir: bool) -> void:
	var antes := cambio.enchufada
	cambio.mover_enchufe(unir)
	if cambio.enchufada != antes:
		Sonido.sonar("palet_colocado", -8)


## Con la gastada, la enchufa. Con las otras, la coge.
func _elegir(cual: int) -> void:
	if cual == 3:
		cambio.enchufar_gastada()
	else:
		cambio.elegir(cual)
	Sonido.sonar("palet_colocado", -8)


func _input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		pausar()
		return
	if not _jugando or evento is InputEventJoypadMotion and not _empujon(evento):
		return
	var eligiendo := cambio.donde == CambioBateria.Donde.ELEGIR
	if evento is InputEventScreenTouch:
		if evento.pressed and _dedo < 0 and not _pausa.get_global_rect().has_point(evento.position):
			_tocar(evento.index, evento.position - _escena.global_position)
		elif not evento.pressed and evento.index == _dedo:
			_soltar_todo()
	elif evento is InputEventScreenDrag and evento.index == _dedo and not _empuja:
		_arrastrar(evento.position - _escena.global_position - _desde)
	elif evento.is_action_pressed("horquilla"):
		if eligiendo:
			_elegir(_senalada)
		elif cambio.empujando():
			_tecla = true
		else:
			_tocar_llave()
	elif evento.is_action_pressed("izquierda") or evento.is_action_pressed("derecha"):
		var derecha := evento.is_action_pressed("derecha")
		if eligiendo:
			_senalada = clampi(_senalada + (1 if derecha else -1), 0, 3)
		else:
			_enchufe(not derecha)
	elif evento.is_action_pressed("arriba") or evento.is_action_pressed("abajo"):
		_puerta(evento.is_action_pressed("arriba"))


## La palanca del mando cuenta una vez por empujón: avisa muchas veces mientras se mueve y,
## si está descentrada, también en reposo.
func _empujon(evento: InputEventJoypadMotion) -> bool:
	var a := absf(evento.axis_value)
	if a < 0.3 or a > 0.6:
		var antes: bool = _palancas.get(evento.axis, false)
		_palancas[evento.axis] = a > 0.6
		return a > 0.6 and not antes
	return false


func _tocar(dedo: int, donde: Vector2) -> void:
	if cambio.donde == CambioBateria.Donde.ELEGIR:
		for i in 4:
			if Rect2((CARGADAS + [GASTADA])[i] - Vector2(74, 125), Vector2(148, 225)).has_point(donde):
				_elegir(i)
				return
		return
	_dedo = dedo
	_desde = donde
	if cambio.empujando():
		_empuja = true
	elif Rect2(_llave.position - Vector2(62, 56), Vector2(124, 112)).has_point(donde):
		_tocar_llave()


## Lo primero que se arrastra decide: de lado, el enchufe; arriba o abajo, la puerta.
func _arrastrar(d: Vector2) -> void:
	if cambio.puerta and absf(d.x) > absf(d.y):
		_tira = clampf(d.x, 0, DESLIZA) if cambio.enchufada else clampf(d.x, -SEPARADOS, 0)
	if maxf(absf(d.x), absf(d.y)) < DESLIZA:
		return
	_dedo = -1
	_tira = 0.0
	if absf(d.x) > absf(d.y):
		_enchufe(d.x < 0)
	else:
		_puerta(d.y < 0)


# --- Final -------------------------------------------------------------------

func _ganar() -> void:
	_jugando = false
	_dibujar()
	_quitar_cartel()
	_pausa.visible = false
	Guardado.escribir("bateria_explicada", true, false)
	_explica = false
	Sonido.sonar("record")
	estrellas = cambio.estrellas()
	var tiembla := _toro.create_tween()
	for i in 8:
		tiembla.tween_property(_toro, "position:x", TORO.x + (3 if i % 2 else -3), 0.06)
	tiembla.tween_property(_toro, "position:x", TORO.x, 0.06)
	var filas := [["Tiempo", "%.1f s" % cambio.tiempo, "icono_tiempo"], ["Fallos", str(cambio.fallos), "icono_caja_rota"]]
	var batido := false
	if reto:
		var record: float = Guardado.leer("record_bateria")
		batido = record == 0.0 or cambio.tiempo < record
		if batido:
			record = snappedf(cambio.tiempo, 0.1)
			Guardado.escribir("record_bateria", record, false)
		filas.append(["Récord", "%.1f s" % record, "icono_trofeo"])
	else:
		Guardado.escribir("bateria", 1.0, false)
		if not Cortos.activo:  # ya se ha hecho en la sala de máquinas: cuenta como la de esta ronda
			Cortos.anotar("bateria")
		Guardado.escribir("bateria_cargando", cambio.cargando, false)
		Guardado.escribir("bateria_dura", Ajustes.BATERIA_PREMIO if estrellas == 3 else 1.0, false)
		Guardado.sumar("meritos", Ajustes.BATERIA_MERITOS)
		Partida.apuntar("Batería cambiada", Ajustes.BATERIA_EUROS[estrellas])
		filas.append(["Al cobrar", "+" + Ui.euros(Ajustes.BATERIA_EUROS[estrellas]), "icono_moneda"])
		filas.append(["Méritos", "+%d" % Ajustes.BATERIA_MERITOS, "icono_trofeo"])
		if estrellas == 3:
			filas.append(["La batería durará", "un 50 % más", "bateria_verde"])
	Guardado.guardar()
	await get_tree().create_timer(1.0).timeout
	var frase := FRASE_BIEN if estrellas == 3 else (FRASE_CHISPAZO if cambio.chispazos else {})
	if frase and not Partida.propio():
		var d := Dialogo.new([frase])
		_raiz.add_child(d)
		await d.terminado
		d.queue_free()
	var botones := [["SEGUIR", func() -> void: acabada.emit()]]
	if reto:
		botones = Probar.al_acabar([["OTRA VEZ", _otra_vez]] + botones)
	else:
		botones = Probar.al_pausar(botones)
	_cuadro = Ui.cuadro(_raiz, "¡NUEVO RÉCORD!" if batido else "¡BATERÍA CAMBIADA!", filas, botones, estrellas, false)


func _otra_vez() -> void:
	_pausa.visible = true
	empezar()


func pausar() -> void:
	if _jugando:
		_jugando = false
		_soltar_todo()
		_cuadro = Pausa.cuadro(self, _raiz, pausar, [], true, reto)
	elif is_instance_valid(_cuadro) and _pausa.visible:
		_cuadro.queue_free()
		_jugando = true


func al_comprar(id: String) -> void:
	if get_parent().has_method("al_comprar"):
		get_parent().al_comprar(id)


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_PAUSED and _jugando:
		pausar()
