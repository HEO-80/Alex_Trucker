class_name Llegada
extends Control
## Al llegar se abren las puertas y se ve cómo ha ido cada palet.

const ESCALA := 1.45
const SITIO := Vector2(-250, 40)  ## Centro del camión, desde el centro de la pantalla
const FOTO_CAMION := Vector2(458, -47)  ## La esquina de su dibujo, en las mismas medidas
const CENTRO_CAMION := Vector2(640, 138)  ## El mismo punto en las medidas del almacén

## El suelo de este dibujo, con las puertas abiertas
var _suelo := Cuadricula.new(640, [122.9, 143.5, 166.6, 192.4, 221.4, 254.0], 67, 95)
var _carga: Array
var _puntos := 0
var _boton: Callable


func _init(p_carga: Array, puntos: int, al_seguir: Callable) -> void:
	_carga = p_carga
	_puntos = puntos
	_boton = al_seguir


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, 0.72)
	add_child(velo)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -200)
	var ancla := Control.new()
	ancla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ancla)
	ancla.set_anchors_and_offsets_preset(Control.PRESET_CENTER)

	# Cerrado: el camión de la carretera, visto por detrás
	var cerrado := Sprite2D.new()
	cerrado.texture = load("res://assets/sprites/%s.png" % ("nuevo_arriba" if Partida.propio() else "reparto_arriba"))
	cerrado.scale = Vector2.ONE * 1.42 * ESCALA
	cerrado.position = SITIO
	ancla.add_child(cerrado)
	await get_tree().create_timer(0.9).timeout
	cerrado.visible = false
	Sonido.sonar("palet_colocado")

	var caja := Node2D.new()
	caja.scale = Vector2.ONE * ESCALA
	caja.position = SITIO - CENTRO_CAMION * ESCALA
	ancla.add_child(caja)
	var abierto := Sprite2D.new()
	abierto.texture = load("res://assets/sprites/%s.png" % ("camion_nuevo" if Partida.propio() else "camion"))
	abierto.centered = false
	abierto.scale = Palet.MEDIA_ESCALA
	abierto.position = FOTO_CAMION
	caja.add_child(abierto)
	_poner_palets(caja)
	await get_tree().create_timer(0.5).timeout
	_resumen()


## Los del fondo primero, y cada uno encima del que le toca.
func _poner_palets(caja: Node2D) -> void:
	var orden := _carga.duplicate()
	orden.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2] or (a[2] == b[2] and a[3] < b[3]))
	var altos := {}
	for c: Array in orden:
		var tipo: TipoPalet = Pedido.tipo(c[0])
		var casilla := Vector2i(c[1], c[2])
		var p := Palet.crear(tipo, Vector2.ZERO, c[4], int(c[5]))
		p.girado = CargaViaje.cruzado(c)
		var sitio := _suelo.centro(casilla, p.casillas())
		p.film = CargaViaje.con_film(c)
		caja.add_child(p)
		p.scale = Vector2.ONE * _suelo.escala(sitio.y)
		p.apoyar(sitio, int(c[3]), altos.get(casilla, 0.0))
		altos[casilla] = altos.get(casilla, 0.0) + p.alto_para_apilar()


func _resumen() -> void:
	var rotas := 0
	var tocados := 0
	for c: Array in _carga:
		rotas += int(c[5])
		tocados += int(c[5] > 0)
	var v := Ui.ventana()
	v.custom_minimum_size.x = 440
	add_child(v)
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.offset_top = 0
	v.offset_bottom = 0
	v.offset_left = 130
	v.offset_right = 570
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 14)
	v.add_child(columna)
	columna.add_child(Ui.titulo_ventana("¡HAS LLEGADO!"))
	columna.add_child(Ui.fila("cajas_enflejadas", "Palets perfectos", str(_carga.size() - tocados)))
	columna.add_child(Ui.fila("cajas_desordenadas", "Palets dañados", str(tocados)))
	var fila := Ui.fila("icono_caja_rota", "Cajas rotas", str(rotas))
	if rotas:
		fila.get_child(-1).add_theme_color_override("font_color", Ui.ROJO)
	columna.add_child(fila)
	if _puntos:
		columna.add_child(Ui.fila("estrella", "Puntos", "+%d" % _puntos))
	for par: Array in Probar.al_acabar([["A APARCAR" if Pedido.de_vuelta() else "A DESCARGAR", _boton]]):
		var b := Ui.boton(par[0], 360)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(par[1])
		columna.add_child(b)
		if par[0] != "VOLVER A PRUEBAS":
			b.grab_focus()
	Sonido.sonar("cajas_rotas" if rotas else "puntos")
