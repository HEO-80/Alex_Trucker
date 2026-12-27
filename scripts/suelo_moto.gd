class_name SueloMoto
extends Node2D
## Dibuja el recorrido de la moto: el camino de hierba, la tierra de debajo y lo que hay
## encima. Va a trozos, para que solo se pinten los que se ven.

const TROZO := 640.0
const HIERBA := 133.0  ## Alto de la franja de hierba y tierra
const SOBRE := 10.0  ## Lo que asoma la hierba por encima de las ruedas
const ANCHO_TEXTURA := 166.0
const FONDO := 900.0  ## Hasta dónde baja la tierra

const AGUA := Color(0.55, 1.35, 2.6)  ## Sobre el dibujo del barro

var bichos: Array = []  ## [dibujo, x, sitio, ya se ha apartado]


func _init(pista: PistaMoto) -> void:
	var hierba: Texture2D = load("res://assets/sprites/tierra_hierba.png")
	var tierra: Texture2D = load("res://assets/sprites/tierra.png")
	for v in pista.vias + pista.adornos:
		if v.tipo == "rampa":
			var r := _poner("rampa_madera", Vector2(v.x0, v.y + 14), 0.5)
			r.offset.x = r.texture.get_width() / 2.0
			continue
		var x: float = v.x0
		while x < v.x1:
			var fin := minf(x + TROZO, v.x1)
			if v.tipo == "monte":  # detrás del camino de abajo, algo más oscura
				_franja(v, x, fin, HIERBA - SOBRE - 1, FONDO, tierra, 61.0, true)
			elif v.tipo == "suelo":
				_franja(v, x, fin, HIERBA - SOBRE - 1, FONDO, tierra, 61.0)
			_franja(v, x, fin, -SOBRE, HIERBA - SOBRE if v.tipo != "arriba" else 62.0, hierba, 0.0, v.tipo == "monte")
			x = fin
	for c in pista.cosas:
		var s := _poner("charco" if c.que == "agua" else c.que, Vector2(c.x, c.y + {"charco": 30, "agua": 30, "tronco": 8, "roca": 10}[c.que]), 0.5)
		if c.que == "agua":
			s.modulate = AGUA
	for b in pista.bichos:
		var s := _poner("cruza_" + b.que, Vector2(b.x, b.y + 6), 0.5)
		s.flip_h = true
		bichos.append([s, b.x, s.position, false])


func _poner(que: String, donde: Vector2, escala: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/sprites/%s.png" % que)
	s.scale = Vector2.ONE * escala
	s.position = donde
	s.offset.y = -s.texture.get_height() / 2.0
	s.z_index = 1
	add_child(s)
	return s


## Una tira que sigue el suelo, de `arriba` a `abajo` px por debajo de las ruedas. `alto`:
## el de la textura si se repite hacia abajo; 0, se ve una vez.
func _franja(v: Dictionary, x0: float, x1: float, arriba: float, abajo: float, textura: Texture2D, alto: float, detras := false) -> void:
	var puntos := PackedVector2Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var pasos := ceili((x1 - x0) / 16.0)
	for i in pasos + 1:
		var x := minf(x0 + i * 16.0, x1)
		var y := PistaMoto.alto(v, x)
		var hasta := abajo
		if v.tipo == "arriba":  # las puntas se afinan
			hasta = lerpf(8.0, abajo, clampf(minf(x - v.x0, v.x1 - x) / 90.0, 0, 1))
		puntos.append_array([Vector2(x, y + arriba), Vector2(x, y + hasta)])
		var u := x / ANCHO_TEXTURA
		uvs.append_array([Vector2(u, 0), Vector2(u, (hasta - arriba) / (alto if alto > 0 else HIERBA))])
		if i > 0:
			var k := i * 2
			indices.append_array([k - 2, k - 1, k, k, k - 1, k + 1])
	var m := ArrayMesh.new()
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = puntos
	datos[Mesh.ARRAY_TEX_UV] = uvs
	datos[Mesh.ARRAY_INDEX] = indices
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	var d := MeshInstance2D.new()
	d.mesh = m
	d.texture = textura
	d.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	if detras:
		d.z_index = -2
		d.modulate = Color(0.78, 0.78, 0.86)
	add_child(d)


## Se apartan de un salto, hacia el campo, mucho antes de que llegue la moto.
func apartar(x: float, vel: float) -> void:
	for b in bichos:
		if not b[3] and b[1] - x < maxf(320.0, vel * 0.9) and b[1] - x > 0:
			b[3] = true
			var s: Sprite2D = b[0]
			var t := s.create_tween()
			t.tween_method(func(f: float) -> void:
				s.position = b[2] + Vector2(150 * f, -230 * sin(f * PI) - 20 * f)
				s.scale = Vector2.ONE * lerpf(0.5, 0.36, f), 0.0, 1.0, 0.75)
			t.tween_callback(func() -> void: s.z_index = -1)
			t.tween_property(s, "modulate:a", 0.0, 0.4)
			Sonido.sonar("palet_suelto", -12)
