class_name Torre
extends Almacen
## El reto de la torre: apilar cajas en A y llevarlas hasta B. Sale cada cinco pedidos y,
## una vez jugado, desde el menú. No quita nada. Los valores están en ajustes.gd.

enum Fase { APILAR, LLEVAR }

const A := Vector2(250, 600)
const B := Vector2(960, 330)
const MARCA := Vector2(118, 62)
const BACHE := Vector2(520, 592)
const PARA_APILAR := "Suelta la caja encima de la torre. Cuanto más centrada, más recta."
const PARA_LLEVAR := "Llévala hasta B. Acelera, frena y gira con suavidad."
const FRASE_JEFE := "¡Si es que no se te puede dejar solo!"
const NOMBRES := {"traspaleta": "la traspaleta", "toro": "el toro"}

static var desde_menu := false  ## Cuenta para el récord, pero no da dinero
static var maquina := ""  ## La elegida. Vacío: todavía no se ha elegido
static var con_premio := false  ## Solo el primer intento de cada reto

var con_toro := false
var fase := Fase.APILAR
var torre: PaletTorre
var caja: Sprite2D  ## La que se mueve encima de la torre
var falladas := 0
var caidas := 0  ## Las que se han perdido por el camino

var _reloj := 0.0  # del vaivén de la caja
var _cae := -1.0  # de 0 a 1 mientras cae la que se ha soltado; -1: ninguna
var _grado := 0  # lo difícil que es en esta vuelta
var _desde := Vector2.ZERO
var _antes := 0.0  # el equilibrio del paso anterior
var _en_marcha := false  # el tiempo corre desde que Alex se mueve
var _cartel: Cartel
var _planto: Button
var _numero: Label
var _tactiles: Array[Control] = []


func _ready() -> void:
	con_toro = maquina == "toro"
	_grado = 0 if desde_menu and not Probar.activa else Vueltas.grado(int(Guardado.leer("pedido")))
	tiempo_total = Ajustes.TORRE_SEGUNDOS - Ajustes.TORRE_MENOS[_grado]
	baches = [BACHE]
	for x in range(104, 780, 84):
		objetos.append(["pila_palets", Vector2(x, 455), Vector2(80, 40)])
	if con_toro:  # el paso estrecho
		for x in [B.x - Ajustes.TORRE_PASO / 2 - 40, B.x + Ajustes.TORRE_PASO / 2 + 40, B.x + Ajustes.TORRE_PASO / 2 + 124]:
			objetos.append(["pila_palets", Vector2(x, 455), Vector2(80, 40)])
	for y in [540, 645]:
		objetos.append(["cono", Vector2(BACHE.x, y), Vector2(26, 14)])
	Ayuda.vistas["%s%d" % [Guardado.leer("fase"), Guardado.leer("pedido")]] = true  # aquí no salen los controles
	_montar()
	Ayuda.vistas.erase("%s%d" % [Guardado.leer("fase"), Guardado.leer("pedido")])
	torre = PaletTorre.nueva(Pedido.tipo("estandar"), A)
	_mundo.add_child(torre)
	palets.append(torre)
	traspaleta.palet = torre
	traspaleta._ignorados.append(torre)
	caja = PaletTorre._caja(PaletTorre.CAJA)
	caja.z_index = 6
	add_child(caja)
	_enfocar(1.0)
	if maquina == "":
		_ofrecer()
	else:
		_empezar()


func _maquina() -> Traspaleta:
	var t := _toro_de_alex() if con_toro else Traspaleta.new()
	t.tipo = Ajustes.TORO if con_toro else Ajustes.TRASPALETA
	t.position = A - t.tipo.punto_palet(Vector2i.RIGHT)
	return t


func _pintar_suelo() -> void:
	for m in [["A", A], ["B", B]]:
		var r := Rect2(m[1] - MARCA / 2, MARCA)
		var l := Line2D.new()
		l.points = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		l.closed = true
		l.width = 6
		l.default_color = Ui.AMARILLO
		add_child(l)
		var t := Ui.texto(m[0], 64, Ui.AMARILLO, 12)
		add_child(t)
		t.position = m[1] + Vector2(-MARCA.x / 2 - 46 if m[0] == "A" else MARCA.x / 2 + 12, -38)


# --- Empezar -----------------------------------------------------------------

func _ofrecer() -> void:
	estado = Estado.PAUSA
	caja.visible = false
	_titulo.visible = false
	_numero.get_parent().visible = false
	_ver_mandos(false)
	var botones := [["¡VAMOS!", _elegir.bind("traspaleta")]]
	if Partida.tiene("toro"):
		botones = [["TRASPALETA", _elegir.bind("traspaleta")], ["TORO", _elegir.bind("toro")]]
	botones.append(["VOLVER" if desde_menu and not Cortos.activo else "AHORA NO", _ir_al_menu if desde_menu else _seguir])
	_panel = Ui.cuadro(_interfaz, "¡RETO!", [], botones, -1, false)
	var lineas := ["¿Cuántas cajas puedes llevar?"]
	for id: String in NOMBRES:
		if record(id) > 0:
			lineas.append("Récord con %s: %d" % [NOMBRES[id], record(id)])
	Ui.poner_mensaje(_panel, "\n".join(lineas))


func _elegir(id: String) -> void:
	maquina = id
	con_premio = not desde_menu
	Partida.reto_visto()
	get_tree().reload_current_scene()


func _empezar() -> void:
	Guardado.escribir("torre_jugada", true)
	_ver_mandos(false)
	_explicar(PARA_APILAR)


## Los dos carteles, solo la primera vez.
func _explicar(texto: String) -> void:
	if Guardado.leer("torre_explicada"):
		return
	_cartel = Cartel.new(texto)
	_interfaz.add_child(_cartel)
	_cartel.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_cartel.offset_left = 20
	_cartel.offset_right = 20 + Cartel.TAM.x
	_cartel.offset_top = -270
	_cartel.offset_bottom = -270 + Cartel.TAM.y


func _quitar_cartel() -> void:
	if _cartel:
		_cartel.cerrar()
		_cartel = null
		if fase == Fase.LLEVAR:
			Guardado.escribir("torre_explicada", true)


# --- Apilar ------------------------------------------------------------------

## Px por segundo a los que va la caja: cada una, un poco más rápida.
func velocidad_caja() -> float:
	return minf(Ajustes.TORRE_VAIVEN + torre.cuantas() * Ajustes.TORRE_VAIVEN_PASO, Ajustes.TORRE_VAIVEN_MAX) * Ajustes.TORRE_CORRE[_grado]


func _mover_caja(delta: float) -> void:
	var cima := torre.position + torre.cima() + Vector2(0, -PaletTorre.PISO / 2 - 4)
	if _cae >= 0.0:
		_cae += delta / 0.13
		caja.position = _desde.lerp(Vector2(_desde.x, cima.y), minf(_cae, 1.0) ** 2)
		if _cae >= 1.0:
			_cae = -1.0
			_colocar(_desde.x - cima.x)
		return
	_reloj += velocidad_caja() * delta
	caja.position = cima + Vector2(pingpong(_reloj, Ajustes.TORRE_ANCHO * 2) - Ajustes.TORRE_ANCHO, -58)
	caja.position.x += torre.position.x - cima.x


func soltar_caja() -> void:
	if fase == Fase.APILAR and _cae < 0.0 and estado == Estado.JUGANDO:
		_quitar_cartel()
		_desde = caja.position
		_cae = 0.0


## `fuera`: lo que se aparta de la que tiene debajo.
func _colocar(fuera: float) -> void:
	if absf(fuera) > PaletTorre.ANCHO * Ajustes.TORRE_APOYO:
		falladas += 1
		Sonido.sonar("cajas_rotas", -6)
		var perdida := PaletTorre._caja(PaletTorre.CAJA)
		perdida.position = caja.position
		_mundo.add_child(perdida)
		torre._caer(perdida, signf(fuera), torre.cuantas())
	else:
		if absf(fuera) <= Ajustes.TORRE_CLAVADA:
			fuera = 0.0
		torre.poner(fuera + (torre.centros[-1] if torre.cuantas() else 0.0))
		Sonido.sonar("palet_colocado" if fuera == 0.0 else "palet_suelto", -4)
		if absf(torre.torcida()) >= 1.0:
			traspaleta.equilibrio = signf(torre.torcida())
			traspaleta._volcar()
			return
	_reloj = 0.0 if (torre.cuantas() + falladas) % 2 == 0 else Ajustes.TORRE_ANCHO * 2
	_planto.visible = torre.cuantas() >= Ajustes.TORRE_MINIMO


func plantarse() -> void:
	if fase != Fase.APILAR or _cae >= 0.0 or torre.cuantas() < Ajustes.TORRE_MINIMO or estado != Estado.JUGANDO:
		return
	_quitar_cartel()
	fase = Fase.LLEVAR
	caja.visible = false
	_planto.visible = false
	_ver_mandos(true)
	_pesar()
	Sonido.sonar("claxon", -8)
	_explicar(PARA_LLEVAR)


# --- Llevarla ----------------------------------------------------------------

## Cuanto más alta, más se mueve. Aquí no cuentan la habilidad ni el ánimo de Alex.
func _pesar() -> void:
	var suyo: float = Partida.calma() * Partida.meneo() / (Ajustes.TORRE_TORO if con_toro else 1.0)
	torre.tipo.inestabilidad = (Ajustes.TORRE_MENEO + torre.cuantas() * Ajustes.TORRE_MENEO_CAJA) / suyo


## Al perder el equilibrio cae solo la de arriba, salvo con un golpe muy fuerte.
func aguanta(equilibrio: float) -> bool:
	if absf(equilibrio - _antes) > Ajustes.TORRE_GOLPE:
		return false
	torre.tirar_una(signf(equilibrio))
	caidas += 1
	Sonido.sonar("palet_suelto")
	traspaleta.equilibrio = signf(equilibrio) * Ajustes.TORRE_QUEDA
	_pesar()
	if torre.cuantas() == 0:
		_acabar(0)
	return true


func _trabajar(delta: float) -> void:
	if fase == Fase.APILAR:
		traspaleta.equilibrio = 0.0
		torre.tambalear(0.0)
		_mover_caja(delta)
	else:
		# Si quedó torcida, tira hacia ese lado
		traspaleta.equilibrio += torre.torcida() * Ajustes.TORRE_SESGO * delta
		# Y cuanto más alta e inclinada, más se vence sola
		traspaleta.equilibrio *= 1.0 + torre.cuantas() * Ajustes.TORRE_VENCE * delta
		if traspaleta.vel.length() > 5.0:
			_en_marcha = true
			_quitar_cartel()
		if traspaleta.vel.length() < 25.0 and Rect2(B - MARCA / 2, MARCA).has_point(torre.position):
			_acabar(torre.cuantas())
	_antes = traspaleta.equilibrio
	_numero.text = str(torre.cuantas())
	_enfocar(1.0 - exp(-4.0 * delta))


func _physics_process(delta: float) -> void:
	super(delta)
	if _medidor.visible:
		# Abajo, junto a la máquina: arriba, con una torre alta, no se vería
		_medidor.visible = fase == Fase.LLEVAR
		_medidor.scale = Vector2.ONE / _camara.zoom.x
		_medidor.position = traspaleta.position + Vector2(0, 62 + 24 / _camara.zoom.x)


## La cámara se aleja según crece la torre y sigue a la máquina.
func _enfocar(cuanto: float) -> void:
	var z := clampf(590.0 / (torre.alto_carga() + 250.0), 0.3, 1.25)
	if fase == Fase.LLEVAR:
		z = minf(z, 1.0)
	_camara.zoom = _camara.zoom.lerp(Vector2.ONE * z, cuanto)
	var x := torre.position.x if fase == Fase.APILAR else lerpf(torre.position.x, 640.0, 0.4)
	# El suelo siempre queda abajo, sobre los botones
	var y := (700.0 if fase == Fase.APILAR else 690.0) - 300.0 / _camara.zoom.y
	_camara.position = _camara.position.lerp(Vector2(x, y), cuanto)


func cabe_en_alto(r: Rect2) -> bool:
	return cabe(r, palets)


func altura_en(_punto: Vector2) -> float:
	return 0.0


func altura_para_coger(_punto: Vector2) -> float:
	return 0.0


func _quieto() -> bool:
	return fase == Fase.APILAR


func _tiempo_parado() -> bool:
	return not _en_marcha


func _tecla_palas() -> String:
	return "horquilla"


func _pulsar_accion() -> void:
	soltar_caja()


func _objetivo() -> Array[String]:
	return ["LA TORRE", "Apila cajas en A y llévalas hasta B.\nSolo cuentan las que lleguen."]


func _que_toca() -> Array:
	if torre == null:
		return ["", Vector2.ZERO]
	if fase == Fase.APILAR:
		if Ui.tactil:
			return ["TOCA PARA SOLTAR LA CAJA", Vector2.ZERO]
		return [Mando.tecla("horquilla") + ": SOLTAR LA CAJA" + ("     %s: ME PLANTO" % Mando.tecla("plantarse") if torre.cuantas() >= Ajustes.TORRE_MINIMO else ""), Vector2.ZERO]
	return ["LLEVA LA TORRE HASTA B Y FRENA", B - Vector2(0, 60)]


# --- El resultado ------------------------------------------------------------

func record(id: String) -> int:
	return int(Guardado.leer("record_torre").get(id, 0))


## Cada caja vale más que la anterior: compensa arriesgar.
static func premio(cajas: int) -> int:
	return roundi(Ajustes.TORRE_EUROS * cajas * cajas)


func _al_caer_carga(_p: Palet, _rotas: int) -> void:
	Sonido.sonar("cajas_rotas")
	_acabar(0)


func _perder() -> void:
	_acabar(0, "SE ACABÓ EL TIEMPO")


func _acabar(cajas: int, motivo := "") -> void:
	if estado == Estado.FIN:
		return
	estado = Estado.FIN
	_quitar_cartel()
	_fin_de_partida()
	_ver_mandos(false)
	caja.visible = false
	_planto.visible = false
	_numero.get_parent().visible = false
	var batido := cajas > record(maquina)
	Cortos.ganado = Cortos.activo and (cajas > 0 or Cortos.ganado)
	if batido:
		Guardado.leer("record_torre")[maquina] = float(cajas)
	var euros := roundi(premio(cajas) * Partida.paga_vuelta()) if con_premio else 0
	Guardado.sumar("dinero", euros)
	Guardado.sumar("dinero_ganado", euros)
	Guardado.guardar()
	con_premio = false
	await get_tree().create_timer(1.6 if cajas == 0 else 0.8).timeout
	if cajas == 0 and motivo == "" and not Partida.propio():
		var d := Dialogo.new([{"nombre": "JEFE", "cara": "jefe_cara_furioso", "tipo": "grito", "texto": FRASE_JEFE}])
		_interfaz.add_child(d)
		await d.terminado
		d.queue_free()
	var foto := FotoTorre.new()
	foto.torre = torre
	foto.cajas = cajas
	foto.record = record(maquina)
	foto.batido = batido
	foto.euros = euros
	foto.con = NOMBRES[maquina]
	foto.motivo = motivo
	foto.otra = _otra_vez
	foto.seguir = _seguir
	_panel = foto
	_interfaz.add_child(foto)
	Sonido.sonar("record" if batido else ("puntos" if cajas else "palet_suelto"))


func _otra_vez() -> void:
	get_tree().reload_current_scene()


func _seguir() -> void:
	maquina = ""
	if desde_menu:
		_ir_al_menu()
		return
	Partida.reto_visto()
	Partida.continuar(get_tree())


func _cuadro_pausa() -> Control:
	return Pausa.cuadro(self, _interfaz, _continuar, [], true, desde_menu)


func _ir_al_menu() -> void:
	maquina = ""
	if Cortos.activo:
		Cortos.acabar(get_tree())
		return
	super()


# --- Interfaz ----------------------------------------------------------------

func _montar_interfaz() -> void:
	super()
	# De los marcadores solo hace falta el tiempo
	for c in _interfaz.get_children():
		if c is Contador and c != _c_tiempo:
			c.visible = false
	_txt_estado.get_parent().get_parent().visible = false
	var cuenta := VBoxContainer.new()
	cuenta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cuenta.add_theme_constant_override("separation", -26)
	_numero = Ui.texto("0", 120, Color.WHITE, 24)
	_numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cuenta.add_child(_numero)
	var t := Ui.texto("CAJAS", 34, Ui.AMARILLO, 12)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cuenta.add_child(t)
	_anclar(cuenta, 1.0, 0.0, Vector2(-130, -10))
	_planto = Ui.boton("¡ME PLANTO!", 330)
	_planto.focus_mode = Control.FOCUS_NONE
	_planto.visible = false
	_planto.pressed.connect(plantarse)
	_anclar(_planto, 1.0, 1.0, Vector2(-14, -14))
	_tactiles.assign([_btn_horquilla, _btn_inclinar])
	_tactiles.append_array(_cruz.values())


## En la primera parte no hay que conducir.
func _ver_mandos(si: bool) -> void:
	for c in _tactiles:
		c.visible = si and c != _btn_horquilla and (Ui.tactil or c == _btn_inclinar)
	_c_tiempo.visible = si


func _al_cambiar_mando() -> void:
	super()
	_ver_mandos(fase == Fase.LLEVAR and estado != Estado.FIN)


func _input(evento: InputEvent) -> void:
	if evento is InputEventKey and evento.pressed and not evento.echo and evento.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		plantarse()
	elif evento is InputEventJoypadButton and evento.pressed and evento.button_index == Mando.PLANTARSE:
		plantarse()
	super(evento)


func _poner_dedo(dedo: int, pos: Vector2) -> void:
	if fase == Fase.LLEVAR:
		if not _btn_horquilla.get_global_rect().has_point(pos):
			super(dedo, pos)
	elif not _btn_pausa.get_global_rect().has_point(pos) and not (_planto.visible and _planto.get_global_rect().has_point(pos)):
		soltar_caja()
