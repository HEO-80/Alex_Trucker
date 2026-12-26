class_name FilaVolumen
extends HBoxContainer
## Volumen de un canal: botón de silenciar, barra y tanto por ciento.

var canal: String
var mudo: Button
var barra := HSlider.new()

var _cifra: Label
var _espera := Timer.new()


func _init(titulo: String, p_canal: String) -> void:
	canal = p_canal
	add_theme_constant_override("separation", 18)
	var t := Ui.texto(titulo, 28)
	t.custom_minimum_size.x = 150
	add_child(t)
	mudo = Ui.boton_icono("icono_nota" if canal == "musica" else "icono_altavoz")
	add_child(mudo)

	barra.custom_minimum_size = Vector2(360, 96)
	barra.max_value = 100
	barra.step = 5
	barra.value = Sonido.volumen(canal) * 100
	barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.add_theme_stylebox_override("slider", Ui.estilo_imagen("barra_vacia", Vector4(24, 24, 24, 24), Vector4(0, 25, 0, 25)))
	var lleno := StyleBoxFlat.new()
	lleno.bg_color = Ui.AMARILLO
	lleno.border_color = Color.TRANSPARENT
	lleno.set_border_width_all(19)
	lleno.content_margin_top = 25
	lleno.content_margin_bottom = 25
	barra.add_theme_stylebox_override("grabber_area", lleno)
	barra.add_theme_stylebox_override("grabber_area_highlight", lleno)
	var caja: Image = load("res://assets/sprites/caja_suelta.png").get_image()
	caja.resize(56, roundi(56.0 * caja.get_height() / caja.get_width()), Image.INTERPOLATE_LANCZOS)
	for n in ["grabber", "grabber_highlight", "grabber_disabled"]:
		barra.add_theme_icon_override(n, ImageTexture.create_from_image(caja))
	add_child(barra)
	_cifra = Ui.texto("", 28, Ui.AMARILLO)
	_cifra.custom_minimum_size.x = 90
	_cifra.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_cifra)

	_espera.one_shot = true
	_espera.wait_time = 0.3
	add_child(_espera)
	_espera.timeout.connect(func() -> void:
		Guardado.guardar()
		if canal == "efectos":
			Sonido.sonar("palet_colocado"))
	barra.value_changed.connect(_al_mover)
	mudo.pressed.connect(func() -> void:
		Sonido.silenciar(canal, not Sonido.silenciado(canal))
		_pintar())
	_pintar()


func _al_mover(v: float) -> void:
	if Sonido.silenciado(canal):
		Sonido.silenciar(canal, false)
	Sonido.poner_volumen(canal, v / 100, false)
	_pintar()
	_espera.start()


func _pintar() -> void:
	var callado := Sonido.silenciado(canal)
	_cifra.text = "NO" if callado else "%d %%" % barra.value
	mudo.get_child(0).modulate = Color(0.35, 0.4, 0.5) if callado else Color.WHITE
	barra.modulate.a = 0.45 if callado else 1.0


## Arriba y abajo cambian de fila, sin salirse. Izquierda y derecha mueven la barra.
static func enlazar(filas: Array[FilaVolumen], antes: Control, despues: Control) -> void:
	for i in filas.size():
		var f := filas[i]
		var arriba: Control = antes if i == 0 else filas[i - 1].barra
		var abajo: Control = despues if i == filas.size() - 1 else filas[i + 1].barra
		for c: Control in [f.barra, f.mudo]:
			c.focus_neighbor_top = arriba.get_path()
			c.focus_neighbor_bottom = abajo.get_path()
		f.mudo.focus_neighbor_right = f.barra.get_path()
		f.mudo.focus_neighbor_left = f.mudo.get_path()
		f.barra.focus_previous = f.mudo.get_path()
	antes.focus_neighbor_bottom = filas[0].barra.get_path()
	despues.focus_neighbor_top = filas[-1].barra.get_path()
