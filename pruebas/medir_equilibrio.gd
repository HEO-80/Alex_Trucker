extends Node
## Cuánto se desequilibra cada carga al arrancar, frenar y girar, con el mando a tope, a medias o
## apretándolo y soltándolo poco a poco. Sin corregir con INCLINAR. 100 o más: se cae.
## godot --headless --path . res://pruebas/medir_equilibrio.tscn

class Suelo extends Node2D:
	func cabe(_r: Rect2, _i: Array) -> bool: return true
	func cabe_en_alto(_r: Rect2) -> bool: return true
	func palet_en(_p: Vector2) -> Palet: return null
	func factor_suelo(_p: Vector2) -> float: return 1.0
	func factor_maquina() -> float: return 1.0
	func bache_en(_p: Vector2) -> int: return -1
	func escala_en(_p: Vector2) -> float: return 1.0
	func ayuda(_t: Traspaleta, _e: Vector2) -> float: return 0.0
	func en_camion(_t: Traspaleta) -> bool: return false
	func aguanta(_e: float) -> bool: return true  # no se cae: se mira hasta dónde llega
	func altura_en(_p: Vector2) -> float: return 0.0
	func altura_para_coger(_p: Vector2) -> float: return 0.0


const CARGAS := {"bajo": ["estandar"], "alto": ["alto"], "2 bajos": ["estandar", "estandar"], "bajo y alto": ["estandar", "alto"],
	"3 bajos": ["estandar", "estandar", "estandar"], "2 y alto": ["estandar", "estandar", "alto"], "4 bajos": ["estandar", "estandar", "estandar", "estandar"]}


static func medir(padre: Node, maquina: String, ids: Array, precintado: bool, gira: bool, fuerza: float, suave := false) -> float:
	var n := Suelo.new()
	padre.add_child(n)
	var t: Traspaleta = {"traspaleta": Traspaleta, "electrica": Electrica, "toro": ToroBarato, "toro_agil": Toro}[maquina].new()
	t.tipo = load("res://datos/vehiculos/%s.tres" % (maquina if maquina in ["traspaleta", "electrica"] else "toro"))
	t.nivel = n
	n.add_child(t)
	for id: String in ids:
		var p := Palet.crear(Pedido.tipo(id), Vector2.ZERO, precintado)
		n.add_child(p)
		if t.palet:
			t.juntos.append(t.palet)
		t.palet = p
	var peor := 0.0
	var mando := Vector2.ZERO
	for i in 240:
		var quiere := Vector2.RIGHT * fuerza if i < 100 else (Vector2.DOWN * fuerza if gira and i < 170 else Vector2.ZERO)
		mando = mando.move_toward(quiere, 0.025) if suave else quiere
		t.mover(mando, 0.0, 1 / 60.0)
		if not gira or i >= 100:
			peor = maxf(peor, absf(t.equilibrio))
	n.free()
	return peor


func _ready() -> void:
	await get_tree().process_frame
	Guardado.ruta = "user://medir.json"
	Guardado.nueva_partida("M")
	Guardado._bloqueado = true
	print("sin precintar / precintado          RECTO: tope, medio, suave       GIRO: tope, medio, un cuarto")
	for m: String in ["traspaleta", "electrica", "toro", "toro_agil"]:
		for c: String in CARGAS:
			if m in ["traspaleta", "electrica"] and CARGAS[c].size() > 1:
				continue
			var fila := "%-11s %-12s" % [m, c]
			for atado in [false, true]:
				var r := func(g: bool, f: float, s := false) -> float: return medir(self, m, CARGAS[c], atado, g, f, s)
				fila += "  | %4d %4d %4d   %4d %4d %4d" % [r.call(false, 1.0), r.call(false, 0.5), r.call(false, 1.0, true), r.call(true, 1.0), r.call(true, 0.5), r.call(true, 0.25)]
			print(fila)
	DirAccess.remove_absolute(Guardado.ruta)
	get_tree().quit()
