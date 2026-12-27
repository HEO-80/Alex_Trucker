extends Control
## Marcha atrás: meter el camión de culo en el muelle. Sale al llegar en algunos pedidos
## y, después, como reto suelto. Los giros y los choques están en patio.gd.

enum { AYUDA, CONDUCE, PAUSA, FIN }

const OLE := [{"nombre": "JEFE", "cara": "jefe_cara_sonriente", "texto": "¡Olé! Ni yo lo hago mejor."}]
const TOMBOLA := [{"nombre": "JEFE", "cara": "jefe_cara_furioso", "tipo": "grito", "texto": "¡¿Dónde te dieron el carné, en una tómbola?!"}]
const DICE := {"": "", "dale": "¡Dale, dale!", "derecha": "¡A la derecha!", "izquierda": "¡A la izquierda!", "para": "¡Para, para!", "sal": "¡Sal y otra vez!"}
const SUELO_MUELLE := 177.0  ## Donde pisan los obreros, fuera del alcance del camión

static var reto_de := 0  ## Reto suelto: el nivel. Cuenta para el récord y no cuesta dinero

var estado := AYUDA
var patio: Patio
var tiempo := 0.0

var _cual: int
var _reto: bool
var _rotas := 0
var _panel: Control
var _mundo := Node2D.new()
var _cosas := {}  # el dibujo de cada cosa del patio
var _camion := Sprite2D.new()
var _verde := Polygon2D.new()
var _lineas: Array[Line2D] = []
var _obrero := Sprite2D.new()
var _dice: Label
var _que_dice := ""
var _risas := Sprite2D.new()
var _camara := Camera2D.new()
var _interfaz := Control.new()
var _volante := Volante.new()
var _pedales := {}
var _btn_pausa: Button
var _btn_otro: Button
var _maniobras: Contador
var _golpes: Contador
var _aviso: Label
var _s_aviso := 0.0
var _s_dice := 0.0
var _s_pitido := 0.0
var _s_dentro := 0.0
var _tiembla := 0.0
var _motor: AudioStreamPlayer


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_reto = reto_de > 0 and not Probar.activa
	_cual = reto_de if _reto else (Probar.patio() if Probar.patio() else Partida.patio())
	if not Ajustes.APARCAR.has(_cual):
		_cual = 2
	reto_de = 0
	Sonido.tocar("almacen")
	add_child(_mundo)
	_mundo.add_child(_camara)
	_camara.position = Vector2(640, 360)
	_camara.make_current()
	_motor = Sonido.bucle(self, "motor_camion")
	_montar_interfaz()
	_empezar()


# --- Lo que se ve ------------------------------------------------------------

func _dibujo(imagen: String, sitio: Vector2, giro := 0.0, escala := 0.5) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/sprites/%s.png" % imagen)
	s.position = sitio
	s.rotation = giro
	s.scale = Vector2.ONE * escala
	_mundo.add_child(s)
	return s


func _montar_patio() -> void:
	for h in _mundo.get_children():
		if h != _camara:
			h.free()
	# Repetido en espejo alrededor, para las pantallas más anchas o más altas
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			var f := Sprite2D.new()
			f.texture = load("res://assets/fondos/patio.png")
			f.scale = Vector2.ONE / 1.5
			f.position = Vector2(640 + x * 1280, 360 + y * 720)
			f.flip_h = x != 0
			f.flip_v = y != 0
			_mundo.add_child(f)
	_verde = Polygon2D.new()
	var m := Patio.MEDIA_PLAZA - 4
	_verde.polygon = [Vector2(-m, 0), Vector2(m, 0), Vector2(m, 246), Vector2(-m, 246)]
	_verde.position = Vector2(patio.plaza, Patio.MUELLE)
	_verde.color = Color(0.3, 1.0, 0.35, 0.35)
	_mundo.add_child(_verde)
	_lineas.clear()
	for i in 2:
		var l := Line2D.new()
		l.width = 5
		l.default_color = Color(1.0, 0.9, 0.2, 0.85)
		_mundo.add_child(l)
		_lineas.append(l)
	_cosas.clear()
	for c in patio.cosas:
		if c.que != "muro":
			_cosas[c.sitio] = _dibujo("patio_" + c.que, c.sitio, c.ang)
	_camion = _dibujo("patio_blanco", patio.pos)
	_obrero = _persona("obrero_llama", patio.plaza - 121, 92)
	_risas = _persona("obreros_rien", patio.plaza + (121 if patio.plaza < 1000 else -363), 112)
	_risas.visible = false
	if nivel().get("jefe", false):
		_persona("jefe_frente", patio.plaza - 242, 104)


## De pie en el muelle, con esa altura en pantalla.
func _persona(imagen: String, x: float, alto: float) -> Sprite2D:
	var s := _dibujo(imagen, Vector2.ZERO)
	_cambiar(s, imagen, x, alto)
	return s


func _cambiar(s: Sprite2D, imagen: String, x: float, alto: float) -> void:
	s.texture = load("res://assets/sprites/%s.png" % imagen)
	s.scale = Vector2.ONE * alto / s.texture.get_height()
	s.position = Vector2(x, SUELO_MUELLE - alto / 2)


func nivel() -> Dictionary:
	return Ajustes.APARCAR[_cual]


func _montar_interfaz() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	_interfaz.mouse_filter = MOUSE_FILTER_IGNORE
	capa.add_child(_interfaz)
	Ui.ajustar_a_zona_segura(_interfaz)
	_interfaz.add_child(_volante)
	_volante.set_anchors_preset(PRESET_BOTTOM_LEFT)
	_volante.offset_left = 10
	_volante.offset_right = 220
	_volante.offset_top = -220
	_volante.offset_bottom = -10
	_pedales = {"atras": BotonTactil.crear("abajo", Vector2(140, 140)), "adelante": BotonTactil.crear("arriba", Vector2(140, 140))}
	_pedales.atras.poner_en(_interfaz, 1.0, Vector2(-310, -152))
	_pedales.adelante.poner_en(_interfaz, 1.0, Vector2(-155, -152))
	_pedales.atras.letrero("ATRÁS")
	_pedales.adelante.letrero("ADELANTE")
	_maniobras = Contador.new("volante", 128)
	_maniobras.position = Vector2(4, 4)
	_interfaz.add_child(_maniobras)
	_golpes = Contador.new("patio_cono", 128)
	_golpes.position = Vector2(140, 4)
	_interfaz.add_child(_golpes)
	# Lo que dice el obrero, arriba en medio: junto a él lo taparían los marcadores
	_dice = Ui.texto("", 50, Ui.AMARILLO, 16)
	_dice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interfaz.add_child(_dice)
	_dice.set_anchors_preset(PRESET_CENTER_TOP)
	_dice.offset_left = -300
	_dice.offset_right = 270
	_dice.offset_top = 6
	_aviso = Ui.texto("", 44, Ui.ROJO, 14)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interfaz.add_child(_aviso)
	_aviso.set_anchors_preset(PRESET_CENTER_BOTTOM)
	_aviso.offset_left = -300
	_aviso.offset_right = 300
	_aviso.offset_top = -80
	_btn_pausa = Ui.boton_icono("icono_pausa")
	_btn_pausa.focus_mode = FOCUS_NONE
	_btn_pausa.pressed.connect(_pausar)
	_interfaz.add_child(_btn_pausa)
	_btn_pausa.set_anchors_preset(PRESET_TOP_RIGHT)
	_btn_pausa.offset_left = -112
	_btn_pausa.offset_right = -16
	_btn_pausa.offset_top = 10
	_btn_pausa.offset_bottom = 106


	if _reto:
		return
	_btn_otro = Ui.boton("QUE LO\nAPARQUE OTRO", 230)
	_btn_otro.custom_minimum_size.y = 96
	_btn_otro.add_theme_font_size_override("font_size", 26)
	_btn_otro.focus_mode = FOCUS_NONE
	_btn_otro.pressed.connect(_preguntar_otro)
	_interfaz.add_child(_btn_otro)
	_btn_otro.set_anchors_preset(PRESET_TOP_RIGHT)
	_btn_otro.offset_left = -356
	_btn_otro.offset_right = -126
	_btn_otro.offset_top = 10
	_btn_otro.offset_bottom = 106


# --- Antes de empezar --------------------------------------------------------

func _empezar() -> void:
	patio = Patio.new(nivel())
	if Partida.tiene("direccion") and not _reto:
		patio.rapidez = Ajustes.DIRECCION_VOLANTE
	tiempo = 0.0
	_rotas = 0
	if not _reto and not Probar.activa:  # lo que ya llevaba si se salió a medias
		var m: Array = Guardado.leer("aparcar_medias")
		patio.golpes = int(m[0])
		patio.maniobras = int(m[1])
		tiempo = m[2]
		_rotas = int(m[3])
	_montar_patio()
	_s_dentro = 0.0
	_aviso.text = ""
	_poner_dice("")
	_pintar(0)
	_jugando(false)
	estado = AYUDA
	var texto := "OBJETIVO: mete el camión de culo en la plaza verde,\nrecto y pegado al muelle, sin rozar nada."
	_panel = Ayuda.mostrar(_interfaz, "MARCHA ATRÁS", texto, _controles(), "SEGUIR" if _primera() else "EMPEZAR", _segundo_cartel)


func _primera() -> bool:
	return Probar.activa or not Guardado.leer("aparcar_jugada")


func _segundo_cartel() -> void:
	_panel.queue_free()
	if not _primera():
		_arrancar()
		return
	_panel = Ayuda.mostrar(_interfaz, "CÓMO SE HACE", "Entra, ponte de lado y ve hacia atrás girando.\nMarcha atrás, el culo se va hacia el lado del volante\ny el morro, hacia el otro. Hazle caso al obrero.\nPuedes ir adelante y atrás las veces que quieras.", [], "EMPEZAR", func() -> void:
		_panel.queue_free()
		_arrancar())


func _controles() -> Array:
	if Ui.tactil:
		return [[["VOLANTE"], "A la izquierda: gíralo con el dedo"], [["arriba", "abajo"], "A la derecha: adelante y atrás"]]
	return [[["izquierda", "derecha"], "Girar el volante"], [["arriba"], "Adelante"], [["abajo"], "Marcha atrás"], [[Mando.tecla("pausa")], "Pausa. Ahí está \"Que lo aparque otro\""]]


func _arrancar() -> void:
	estado = CONDUCE
	_jugando(true)


func _jugando(si: bool) -> void:
	_volante.soltar()
	_volante.visible = si
	for b: BotonTactil in _pedales.values():
		b.soltar()
		b.visible = si
	_btn_pausa.visible = si
	if _btn_otro:
		_btn_otro.visible = si


# --- Conducir ----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if estado != CONDUCE:
		return
	var pedal := roundi(Input.get_axis("abajo", "arriba")) + int(_pedales.adelante.pulsado) - int(_pedales.atras.pulsado)
	var giro := _volante.valor if _volante.agarrado else Input.get_axis("izquierda", "derecha")
	avanzar(clampi(pedal, -1, 1), giro, delta)


func avanzar(pedal: int, giro: float, delta: float) -> void:
	var antes := patio.maniobras
	patio.mover(pedal, giro, delta)
	tiempo += delta
	for que in patio.pasa:
		_golpear(que)
	if patio.maniobras != antes:
		_guardar_medias()
	_s_dice -= delta
	if _s_dice <= 0:
		_s_dice = 0.2
		_poner_dice(patio.indicacion())
	_pitar(delta)
	_risas.visible = patio.maniobras >= Ajustes.APARCAR_RISAS
	_s_aviso -= delta
	if _s_aviso < 0:
		_aviso.text = ""
	_s_dentro = _s_dentro + delta if patio.aparcado() else 0.0
	if _s_dentro > 0.35:
		_acabar(false)


func _golpear(que: String) -> void:
	Sonido.sonar("palet_suelto" if que == "cono" else "cajas_rotas")
	_tiembla = 0.4 if que == "cono" else 1.0
	_aviso.text = "¡CUIDADO!"
	_s_aviso = 1.0
	if que == "cono":
		for c in patio.cosas:
			if c.tirado and c.has("hacia"):
				var t := create_tween().set_parallel()
				t.tween_property(_cosas[c.sitio], "position", c.sitio + c.hacia * 70, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
				t.tween_property(_cosas[c.sitio], "rotation", 5.0, 0.4)
				c.erase("hacia")
	if not _reto and not Probar.activa and not Guardado.leer("carga").is_empty():
		var carga := CargaViaje.new(Guardado.leer("carga"))
		_rotas += carga.sacudir(Ajustes.APARCAR_SACUDE) if que == "cono" else carga.golpear(Ajustes.APARCAR_SACUDE)
		Guardado.escribir("carga", carga.carga, false)
		carga.free()
	_guardar_medias()


func _guardar_medias() -> void:
	if not _reto and not Probar.activa:
		Guardado.escribir("aparcar_medias", [float(patio.golpes), float(patio.maniobras), tiempo, float(_rotas)])


func _poner_dice(que: String) -> void:
	_que_dice = que
	_dice.text = DICE[que]
	_dice.add_theme_color_override("font_color", Ui.ROJO if que == "para" else (Ui.VERDE if que == "dale" else Ui.AMARILLO))
	_cambiar(_obrero, "obrero_alto" if que in ["para", "sal"] else "obrero_llama", patio.plaza - 121, 92)
	_obrero.flip_h = false


## Pita al ir atrás, más deprisa cuanto más cerca hay algo.
func _pitar(delta: float) -> void:
	_s_pitido -= delta
	if patio.v < -4 and _s_pitido <= 0:
		_s_pitido = lerpf(0.32, 1.0, clampf(patio.hueco_atras() / 130.0, 0, 1))
		Sonido.sonar("pitido", -8)


func _process(delta: float) -> void:
	_tiembla = move_toward(_tiembla, 0, delta * 3)
	_camara.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 8 * _tiembla
	_motor.volume_linear = move_toward(_motor.volume_linear, 0.35 if estado == CONDUCE else 0.0, delta * 2)
	_motor.pitch_scale = 0.8 + 0.4 * absf(patio.v) / Ajustes.APARCAR_VELOCIDAD[0]
	_pintar(delta)


func _pintar(_delta: float) -> void:
	_camion.position = patio.pos + Vector2.from_angle(patio.ang) * Patio.AL_CENTRO
	_camion.rotation = patio.ang
	_verde.color.a = 0.28 + 0.1 * sin(Time.get_ticks_msec() / 220.0)
	_volante.pintar(patio.volante)
	for b: BotonTactil in _pedales.values():
		b.pintar(false)
		b.modulate.a = minf(b.modulate.a, 0.75)  # debajo puede estar el camión
	_maniobras.poner(str(patio.maniobras))
	_golpes.poner(str(patio.golpes))
	_golpes.color(Ui.ROJO if patio.golpes else Color.WHITE)
	var l: Array = patio.lineas() if nivel().lineas and estado == CONDUCE else []
	for i in 2:
		_lineas[i].points = l[i] if l else PackedVector2Array()
	if _que_dice in ["dale", "derecha", "izquierda"]:
		_obrero.position.y = SUELO_MUELLE - 46 - 3 * absf(sin(Time.get_ticks_msec() / 120.0))
	if _risas.visible:
		_risas.position.y = SUELO_MUELLE - 56 - 3 * absf(sin(Time.get_ticks_msec() / 90.0))


# --- Final -------------------------------------------------------------------

## `otro`: se ha pagado para que lo aparquen.
func _acabar(otro: bool) -> void:
	estado = FIN
	_jugando(false)
	_poner_dice("")
	Guardado.escribir("aparcar_jugada", true, false)
	var e := 0 if otro else patio.estrellas(tiempo)
	var batido := false
	if not otro:
		var records: Dictionary = Guardado.leer("record_aparcar")
		var r: Array = records.get(str(_cual), [])
		batido = r.is_empty() or e > r[0] or (e == r[0] and patio.maniobras < r[1])
		if batido:
			records[str(_cual)] = [float(e), float(patio.maniobras)]
		Sonido.sonar("record" if e == 3 else "palet_colocado")
	if not _reto:
		Partida.acabar_aparcar(patio.golpes, _rotas, otro)
	Guardado.guardar()
	if otro:
		patio.pos = Vector2(patio.plaza, Patio.MUELLE + 38)
		patio.ang = Patio.SUR
		patio.v = 0.0
	else:
		await get_tree().create_timer(0.7).timeout
		var habla := OLE if patio.golpes == 0 and patio.maniobras <= 1 else (TOMBOLA if patio.golpes > Ajustes.APARCAR_BRONCA else [])
		if habla and not Partida.propio():
			var d := Dialogo.new(habla)
			_interfaz.add_child(d)
			await d.terminado
			d.queue_free()
	var filas := [["Maniobras", str(patio.maniobras), "volante"], ["Golpes", str(patio.golpes), "patio_cono"],
		["Tiempo", "%.1f s" % tiempo, "icono_tiempo"], ["Torcido", "%d°" % roundi(patio.torcido()), "patio_blanco"]]
	if _rotas:
		filas.append(["Cajas rotas al aparcar", str(_rotas), "patio_palet"])
	var cuesta := patio.golpes * Ajustes.APARCAR_EUROS_GOLPE + (Ajustes.APARCAR_EUROS_OTRO if otro else 0.0)
	if otro:
		filas = [["Te lo ha aparcado otro", "", "patio_blanco"]]
	if cuesta and not _reto:
		filas.append(["Se descuenta al cobrar", "-" + Ui.euros(cuesta), "icono_billetes"])
	var botones := [["OTRA VEZ", _otra], ["RETOS", _a_retos]] if _reto else Probar.al_acabar([["A DESCARGAR", func() -> void: Partida.continuar(get_tree())]])
	_panel = Ui.cuadro(_interfaz, "¡NUEVO RÉCORD!" if batido and _reto else "¡APARCADO!", filas, botones, -1 if otro else e, false)


func _otra() -> void:
	_panel.queue_free()
	_empezar()


func _a_retos() -> void:
	get_tree().change_scene_to_file("res://escenas/retos.tscn")


# --- Pausa -------------------------------------------------------------------

func _pausar() -> void:
	if estado == CONDUCE:
		estado = PAUSA
		_jugando(false)
		var botones := [["CONTINUAR", _pausar]]
		if _reto:
			botones.append(["DESDE EL PRINCIPIO", _otra])
		else:
			botones.append(["QUE LO APARQUE OTRO (%s)" % Ui.euros(Ajustes.APARCAR_EUROS_OTRO), func() -> void:
				_panel.queue_free()
				_acabar(true)])
		botones.append(["MENÚ", func() -> void: get_tree().change_scene_to_file("res://escenas/menu.tscn")])
		_panel = Ui.cuadro(_interfaz, "PAUSA", [], Probar.al_pausar(botones))
	elif estado == PAUSA:
		_panel.queue_free()
		estado = CONDUCE
		_jugando(true)


func _preguntar_otro() -> void:
	if estado != CONDUCE:
		return
	estado = PAUSA
	_jugando(false)
	_panel = Ui.cuadro(_interfaz, "¿QUE LO APARQUE OTRO?", [["Se descuenta al cobrar", "-" + Ui.euros(Ajustes.APARCAR_EUROS_OTRO), "icono_billetes"]], [["SÍ", func() -> void:
		_panel.queue_free()
		_acabar(true)], ["NO", _pausar]], -1, false)


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausa"):
		_pausar()


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_PAUSED and estado == CONDUCE:
		_pausar()
