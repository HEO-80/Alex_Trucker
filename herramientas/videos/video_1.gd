extends Node
## Vídeo 1, LA TABLA. Es el juego de verdad: Alex en el toro, una tabla en un hueco y las
## teclas pulsadas desde aquí. Solo cambian la cámara y los textos. Usa su propia partida.

const TABLA := Vector2(868, 440)
const LETRA := "res://assets/fuentes/Jersey20.ttf"
const PARTIDA := "user://video_1.json"

var nivel: Node
var toro: Node
var camara := Camera2D.new()
var capa := CanvasLayer.new()
var texto := Label.new()
var _mira := 145.0  ## Lo que va la cámara por delante
var _zoom := 2.45


func _ready() -> void:
	process_priority = 200  # después del juego, que coloca su cámara
	Guardado.ruta = PARTIDA
	Ayuda.automatica = false
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"musica"), true)  # la música se pone en TikTok
	capa.layer = 50

	add_child(capa)
	texto.add_theme_font_override("font", load(LETRA))
	texto.add_theme_color_override("font_color", Color.WHITE)
	texto.add_theme_color_override("font_outline_color", Color.BLACK)
	texto.add_theme_constant_override("outline_size", 44)
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.position = Vector2(60, 250)
	texto.size = Vector2(900, 400)
	capa.add_child(texto)
	await _rodar()
	DirAccess.remove_absolute(PARTIDA)
	get_tree().quit()


func _rodar() -> void:
	# Toma 1: la tabla, y Alex que llega con el palet
	await _preparar()
	_corte("empieza")
	_decir("Con una tabla\nvale, ¿no?", 150)
	await _segundos(1.7)
	_decir("")
	Input.action_press("derecha", 0.5)
	create_tween().tween_property(self, "_zoom", 2.9, 2.4)
	await _hasta_romper()
	await _segundos(0.45)
	Input.action_release("derecha")
	_corte("acaba")
	# Toma 2: lo mismo otra vez, a cámara lenta desde justo antes
	capa.visible = false
	await _preparar()
	Input.action_press("derecha")
	_zoom = 3.4
	_mira = 80.0
	while toro.position.x < TABLA.x - 150:
		await get_tree().physics_frame
	capa.visible = true
	_corte("empieza")
	Engine.time_scale = 0.22
	await _hasta_romper()
	_decir("NO.", 400)
	await _segundos(1.5)
	Engine.time_scale = 0.5
	_decir("")
	create_tween().tween_property(self, "_zoom", 2.45, 0.8)
	for i in 240:
		if toro.palet == null:
			break
		await get_tree().physics_frame
	Input.action_release("derecha")
	Engine.time_scale = 0.7
	await _segundos(2.6)
	Engine.time_scale = 1.0
	await _jefe()
	_corte("acaba")


func _preparar() -> void:
	Guardado.nueva_partida("ALEX")
	for d: Array in [["fase", "carga"], ["pedido", 1.0], ["compras", ["toro"]], ["explicacion", 4.0], ["semilla", 7.0], ["deuda", 5000.0], ["deuda_puesta", true]]:
		Guardado.escribir(d[0], d[1])
	get_tree().change_scene_to_file("res://escenas/pantalla_1.tscn")
	await get_tree().process_frame
	await get_tree().process_frame
	nivel = get_tree().current_scene
	toro = nivel.traspaleta
	nivel._interfaz.visible = false
	nivel._medidor.modulate.a = 0.0
	nivel._txt_flejes.visible = false
	for t: Label in nivel._txt_placas:
		t.visible = false
	camara = Camera2D.new()
	nivel.add_child(camara)
	camara.make_current()
	# Las placas y el palet se cogen y se dejan con la horquilla, como jugando
	await _llevar(nivel.ESTANTE_MADERA, TABLA)
	await _llevar(nivel.ESTANTE_METAL, nivel.baches[0])
	var p: Node = nivel.palets.filter(func(x: Node) -> bool: return x.tipo.id == &"estandar")[0]
	await _coger(p.position)
	toro.dir = Vector2i.RIGHT
	toro.position = Vector2(TABLA.x - 300, TABLA.y - 2)
	toro.vel = Vector2.ZERO
	toro.equilibrio = 0.0
	_zoom = 2.45
	await get_tree().physics_frame


func _llevar(de: Vector2, a: Vector2) -> void:
	await _coger(de)
	await _coger(a)


func _coger(sitio: Vector2) -> void:
	toro.vel = Vector2.ZERO
	toro.dir = Vector2i.UP if sitio.y < 560 else Vector2i.DOWN
	toro._ignorados.clear()
	if toro.palet:
		toro._ignorados.append(toro.palet)
	toro.position = sitio - toro.tipo.punto_palet(toro.dir)
	for i in 12:
		await get_tree().physics_frame
	toro.usar_horquilla()
	for i in 25:
		await get_tree().physics_frame


func _hasta_romper() -> void:
	for i in 600:
		if not nivel._tapado(TABLA):
			break
		await get_tree().physics_frame


func _jefe() -> void:
	var fondo := ColorRect.new()
	fondo.color = Color(0.04, 0.06, 0.16, 0.82)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.add_child(fondo)
	capa.move_child(fondo, 0)
	var cara := Sprite2D.new()
	cara.texture = load("res://assets/sprites/jefe_cara_furioso.png")
	cara.scale = Vector2.ONE * 760.0 / cara.texture.get_width()
	cara.position = Vector2(540, 1080)
	capa.add_child(cara)
	var t := create_tween().set_loops(16)
	t.tween_property(cara, "rotation", 0.05, 0.06)
	t.tween_property(cara, "rotation", -0.05, 0.06)
	_decir("ALEX TRUCKER\ngratis muy pronto", 120)
	await _segundos(2.2)


func _decir(que: String, tam := 170) -> void:
	texto.text = que
	texto.add_theme_font_size_override("font_size", tam)


## Lo lee videos.py: qué trozos de la grabación se quedan.
func _corte(que: String) -> void:
	print("CORTE ", que, " ", Engine.get_frames_drawn())


## Segundos de vídeo, vaya el juego a la velocidad que vaya.
func _segundos(s: float) -> void:
	for i in roundi(s * 30):
		await get_tree().process_frame


func _process(_delta: float) -> void:
	if not is_instance_valid(toro) or not is_instance_valid(camara) or not camara.is_inside_tree():
		return
	nivel._flecha.visible = false
	nivel._casilla.visible = false
	camara.zoom = Vector2.ONE * _zoom
	# La máquina abajo y el palet y lo que viene, en el centro
	camara.global_position = Vector2(clampf(toro.position.x + _mira, 300, 980), toro.position.y - 75)
