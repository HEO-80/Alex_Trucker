extends "res://scripts/trayecto.gd"
## El viaje de cada pedido: camino al azar hasta el destino, con tiempo límite.
## Cada golpe a un coche cuesta dinero y rompe una caja. De frente y rápido, game over.

var pedido := 1
var tiempo := 0.0
var limite := 0.0
var rotas := 0

var _semilla := 0
var _ultimo_golpe := -10.0
var _c_tiempo: Contador
var _c_metros: Contador
var _c_rotas: Contador
var _c_dinero: Contador
var _c_kmh: Contador
var _dolor := 0.0  # segundos que queda a la vista el aviso del golpe


func _preparar() -> void:
	pedido = int(Guardado.leer("pedido"))
	_semilla = int(Guardado.leer("semilla"))
	var c := Pedido.camino(pedido, _semilla)
	mapa = c.recorrido
	salida = c.salida
	llegada = c.llegada
	cortes = c.cortes
	for k in _aviso_dado:
		_aviso_dado[k] = true  # ya sabe conducir


func _trafico(largo: float, vuelta: bool) -> Array:
	return Pedido.trafico(pedido, _semilla, largo, vuelta)


func _ready() -> void:
	super()
	limite = Pedido.segundos_viaje(pedido, _s_accidente - recorrido)
	tiempo = limite
	# El almacén de destino, al lado de la carretera
	var via := Vector2.from_angle(_direccion(_s_accidente))
	var fuera := Vector2(0, -250) if absf(via.x) > 0.5 else Vector2(330, 60)
	var sitio := Carretera.centro(llegada) + fuera
	var almacen := _imagen("tienda_almacen", sitio, 0.8)
	almacen.scale = Vector2.ONE
	_mundo.add_child(almacen)
	var rotulo := Ui.texto("DESTINO", 40, Ui.AMARILLO, 12)
	rotulo.size = Vector2(300, 50)
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.position = sitio + Vector2(-150, 60)
	rotulo.z_index = 5
	add_child(rotulo)
	_marcar()


func _montar_interfaz() -> void:
	super()
	_c_tiempo = _contador("icono_tiempo", 176, 4)
	_c_metros = _contador("flecha_ruta", 200, 66)
	_c_dinero = _contador("icono_moneda", 200, 128)
	_c_rotas = _contador("icono_caja_rota", 150, 190)
	_c_kmh = _contador("icono_acelerar", 200, 252)
	_c_dinero.poner(Ui.euros(Guardado.leer("dinero")))


func _contador(icono: String, ancho: float, y: float) -> Contador:
	var c := Contador.new(icono, ancho)
	_interfaz.add_child(c)
	c.position = Vector2(4, y)
	return c


func _marcar() -> void:
	var s := ceili(tiempo)
	@warning_ignore("integer_division")
	_c_tiempo.poner("%02d:%02d" % [s / 60, s % 60])
	_c_tiempo.color(Ui.ROJO if tiempo < Ajustes.AVISO_TIEMPO else Color.WHITE)
	_c_metros.poner("%d m" % maxi(0, int((_s_accidente - recorrido) / 10.0)))
	_c_rotas.poner(str(rotas))
	_c_kmh.poner("%d km/h" % roundi(absf(camion.vel) / Ajustes.CAMION_VELOCIDAD * Ajustes.CAMION_KMH))


func _physics_process(delta: float) -> void:
	super(delta)
	if estado != Estado.CONDUCIENDO:
		return
	tiempo = maxf(0, tiempo - delta)
	_marcar()
	if tiempo <= 0:
		_perder()


func _golpe(fuerza: float) -> void:
	if fuerza >= Ajustes.CHOQUE_GRAVE:
		_accidente_grave()
		return
	var ahora := limite - tiempo
	if ahora - _ultimo_golpe < 1.5:
		return
	_ultimo_golpe = ahora
	rotas += 1
	Sonido.sonar("cajas_rotas")
	_dolor = 2.0
	var antes: float = Guardado.leer("dinero")
	Partida.multar(Ajustes.MULTA_CHOQUE)
	_c_dinero.contar(antes, Guardado.leer("dinero"), Ui.euros, 0.6)


func _avisar(pide: Vector2, sigue: bool, delta: float) -> void:
	super(pide, sigue, delta)
	_dolor -= delta
	_txt_aviso.add_theme_color_override("font_color", Ui.ROJO if _dolor > 0 else Ui.AMARILLO)
	if _dolor > 0:
		_aviso.visible = true
		_txt_aviso.text = "¡GOLPE!  -%s Y UNA CAJA ROTA" % Ui.euros(Ajustes.MULTA_CHOQUE)


## Las cajas saltan por los aires y se pierde el pedido.
func _accidente_grave() -> void:
	estado = Estado.ESCENA
	_recoger_mandos()
	camion.vel = 0
	Partida.multar(Ajustes.MULTA_CHOQUE)
	Partida.game_over(rotas)
	Sonido.sonar("frenazo")
	Sonido.sonar("cajas_accidente")
	for i in CAJAS.size() + 4:
		var caja := _imagen(CAJAS[i % CAJAS.size()], camion.position, 0.85)
		_mundo.add_child(caja)
		var destino := camion.position + Vector2.from_angle(i * 2.4) * randf_range(90, 210)
		create_tween().tween_property(caja, "position", destino, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		create_tween().tween_property(caja, "rotation", TAU * (1 if i % 2 else -1), 0.6)
	for i in 14:
		_camara.offset = Vector2(randf_range(-14, 14), randf_range(-14, 14)) * (1 - i / 14.0)
		await get_tree().create_timer(0.04).timeout
	_camara.offset = Vector2.ZERO
	await get_tree().create_timer(1.2).timeout
	_cuadro = Ui.game_over(_interfaz, "GAME OVER", "Accidente grave: has perdido toda la carga.\nHay que repetir el pedido.", [
		["REPETIR PEDIDO", func() -> void: Partida.continuar(get_tree())], ["MENÚ", _al_menu]])


func _ha_llegado() -> bool:
	return recorrido >= _s_accidente


func _final() -> void:
	estado = Estado.ESCENA
	_recoger_mandos()
	var c := Partida.acabar_viaje(rotas, tiempo, limite)
	var frena := create_tween()
	frena.tween_property(camion, "position", _ida.sample_baked(recorrido + camion.vel * 0.5), 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	camion.vel = 0
	Sonido.sonar("claxon")
	await get_tree().create_timer(1.3).timeout
	_cuadro = Ui.cobro(_interfaz, "¡HAS LLEGADO!", c, [["A DESCARGAR", func() -> void: Partida.continuar(get_tree())]])


func _perder() -> void:
	estado = Estado.ESCENA
	_recoger_mandos()
	Partida.anotar(0, rotas)
	_cuadro = Ui.cuadro(_interfaz, "TIEMPO AGOTADO", [], [
		["REINTENTAR", func() -> void: get_tree().reload_current_scene()], ["MENÚ", _al_menu]])


func _botones_pausa() -> Array:
	return [["CONTINUAR", _pausar], ["CONTROLES", _ver_controles], ["MENÚ", _al_menu]]


func _objetivo() -> Array[String]:
	return ["PEDIDO %d: VIAJE" % pedido, "OBJETIVO: llega al destino antes de que acabe el tiempo.\nFuera de la carretera vas más lento. Cada golpe a un coche\ncuesta %s y una caja. Si es de frente y rápido, ¡game over!" % Ui.euros(Ajustes.MULTA_CHOQUE)]


func _clave_ayuda() -> String:
	return "viaje%d" % pedido
