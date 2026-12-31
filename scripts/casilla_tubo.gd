class_name CasillaTubo
extends Button
## Una casilla del puzle de las averías: el tubo, la tapa y el líquido que lo va llenando.

const IMAGENES := {"recto": ["tubo_recto", "tubo_rapido", "tubo_lento"], "curvo": ["tubo_curvo", "tubo_rapido_curvo", "tubo_curvo"],
	"cruce": ["tubo_cruce", "tubo_cruce", "tubo_cruce"]}
## Tiñe lo que ya ha recorrido el líquido, sin perder el dibujo del tubo.
## `h` y `v`: cuánto lleva en cada sentido; negativo, si va al revés. `c`: el del curvo.
const LIQUIDO := "shader_type canvas_item;
uniform float h = 0.0;
uniform float v = 0.0;
uniform float c = 0.0;
uniform vec4 tono : source_color = vec4(1.0);
bool dentro(float por, float lleva) { return lleva > 0.0 ? por < lleva : 1.0 - por < -lleva; }
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	bool lleno = false;
	if (c != 0.0) lleno = dentro(atan(UV.x, 1.0 - UV.y) / 1.5708, c);
	if (h != 0.0 && abs(UV.y - 0.5) < 0.26) lleno = lleno || dentro(UV.x, h);
	if (v != 0.0 && abs(UV.x - 0.5) < 0.26) lleno = lleno || dentro(UV.y, v);
	if (lleno) t.rgb = mix(t.rgb, tono.rgb * (0.25 + 1.5 * dot(t.rgb, vec3(0.3, 0.6, 0.1))), 0.85);
	COLOR = t;
}"

static var _shader: Shader

var _tubo := Sprite2D.new()
var _tapa := Sprite2D.new()
var _marca := Panel.new()
var _lado := 0.0


func _init(lado: float, tono: Color) -> void:
	_lado = lado
	size = Vector2(lado, lado)
	custom_minimum_size = size
	var placa := Ui.estilo_imagen("placa_contador", Vector4(26, 26, 26, 26), Vector4.ZERO)
	for e in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(e, placa)
	var foco := func() -> void: add_theme_stylebox_override("focus", StyleBoxEmpty.new() if Ui.tactil else _borde(Color.WHITE))
	foco.call()
	Mando.al_cambiar(self, foco)
	_tubo.material = nuevo_liquido(tono)
	for s: Sprite2D in [_tubo, _tapa]:
		s.position = size / 2
		add_child(s)
	_tapa.texture = load("res://assets/sprites/tubo_tapado.png")
	_tapa.scale = Vector2.ONE * (lado - 6) / _tapa.texture.get_width()
	_marca.add_theme_stylebox_override("panel", _borde(Ui.AMARILLO))
	_marca.mouse_filter = MOUSE_FILTER_IGNORE
	_marca.visible = false
	add_child(_marca)
	_marca.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


static func nuevo_liquido(tono: Color) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = LIQUIDO
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("tono", tono)
	return m


static func _borde(color: Color) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.draw_center = false
	e.border_color = color
	e.set_border_width_all(6)
	e.set_corner_radius_all(8)
	return e


func poner(p: Dictionary) -> void:
	_tapa.visible = p.tapada
	_tubo.visible = not p.tapada and p.forma != "vacia"
	_tubo.rotation = 0.0
	self_modulate = Color(1.7, 1.35, 0.6) if Tuberias.girada(p) else Color.WHITE  # se ve cuáles se han girado
	if p.forma == "bloque":
		_tubo.texture = load("res://assets/sprites/patio_barrera.png")
	elif IMAGENES.has(p.forma):
		_tubo.texture = load("res://assets/sprites/%s.png" % IMAGENES[p.forma][p.ritmo])
		_tubo.rotation = p.giro * PI / 2
	if _tubo.texture:
		_tubo.scale = Vector2.ONE * (_lado - (18.0 if p.forma == "bloque" else 0.0)) / _tubo.texture.get_width()


func marcar(si: bool) -> void:
	_marca.visible = si


## Cuánto lleva el líquido que ha entrado por ese lado.
func llenar(p: Dictionary, entra: int, cuanto: float) -> void:
	var m: ShaderMaterial = _tubo.material
	# Lo que ve el dibujo, que está girado
	var lado := posmod(entra - int(p.giro), 4)
	if p.forma == "curvo":
		m.set_shader_parameter("c", cuanto if lado == 2 else -cuanto)
	elif lado % 2 == 0:
		m.set_shader_parameter("h", cuanto if lado == 2 else -cuanto)
	else:
		m.set_shader_parameter("v", cuanto if lado == 3 else -cuanto)


## Se nota que ha cambiado: llega desde donde estaba la otra.
func llegar_desde(d: Vector2) -> void:
	z_index = 2
	_tubo.position = size / 2 + d
	var t := create_tween()
	t.tween_property(_tubo, "position", size / 2, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void: z_index = 0)


## Se ve dar el cuarto de vuelta.
func girar() -> void:
	var fin := _tubo.rotation
	_tubo.rotation = fin - PI / 2
	create_tween().tween_property(_tubo, "rotation", fin, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## La tapa salta.
func destapar() -> void:
	var t := _tapa.create_tween().set_parallel()
	t.tween_property(_tapa, "scale", _tapa.scale * 1.25, 0.16)
	t.tween_property(_tapa, "modulate:a", 0.0, 0.16)
	t.chain().tween_callback(func() -> void: _tapa.visible = false)
	_tubo.visible = true
