class_name Borde
extends Node2D
## El borde que marca lo que Alex puede usar: la silueta de sus dibujos, un poco más grande y detrás.

const GRUESO := 3.0
const SILUETA := "shader_type canvas_item;
uniform vec4 tono : source_color;
void fragment() { COLOR = vec4(tono.rgb, tono.a * step(0.4, texture(TEXTURE, UV).a)); }"

var marca: Node2D  ## Lo que se marca, o null
var _calcos := {}  # por hoja, quien dibuja sus siluetas: cada una con su material


func _init() -> void:
	visible = false
	var plano := Shader.new()
	plano.code = SILUETA
	var m := ShaderMaterial.new()
	m.shader = plano
	material = m


## Lo del suelo va fuera de `_mundo`: se pone justo antes, para no taparlo.
func marcar(que: Node2D) -> void:
	marca = que
	if que and que.get_parent() != get_parent():
		reparent(que.get_parent())
	if que and not get_parent().y_sort_enabled and get_index() != que.get_index() - 1:
		get_parent().move_child(self, que.get_index() - int(get_index() < que.get_index()))


## Los dibujos del modelo 3D no se pintan como los demás.
func _calco(s: Calco) -> void:
	if not _calcos.has(s.hoja):
		var n := Node2D.new()
		n.material = s.hoja.silueta
		n.draw.connect(func() -> void:
			if is_instance_valid(marca):
				for otro: Node in marca.get_children():
					if otro is Calco and otro.hoja.silueta == n.material and otro.is_visible_in_tree():
						_alrededor(n, otro, otro.pintar_en.bind(n)))
		add_child(n)
		_calcos[s.hoja] = n
	s.hoja.silueta.set_shader_parameter("tono", _tono())
	_calcos[s.hoja].queue_redraw()


func _tono() -> Color:
	return Color(Ui.AMARILLO, 0.75 + 0.25 * sin(Time.get_ticks_msec() / 150.0))


## Ocho veces, un poco hacia cada lado.
func _alrededor(donde: Node2D, s: Node2D, pinta: Callable) -> void:
	for i in 8:
		var va := Transform2D(0.0, Vector2.from_angle(i * PI / 4) * GRUESO)
		donde.draw_set_transform_matrix(va * global_transform.affine_inverse() * s.global_transform)
		pinta.call()


func _process(_delta: float) -> void:
	visible = is_instance_valid(marca) and not marca.is_queued_for_deletion()
	if visible:
		global_position = marca.global_position - Vector2(0, 150)  # se dibuja antes, también que el mástil
		queue_redraw()
		for n: Node2D in _calcos.values():
			n.queue_redraw()  # para que se borre lo de la marca de antes
		for s: Node in marca.get_children():
			if s is Calco:
				_calco(s)


func _draw() -> void:
	if not is_instance_valid(marca):
		return
	(material as ShaderMaterial).set_shader_parameter("tono", _tono())
	for s: Sprite2D in ([marca] if marca is Sprite2D else []) + marca.find_children("*", "Sprite2D", true, false):
		if s.texture == null or not s.is_visible_in_tree() or s.modulate.a < 0.5:
			continue
		var trozo := s.region_rect if s.region_enabled else Rect2(Vector2.ZERO, s.texture.get_size())
		var donde := s.get_rect()
		if s.flip_h:
			donde.size.x = -donde.size.x
		_alrededor(self, s, draw_texture_rect_region.bind(s.texture, donde, trozo))
