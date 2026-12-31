class_name FotoTorre
extends Control
## El final del reto: el número enorme y la foto de la torre entera, tal como ha llegado.
## Está pensado para que quede bien en una captura.

const FOTO := Vector2(420, 640)


var torre: PaletTorre  ## La del almacén, como ha quedado
var cajas := 0
var record := 0
var batido := false
var euros := 0
var con := ""  ## "la traspaleta" o "el toro"
var motivo := ""  ## Por qué no ha llegado, si no se ve solo
var otra: Callable
var seguir: Callable


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var velo := ColorRect.new()
	velo.color = Color(0.03, 0.05, 0.12, 0.86)
	add_child(velo)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -200)
	var centro := Control.new()
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_poner_foto(centro)

	var columna := VBoxContainer.new()
	columna.alignment = BoxContainer.ALIGNMENT_CENTER
	columna.add_theme_constant_override("separation", 10)
	centro.add_child(columna)
	columna.position = Vector2(-120, -345)
	columna.size = Vector2(720, 690)
	var titulo := Ui.imagen("titulo", Vector2(260, 110))
	titulo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	columna.add_child(titulo)
	_linea(columna, "RETO DE LA TORRE CON %s" % con.to_upper(), 32, Color.WHITE)
	_linea(columna, "¡%d %s!" % [cajas, "CAJA" if cajas == 1 else "CAJAS"], 150, Ui.AMARILLO if cajas else Ui.ROJO)
	if motivo != "":
		_linea(columna, motivo, 36, Ui.ROJO)
	if batido:
		var fila := HBoxContainer.new()
		fila.alignment = BoxContainer.ALIGNMENT_CENTER
		fila.add_theme_constant_override("separation", 16)
		var copa := Ui.imagen("icono_trofeo", Vector2(96, 104))
		copa.pivot_offset = Vector2(48, 52)
		fila.add_child(copa)
		fila.add_child(Ui.texto("¡NUEVO RÉCORD!", 56, Ui.VERDE, 14))
		columna.add_child(fila)
		copa.create_tween().set_loops(4).tween_property(copa, "scale", Vector2.ONE, 0.3).from(Vector2.ONE * 1.35)
	else:
		_linea(columna, "RÉCORD: %d" % record, 40, Color.WHITE)
	if euros:
		_linea(columna, "+%s" % Ui.euros(euros), 48, Ui.VERDE)
	var pie := HBoxContainer.new()
	pie.alignment = BoxContainer.ALIGNMENT_CENTER
	pie.add_theme_constant_override("separation", 24)
	columna.add_child(pie)
	var todos: Array[Control] = []
	for par: Array in Probar.al_acabar([["SEGUIR", seguir], ["OTRA VEZ", otra]]):
		var b := Ui.boton(par[0], 270 if par[0].length() < 13 else 340)
		b.pressed.connect(par[1])
		pie.add_child(b)
		todos.append(b)
	Ui.encerrar_foco(todos)
	todos[0].grab_focus()


func _linea(columna: Control, texto: String, tam: int, color: Color) -> void:
	var t := Ui.texto(texto, tam, color, 24 if tam > 100 else 12)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if tam > 100:
		t.add_theme_constant_override("line_spacing", -30)
	columna.add_child(t)


func _poner_foto(centro: Control) -> void:
	var marco := Ui.ventana()
	centro.add_child(marco)
	marco.position = Vector2(-600, -FOTO.y / 2 - 20)
	marco.size = FOTO + Vector2(40, 40)
	var foto := Control.new()
	foto.clip_contents = true
	centro.add_child(foto)
	foto.position = marco.position + Vector2(20, 20)
	foto.size = FOTO
	var fondo := TextureRect.new()
	var trozo := AtlasTexture.new()
	trozo.atlas = load("res://assets/fondos/muelle.png")
	trozo.region = Rect2(610, 270, 420, 640)  # el suelo del almacén
	fondo.texture = trozo
	fondo.modulate = Color(0.75, 0.8, 0.95)
	foto.add_child(fondo)
	fondo.size = FOTO
	var p := PaletTorre.nueva(torre.tipo, Vector2.ZERO)
	foto.add_child(p)
	p.copiar(torre)
	for i in 60:
		p.tambalear(0.0)
	var ancho := 90.0
	for i in p.cuantas():
		ancho = maxf(ancho, absf(p.centros[i] + p._lado(i, 0.0)) * 2 + PaletTorre.ANCHO + 10)
	p.scale = Vector2.ONE * minf(2.4, minf((FOTO.y - 70) / (p.alto_carga() + 14), (FOTO.x - 30) / ancho))
	p.position = Vector2(FOTO.x / 2, FOTO.y - 44)
