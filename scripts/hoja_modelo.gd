class_name HojaModelo
extends RefCounted
## Una hoja de dibujos sacados del modelo 3D: herramientas/modelos/taller.py. Para que ocupe poco,
## cada punto lleva el número de su color, en dos bytes, y el color se busca al dibujar: no se pierde
## nada. Está en memoria mientras alguien la use: la escena la pide con `las_de()` al entrar, para que
## no dé tirones al cambiar de máquina, y al salir se suelta sola.

const PINTAR := "shader_type canvas_item;
uniform sampler2D colores : filter_nearest;
uniform bool silueta = false;
uniform vec4 tono : source_color = vec4(1.0);
varying vec4 tinte;

void vertex() { tinte = COLOR; }

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE - 0.5;
	ivec2 esquina = ivec2(floor(p));
	vec2 f = fract(p);
	vec4 suma = vec4(0.0);
	for (int i = 0; i < 4; i++) {
		ivec2 va = ivec2(i & 1, i >> 1);
		vec2 n = texelFetch(TEXTURE, esquina + va, 0).rg;
		vec4 c = texelFetch(colores, ivec2(int(n.r * 255.0 + 0.5), int(n.g * 255.0 + 0.5)), 0);
		float peso = (va.x == 1 ? f.x : 1.0 - f.x) * (va.y == 1 ? f.y : 1.0 - f.y) * c.a;
		suma += vec4(c.rgb * peso, peso);
	}
	COLOR = silueta ? vec4(tono.rgb, tono.a * step(0.4, suma.a)) : vec4(suma.rgb / max(suma.a, 0.0001), suma.a) * tinte;
}"

static var _vivas := {}  # nombre -> referencia que no la retiene

var textura: ImageTexture
var dibujos := {}  ## Por capa y dirección, sus trozos: x, y, ancho, alto y su sitio, seguidos
var material := ShaderMaterial.new()
var silueta := ShaderMaterial.new()  ## Lo mismo en un solo color, para el borde


static func tomar(nombre: String) -> HojaModelo:
	var hay: HojaModelo = _vivas[nombre].get_ref() if _vivas.has(nombre) else null
	if hay == null:
		hay = HojaModelo.new(nombre)
		_vivas[nombre] = weakref(hay)
	return hay


## Las que hacen falta para esas máquinas ("" es Alex a pie). Hay que quedárselas mientras se usen.
static func las_de(maquinas: Array) -> Array[HojaModelo]:
	var r: Array[HojaModelo] = []
	for id: String in maquinas:
		for n: String in {"": ["alex_anda"], "traspaleta": ["traspaleta", "alex_empuja", "alex_tira"], "electrica": ["electrica", "alex_empuja", "alex_tira"]}.get(id, ["toro"]):
			r.append(tomar(n))
	return r


## Lo que ocupan las que están en memoria, en bytes.
static func ocupan() -> Dictionary:
	var r := {}
	for n: String in _vivas:
		var h: HojaModelo = _vivas[n].get_ref()
		if h:
			r[n] = h.textura.get_width() * h.textura.get_height() * 2
	return r


func _init(nombre: String) -> void:
	var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://datos/modelos/%s.json" % nombre))
	dibujos = datos.dibujos
	var im := Image.new()
	im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/modelos/%s.png" % nombre))
	textura = ImageTexture.create_from_image(Image.create_from_data(im.get_width(), im.get_height(), false, Image.FORMAT_RG8, im.get_data()))
	var colores: PackedByteArray = datos.colores.hex_decode()
	var filas := ceili(colores.size() / 1024.0)
	colores.resize(filas * 1024)
	var tabla := ImageTexture.create_from_image(Image.create_from_data(256, filas, false, Image.FORMAT_RGBA8, colores))
	var pintar := Shader.new()
	pintar.code = PINTAR
	for m: ShaderMaterial in [material, silueta]:
		m.shader = pintar
		m.set_shader_parameter("colores", tabla)
	silueta.set_shader_parameter("silueta", true)
