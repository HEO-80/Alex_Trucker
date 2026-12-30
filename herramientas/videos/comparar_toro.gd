extends Node
## El toro de siempre o el de 32 direcciones, en el muelle de verdad: una captura, una hoja con la
## carga a varias alturas y la toma del vídeo. Lo llama comparar_toro.py. Usa su propia partida.
## Argumentos: esto, nuevo=0 o 1, y dónde dejar las imágenes.

const PARTIDA := "user://comparar_toro.json"
const SITIO := Vector2(640, 500)

var _nuevo := false
var _donde := ""
var n: Node
var t: Toro
var camara := Camera2D.new()


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	_nuevo = a[1] == "nuevo=1"
	_donde = a[2] + ("/nuevo_" if _nuevo else "/actual_")
	Guardado.ruta = PARTIDA
	Ayuda.automatica = false
	AudioServer.set_bus_mute(0, true)
	Guardado.nueva_partida("ALEX")
	for d: Array in [["fase", "carga"], ["pedido", 1.0], ["compras", ["toro"]], ["explicacion", 4.0], ["semilla", 7.0], ["deuda", 5000.0], ["deuda_puesta", true]]:
		Guardado.escribir(d[0], d[1])
	Probar.activa = true
	Probar.actual = {"id": "toro"}
	Probar.toro_nuevo = _nuevo
	get_tree().change_scene_to_file("res://escenas/pantalla_1.tscn")
	await get_tree().process_frame
	await get_tree().process_frame
	n = get_tree().current_scene
	n.set_physics_process(false)
	n.set_process(false)
	n._interfaz.visible = false
	n._medidor.visible = false
	t = n.traspaleta
	n.add_child(camara)
	camara.make_current()
	if DisplayServer.get_name() != "headless" and "foto" in a:
		await _fotos()
	else:
		await _video()
	DirAccess.remove_absolute(PARTIDA)
	get_tree().quit()


## Pone el toro mirando a un ángulo y le da unos pasos para que todo se asiente.
func _mirar(rumbo: float, sitio := SITIO) -> void:
	t.rumbo = rumbo
	t.dir = Vector2i(Vector2.from_angle(snappedf(rumbo, PI / 2)).round())
	t.position = sitio
	t.vel = Vector2.ZERO
	t.equilibrio = 0.0
	t.mover(Vector2.ZERO, 0.0, 1 / 60.0)
	t.equilibrio = 0.0


## Deja pasar el fundido entre dibujos.
func _asentar() -> void:
	for i in 12:
		t._animar(0.03)


func _coger() -> Palet:
	var p: Palet = n.palets[1]
	p.position = t.punto_horquilla()
	t.usar_horquilla()
	return p


func _foto(nombre: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_donde + nombre + ".png")


func _fotos() -> void:
	# En el muelle, con Alex a pie al lado para comparar el tamaño
	camara.position = Vector2(640, 400)
	camara.zoom = Vector2.ONE * 1.5
	var otro := Traspaleta.new()
	otro.tipo = Ajustes.TRASPALETA
	otro.nivel = n
	otro.position = Vector2(440, 470)
	n._mundo.add_child(otro)
	_mirar(deg_to_rad(35), Vector2(640, 440))
	_asentar()
	await _foto("muelle")
	otro.queue_free()
	# La carga a tres alturas, en 8 direcciones
	_mirar(0.0)
	for p: Palet in n.palets:
		p.position += Vector2(3000, 0)
	_coger()
	camara.zoom = Vector2.ONE * 1.45
	camara.position = SITIO + Vector2(0, -90)
	var lado := 500
	var hoja := Image.create(lado * 8, lado * 3, false, Image.FORMAT_RGBA8)
	for fila in 3:
		for k in 8:
			_mirar(k * TAU / 8 + 0.2)
			_asentar()
			t._alzado = [9.0, 60.0, 130.0][fila]
			t._animar(0.0001)
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGBA8)
			var medio := im.get_size() / 2
			hoja.blit_rect(im, Rect2i(medio - Vector2i(lado, lado) / 2, Vector2i(lado, lado)), Vector2i(k * lado, fila * lado))
	hoja.save_png(_donde + "alturas.png")


## Una vuelta entera vacío y otra con un palet. A 30 imágenes por segundo.
func _video() -> void:
	camara.zoom = Vector2.ONE * 2.2
	camara.position = SITIO + Vector2(0, -35)
	for p: Palet in n.palets:
		p.position += Vector2(3000, 0)
	_mirar(0.0)
	for k in 15:
		await get_tree().process_frame
	for vuelta in 2:
		if vuelta == 1:
			_coger()
			for k in 20:
				_mirar(0.0)
				await get_tree().process_frame
		for k in 151:
			# Dos pasos por imagen: el juego va a 60
			for paso in 2:
				_mirar(minf(1.0, (k + paso / 2.0) / 150.0) * TAU)
			await get_tree().process_frame
