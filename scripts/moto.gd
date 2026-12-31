extends Control
## El paquete urgente: una contrarreloj en moto por el campo. Es el pedido 7 y, después,
## un reto suelto. La moto se calcula en motorista.gd y el camino está en pista_moto.gd.

enum { HABLAN, AYUDA, CORRE, PAUSA, FIN }

const LINEAS := [
	{"nombre": "JEFE", "cara": "jefe_cara_furioso", "tipo": "grito", "texto": "¡Alex! Pedido urgentísimo. Tiene que estar allí ya."},
	{"nombre": "ALEX", "cara": "alex_cara_seguro", "texto": "Voy arrancando el camión."},
	{"nombre": "JEFE", "cara": "jefe_cara_furioso", "texto": "¿El camión? ¡Si es un paquete! ¿Tú sabes lo que gasta ese trasto?"},
	{"nombre": "JEFE", "cara": "jefe_cara_serio", "texto": "Coge la moto y tira por los caminos. Y como me lo abolles, lo pagas."},
	{"nombre": "ALEX", "cara": "alex_cara_asustado", "tipo": "piensa", "texto": "¿Esa moto anda?"},
]
const FINAL := [{"nombre": "JEFE", "cara": "jefe_cara_sonriente", "texto": "¿Ves? Y sin gastar en gasoil."}]
const RUEDA := Vector2(47.6, -17.5)  ## Del centro de la moto a la rueda de delante
const CADA_FANTASMA := 6  ## Pasos entre dos fotos de la silueta: 10 por segundo

static var desde_menu := false  ## Reto suelto: cuenta para el récord y no da dinero

var estado := HABLAN
var moto: Motorista
var tiempo := 0.0  ## Lo que se lleva
var _panel: Control

var _pista := PistaMoto.new()
var _mundo := Node2D.new()
var _suelo: SueloMoto
var _camara := Camera2D.new()
var _dibujo := Node2D.new()
var _cuerpo := Sprite2D.new()
var _ruedas: Array[Sprite2D] = []
var _caida := Sprite2D.new()
var _fantasma := Node2D.new()
var _cinta: Array = []  # la carrera de ahora: x, y y ángulo cada poco
var _mejor: Array = []  # la mejor
var _fondo: TextureRect
var _interfaz := Control.new()
var _botones := {}
var _btn_pausa: Button
var _cuenta: Label
var _aviso: Label
var _paquete: TextureRect
var _golpes: Array[Panel] = []
var _falta: Contador
var _reto: bool
var _limite := Ajustes.MOTO_TIEMPO  ## Segundos para llegar. Menos en cada vuelta
var _pasos := 0
var _s_aviso := 0.0
var _tiembla := 0.0
var _ultimo_pitido := 99
var _motor: AudioStreamPlayer
var _agachada := 0.0  # se hunde un poco al caer


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_reto = desde_menu and not Probar.activa
	if not _reto:
		_limite -= Ajustes.MOTO_MENOS[Vueltas.grado(int(Guardado.leer("pedido")))]
	desde_menu = false
	Sonido.tocar("carretera")
	_montar_fondo()
	add_child(_mundo)
	_suelo = SueloMoto.new(_pista)
	_mundo.add_child(_suelo)
	# La meta
	var meta := Sprite2D.new()
	meta.texture = load("res://assets/sprites/tienda_almacen.png")
	meta.position = Vector2(_pista.largo + 260, PistaMoto.alto(_pista.vias[0], _pista.largo + 260) - meta.texture.get_height() / 2.0 + 24)
	_mundo.add_child(meta)
	_mundo.move_child(meta, 0)
	_montar_moto(_fantasma)
	_fantasma.modulate = Color(0.75, 0.9, 1.0, 0.4)
	_mundo.add_child(_fantasma)
	_montar_moto(_dibujo)
	_mundo.add_child(_dibujo)
	_cuerpo = _dibujo.get_child(2)
	_ruedas.assign([_dibujo.get_child(0), _dibujo.get_child(1)])
	_caida.texture = load("res://assets/sprites/moto_caida.png")
	_caida.scale = Vector2.ONE * 0.62
	_caida.offset.y = -_caida.texture.get_height() / 2.0 + 8
	_caida.z_index = 3
	_mundo.add_child(_caida)
	_mundo.add_child(_camara)
	_camara.make_current()
	_motor = Sonido.bucle(self, "motor_toro")
	_montar_interfaz()
	_empezar()


## El campo se repite en espejo, para que no se note el corte, y va más despacio.
func _montar_fondo() -> void:
	var capa := CanvasLayer.new()
	capa.layer = -1
	add_child(capa)
	_fondo = TextureRect.new()
	_fondo.texture = load("res://assets/fondos/campo.png")
	_fondo.mouse_filter = MOUSE_FILTER_IGNORE
	var s := Shader.new()
	s.code = "shader_type canvas_item;
uniform float corre = 0.0;
uniform float aspecto = 1.0;
void fragment() {
	float x = mod(UV.x * aspecto + corre, 2.0);
	COLOR = texture(TEXTURE, vec2(x > 1.0 ? 2.0 - x : x, UV.y));
}"
	var m := ShaderMaterial.new()
	m.shader = s
	_fondo.material = m
	_fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fondo.stretch_mode = TextureRect.STRETCH_SCALE
	capa.add_child(_fondo)
	_fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _montar_moto(donde: Node2D) -> void:
	donde.z_index = 2
	for lado: float in [-1.0, 1.0]:
		var r := Sprite2D.new()
		r.texture = load("res://assets/sprites/moto_rueda.png")
		r.scale = Vector2.ONE * 0.5
		r.position = RUEDA * Vector2(lado, 1)
		donde.add_child(r)
	var c := Sprite2D.new()
	c.texture = load("res://assets/sprites/moto_llano.png")
	c.scale = Vector2.ONE * 0.5
	c.position.y = -43
	donde.add_child(c)


func _montar_interfaz() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	_interfaz.mouse_filter = MOUSE_FILTER_IGNORE
	capa.add_child(_interfaz)
	Ui.ajustar_a_zona_segura(_interfaz)
	_botones = {"atras": BotonTactil.crear("izquierda"), "delante": BotonTactil.crear("derecha"),
		"freno": BotonTactil.crear("icono_frenar"), "gas": BotonTactil.crear("arriba", Vector2(150, 150))}
	_botones.atras.poner_en(_interfaz, 0.0, Vector2(12, -130))
	_botones.delante.poner_en(_interfaz, 0.0, Vector2(150, -130))
	_botones.freno.poner_en(_interfaz, 1.0, Vector2(-300, -130))
	_botones.gas.poner_en(_interfaz, 1.0, Vector2(-162, -162))
	_cuenta = Ui.texto("", 84, Color.WHITE, 18)
	_cuenta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interfaz.add_child(_cuenta)
	_cuenta.set_anchors_preset(PRESET_CENTER_TOP)
	_cuenta.offset_left = -200
	_cuenta.offset_right = 200
	_cuenta.offset_top = -4
	_aviso = Ui.texto("", 44, Ui.AMARILLO, 14)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interfaz.add_child(_aviso)
	_aviso.set_anchors_preset(PRESET_CENTER_TOP)
	_aviso.offset_left = -400
	_aviso.offset_right = 400
	_aviso.offset_top = 104
	_falta = Contador.new("flecha_ruta", 210)
	_falta.position = Vector2(4, 4)
	_interfaz.add_child(_falta)
	_paquete = Ui.imagen("paquete", Vector2(76, 76))
	_interfaz.add_child(_paquete)
	_paquete.position = Vector2(8, 68)
	for i in Ajustes.MOTO_GOLPES:
		var g := Panel.new()
		g.mouse_filter = MOUSE_FILTER_IGNORE
		g.size = Vector2(30, 30)
		g.position = Vector2(92 + i * 38, 92)
		_interfaz.add_child(g)
		_golpes.append(g)
	_btn_pausa = Ui.boton_icono("icono_pausa")
	_btn_pausa.focus_mode = FOCUS_NONE
	_btn_pausa.pressed.connect(_pausar)
	_interfaz.add_child(_btn_pausa)
	_btn_pausa.set_anchors_preset(PRESET_TOP_RIGHT)
	_btn_pausa.offset_left = -112
	_btn_pausa.offset_right = -16
	_btn_pausa.offset_top = 10
	_btn_pausa.offset_bottom = 106


# --- Antes de salir ----------------------------------------------------------

func _empezar() -> void:
	moto = Motorista.new(_pista)
	for i in 60:  # asentada en el suelo
		moto.mover(false, true, 0, 1 / 60.0)
	tiempo = 0.0
	_pasos = 0
	_cinta = []
	_mejor = Guardado.leer("moto_fantasma")
	_ultimo_pitido = 99
	_aviso.text = ""
	for b in _suelo.bichos:
		b[3] = false
		b[0].position = b[2]
		b[0].scale = Vector2.ONE * 0.5
		b[0].modulate.a = 1.0
		b[0].z_index = 1
	_camara.zoom = Vector2.ONE
	_colocar_camara(1.0)
	_pintar()
	_marcar()
	_jugando(false)
	if not _reto and not Partida.propio() and not Guardado.leer("moto_presentada"):
		estado = HABLAN
		var d := Dialogo.new(LINEAS)
		_interfaz.add_child(d)
		await d.terminado
		d.queue_free()
		Guardado.escribir("moto_presentada", true)
	estado = AYUDA
	_panel = Ayuda.mostrar(_interfaz, "EL PAQUETE URGENTE", "OBJETIVO: entrega el paquete en %d segundos.\nEn el aire, inclina la moto para caer con las dos ruedas: ganas velocidad.\nPor la rampa, rápido, se va por arriba. Al tercer golpe, el paquete se rompe.\nCABRA LOCA: en el suelo, inclina atrás para el caballito. En el aire, deja\npulsado inclinar para dar la vuelta, o frena para un tirabuzón." % int(_limite), _controles, "EMPEZAR", _salir)


func _controles() -> Array:
	if Ui.tactil:
		return [[["izquierda", "derecha"], "A la izquierda: inclinar atrás y adelante"], [["arriba"], "A la derecha: acelerar"], [["FRENAR"], "A la derecha: frenar"]]
	return [[["derecha"], "Acelerar"], [["izquierda"], "Frenar"],
		[[Mando.tecla("inclinar_izquierda"), Mando.tecla("inclinar_derecha")], "Inclinar hacia atrás y hacia delante"], [[Mando.tecla("pausa")], "Pausa"]]


func _salir() -> void:
	if is_instance_valid(_panel):
		_panel.queue_free()
	estado = CORRE
	_jugando(true)


func _jugando(si: bool) -> void:
	for b: BotonTactil in _botones.values():
		b.soltar()
		b.visible = si
	_btn_pausa.visible = si


# --- La carrera --------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if estado != CORRE:
		return
	var inclina := Input.get_axis("inclinar_izquierda", "inclinar_derecha")
	inclina = clampf(inclina + float(_botones.delante.pulsado) - float(_botones.atras.pulsado), -1, 1)
	var gas: bool = Input.is_action_pressed("derecha") or Input.is_action_pressed("horquilla") or _botones.gas.pulsado
	var freno: bool = Input.is_action_pressed("izquierda") or _botones.freno.pulsado
	avanzar(gas, freno, inclina, delta)


func avanzar(gas: bool, freno: bool, inclina: float, delta: float) -> void:
	moto.mover(gas, freno, inclina, delta)
	tiempo += Probar.pasa(delta)
	if _pasos % CADA_FANTASMA == 0:
		_cinta.append_array([roundf(moto.x), roundf(moto.y), roundf(moto.angulo * 100)])
	_pasos += 1
	for que in moto.pasa:
		_contar(que)
	_suelo.apartar(moto.x, moto.v if moto.estado == Motorista.RUEDA else moto.vel.x)
	if moto.en_charco and moto.v > 90 and _pasos % 2 == 0:
		_salpicar()
	if moto.morro > Ajustes.MOTO_CABALLITO_BIEN and _s_aviso < 0.2:
		_decir("¡CABALLITO!", Ui.AMARILLO)
		_s_aviso = 0.2
	_girar_ruedas(delta)
	_inclinar_cuerpo(inclina)
	_s_aviso -= delta
	if _s_aviso < 0:
		_aviso.text = ""
	_marcar()
	if moto.roto():
		_fallar(true)
	elif moto.estado == Motorista.LLEGA:
		_llegar()
	elif tiempo >= _limite:
		_fallar(false)


func _contar(que: String) -> void:
	match que:
		"buena":
			_decir("¡BIEN CAÍDO!", Ui.VERDE)
			Sonido.sonar("puntos", -4)
			_agachada = 1.0
			_polvo(3)
		"vuelta":
			_decir("¡VUELTA ENTERA!", Ui.AMARILLO)
			Sonido.sonar("record", -6)
		"tirabuzon":
			_decir("¡TIRABUZÓN!", Ui.AMARILLO)
			Sonido.sonar("record", -6)
		"cae":
			_decir("¡AL SUELO!", Ui.ROJO)
			Sonido.sonar("frenazo")
			_tiembla = 1.0
			_polvo(6)
		"golpe":
			_decir("¡CUIDADO CON EL PAQUETE!", Ui.ROJO)
			Sonido.sonar("cajas_rotas")
			_tiembla = 0.7
			_agachada = 1.0
		"charco":
			Sonido.sonar("liquido", -2)
		"tope":
			Sonido.sonar("palet_suelto", -6)
			_polvo(3)


func _decir(texto: String, color: Color) -> void:
	_aviso.text = texto
	_aviso.add_theme_color_override("font_color", color)
	_s_aviso = 1.1


func _polvo(cuantos: int) -> void:
	for i in cuantos:
		var h := Sprite2D.new()
		h.texture = load("res://assets/sprites/humo.png")
		h.position = Vector2(moto.x - 40 + randf_range(-30, 30), moto.y - 8)
		h.modulate = Color(0.85, 0.7, 0.5, 0.8)
		h.scale = Vector2.ONE * 0.3
		h.z_index = 3
		_mundo.add_child(h)
		var t := h.create_tween().set_parallel()
		t.tween_property(h, "position", h.position + Vector2(randf_range(-70, 10), randf_range(-50, -10)), 0.5)
		t.tween_property(h, "scale", Vector2.ONE * 0.7, 0.5)
		t.tween_property(h, "modulate:a", 0.0, 0.5)
		t.chain().tween_callback(h.queue_free)


## Barro o agua que saltan hacia atrás desde las ruedas.
func _salpicar() -> void:
	var agua: bool = moto._via.tipo == "suelo" and _pista.cosas.any(func(c: Dictionary) -> bool: return c.que == "agua" and absf(c.x - moto.x) < 130)
	for lado: float in [-1.0, 1.0]:
		var g := Sprite2D.new()
		g.texture = load("res://assets/sprites/humo.png")
		g.modulate = Color(0.45, 0.8, 1.0) if agua else Color(0.42, 0.26, 0.13)
		g.scale = Vector2.ONE * randf_range(0.1, 0.24)
		g.z_index = 3
		_mundo.add_child(g)
		var sale := Vector2(moto.x + 47 * lado, moto.y - 6)
		var va := Vector2(randf_range(-260, 60), randf_range(-420, -200)) * clampf(moto.v / 350, 0.5, 1.4)
		var t := g.create_tween()
		t.tween_method(func(s: float) -> void: g.position = sale + va * s + Vector2(0, 700 * s * s), 0.0, 0.62, 0.62)
		t.tween_callback(g.queue_free)


func _girar_ruedas(delta: float) -> void:
	var corre := moto.v if moto.estado == Motorista.RUEDA else moto.vel.x
	if moto.estado != Motorista.CAIDO:
		for r in _ruedas:
			r.rotation += corre * delta / 17.5


func _inclinar_cuerpo(inclina: float) -> void:
	var que := "moto_llano"
	if moto.morro > 0.1:
		que = "moto_atras"
	elif moto.estado == Motorista.VUELA and absf(inclina) > 0.3:
		que = "moto_atras" if inclina < 0 else "moto_delante"
	_cuerpo.texture = load("res://assets/sprites/%s.png" % que)


func _process(delta: float) -> void:
	_agachada = move_toward(_agachada, 0, delta * 5)
	_tiembla = move_toward(_tiembla, 0, delta * 2.5)
	_pintar()
	_colocar_camara(1.0 - exp(-5.0 * delta))
	var f := clampf(moto.v / Ajustes.MOTO_VELOCIDAD, 0, 1.3) if moto.estado == Motorista.RUEDA else 1.2
	_motor.volume_linear = move_toward(_motor.volume_linear, 0.5 if estado == CORRE and moto.estado != Motorista.CAIDO else 0.0, delta * 3)
	_motor.pitch_scale = 0.9 + 0.8 * f


func _pintar() -> void:
	var caido := moto.estado == Motorista.CAIDO
	_dibujo.visible = not caido
	_caida.visible = caido
	# A una rueda gira sobre la de atrás; en el aire, sobre su centro
	var pivote := Vector2(-RUEDA.x, 0) if moto.estado == Motorista.RUEDA else Vector2(0, -45)
	var gira := moto.angulo - moto.morro
	_dibujo.position = Vector2(moto.x, moto.y) + pivote.rotated(moto.angulo if moto.estado == Motorista.RUEDA else 0.0) - pivote.rotated(gira)
	_dibujo.rotation = gira
	_dibujo.scale.y = 1.0
	if moto.tirabuzon >= 0.0:
		_dibujo.scale.y = cos(moto.tirabuzon * TAU)
		_dibujo.position += Vector2(0, -45 * (1.0 - _dibujo.scale.y)).rotated(gira)
	_cuerpo.position.y = -43 + 7 * _agachada
	_caida.position = Vector2(moto.x, moto.y)
	_caida.rotation = PistaMoto.pendiente(moto._via, moto.x)
	# La silueta de la mejor carrera, entre dos de sus fotos
	var f := float(_pasos) / CADA_FANTASMA
	var i := int(f)
	_fantasma.visible = estado != HABLAN and (i + 1) * 3 + 2 < _mejor.size()
	if _fantasma.visible:
		var a := Vector2(_mejor[i * 3], _mejor[i * 3 + 1])
		var b := Vector2(_mejor[i * 3 + 3], _mejor[i * 3 + 4])
		_fantasma.position = a.lerp(b, f - i)
		_fantasma.rotation = lerp_angle(_mejor[i * 3 + 2] / 100.0, _mejor[i * 3 + 5] / 100.0, f - i)


## Mira hacia delante y se aleja en los saltos grandes.
func _colocar_camara(cuanto: float) -> void:
	var corre := moto.v if moto.estado == Motorista.RUEDA else moto.vel.x
	var altura := clampf((PistaMoto.alto(_pista.vias[0], moto.x) - moto.y) / 320.0, 0, 1) if moto.estado == Motorista.VUELA else 0.0
	var zoom := 1.0 - 0.1 * clampf(corre / Ajustes.MOTO_VELOCIDAD, 0, 1) - 0.16 * altura
	_camara.zoom = Vector2.ONE * lerpf(_camara.zoom.x, zoom, cuanto * 0.4)
	var quiere := Vector2(moto.x + 180 + corre * 0.28, moto.y - 90)
	_camara.position = Vector2(lerpf(_camara.position.x, quiere.x, 1.0 if cuanto == 1.0 else minf(1.0, cuanto * 2.2)), lerpf(_camara.position.y, quiere.y, cuanto))
	_camara.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 12 * _tiembla
	var m: ShaderMaterial = _fondo.material
	m.set_shader_parameter("corre", _camara.position.x * 0.00009)
	m.set_shader_parameter("aspecto", (size.x / maxf(size.y, 1)) / (16.0 / 9.0))


func _marcar() -> void:
	var queda := maxf(0, _limite - tiempo)
	_cuenta.text = str(ceili(queda))
	_cuenta.add_theme_color_override("font_color", Ui.ROJO if queda <= 10 else Color.WHITE)
	if queda <= 10 and ceili(queda) < _ultimo_pitido and estado == CORRE:
		_ultimo_pitido = ceili(queda)
		Sonido.sonar("puntos", -2)
	_falta.poner("%d m" % maxi(0, roundi((_pista.largo - moto.x) / 20.0)))
	_paquete.texture = load("res://assets/sprites/%s.png" % ("paquete_roto" if moto.golpes > 0 else "paquete"))
	for i in _golpes.size():
		var e := StyleBoxFlat.new()
		e.bg_color = Ui.ROJO if i < moto.golpes else Ui.VERDE
		e.border_color = Ui.SOMBRA
		e.set_border_width_all(4)
		e.set_corner_radius_all(6)
		_golpes[i].add_theme_stylebox_override("panel", e)


# --- Final -------------------------------------------------------------------

func _llegar() -> void:
	estado = FIN
	_jugando(false)
	Guardado.escribir("moto_jugada", true)
	tiempo = snappedf(tiempo, 0.1)
	Tiempos.anotar("PAQUETE EN MOTO", tiempo, _limite)
	var mejor: float = Guardado.leer("record_moto")
	var batido := mejor == 0.0 or tiempo < mejor
	if batido:
		Guardado.escribir("record_moto", tiempo, false)
		Guardado.escribir("moto_fantasma", _cinta, false)
		Guardado.guardar()
	Sonido.sonar("record" if batido else "puntos")
	Cortos.ganado = Cortos.activo
	var filas := [["Tiempo", "%.1f s" % tiempo, "icono_tiempo"], ["Récord", "%.1f s" % Guardado.leer("record_moto"), "icono_trofeo"],
		["Saltos bien caídos", str(moto.buenos), "flecha_ruta"], ["Vueltas y tirabuzones", str(moto.vueltas + moto.tirabuzones), "estrella"], ["Caballito", "%.1f s" % moto.s_caballito, "moto_rueda"], ["Golpes al paquete", "%d de %d" % [moto.golpes, Ajustes.MOTO_GOLPES], "paquete_roto" if moto.golpes else "paquete"]]
	if _reto:
		_panel = Ui.cuadro(_interfaz, "¡NUEVO RÉCORD!" if batido else "¡ENTREGADO!", filas, Cortos.botones(_otra, _a_retos, get_tree()), -1, false)
		return
	await get_tree().create_timer(0.8).timeout
	if not Partida.propio():
		var d := Dialogo.new(FINAL)
		_interfaz.add_child(d)
		await d.terminado
		d.queue_free()
	_cobrar(false, "¡NUEVO RÉCORD!" if batido else "¡ENTREGADO!", filas)


## Se ha acabado el tiempo o se ha roto el paquete.
func _fallar(roto: bool) -> void:
	estado = FIN
	_jugando(false)
	Guardado.escribir("moto_jugada", true)
	Sonido.sonar("cajas_accidente" if roto else "frenada")
	var titulo := "SE HA ROTO EL PAQUETE" if roto else "SE ACABÓ EL TIEMPO"
	if _reto:
		_panel = Ui.cuadro(_interfaz, titulo, [], Cortos.botones(_otra, _a_retos, get_tree()), -1, false)
		return
	_panel = Ui.cuadro(_interfaz, titulo, [], Probar.al_pausar([["ENTREGARLO ASÍ" if roto else "ENTREGARLO TARDE", _tarde], ["REPETIR", _otra]]), -1, false)
	Ui.poner_mensaje(_panel, "Puedes repetir la carrera o entregarlo %s\ny cobrar solo %s." % ["roto" if roto else "tarde", Ui.euros(Ajustes.MOTO_TARDE)])


func _otra() -> void:
	_panel.queue_free()
	_empezar()


func _tarde() -> void:
	_panel.queue_free()
	_cobrar(true, "", [])


func _cobrar(mal: bool, titulo: String, filas: Array) -> void:
	var c := Partida.acabar_moto(_limite - tiempo, moto.golpes, moto.buenos, mal, moto.estilo())
	var cobro := Cobro.new(self, _interfaz)
	_guarda_cobro = cobro
	if mal:
		cobro._ver(c)
		return
	filas.append_array(c.filas)
	_panel = Ui.cuadro(_interfaz, titulo, filas, [["COBRAR", cobro._ver.bind(c)]], c.estrellas, false)


var _guarda_cobro: Cobro  # si no, desaparece antes de pulsar COBRAR


func _a_retos() -> void:
	get_tree().change_scene_to_file("res://escenas/retos.tscn")


# --- Pausa -------------------------------------------------------------------

func _pausar() -> void:
	if estado == CORRE:
		estado = PAUSA
		_jugando(false)
		_panel = Pausa.cuadro(self, _interfaz, _pausar, [["DESDE EL PRINCIPIO", _otra]], true, _reto)
	elif estado == PAUSA:
		_panel.queue_free()
		estado = CORRE
		_jugando(true)


func _menu() -> void:
	get_tree().change_scene_to_file("res://escenas/menu.tscn")


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausa"):
		_pausar()


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_PAUSED and estado == CORRE:
		_pausar()
