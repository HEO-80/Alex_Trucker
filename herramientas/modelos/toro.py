"""El toro con Alex, modelado en 3D y sacado en 32 direcciones como pixel art.

    blender -b --factory-startup -P herramientas/modelos/toro.py     modela, guarda toro.blend y saca las pasadas
    python herramientas/modelos/toro.py                              las colorea, las contornea y las junta en assets/

Medidas en px de juego. El toro mira a +X, Z es arriba y el origen es el centro de la máquina en el
suelo. La cámara y la luz no se mueven: gira el toro. Nada lleva suavizado.
"""
import json, math, os, sys, tempfile

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "..", ".."))
PASADAS = os.path.join(tempfile.gettempdir(), "toro_pasadas")
DIRECCIONES = 32
CAPAS = ["maquina", "mastil", "carro", "puas"]
LADO = 640  # px de cada pasada, a 2 por px de juego, como los demás dibujos
ORIGEN = (320, 420)  # dónde cae el centro de la máquina
ELEVACION = 30.0  # grados de la cámara sobre el suelo
CONTORNO = (0x15, 0x16, 0x1d)
# Tres tonos por material: con luz, medio y en sombra. Salen de los dibujos de siempre
TONOS = {
    "rojo": ("ea6651", "d44c3b", "98352e"), "chasis": ("545a61", "333941", "24262d"),
    "mastil": ("62686f", "474f57", "2e3239"), "acero": ("9a9ea4", "6f757c", "474f57"),
    "goma": ("4e4d4a", "363432", "242326"), "llanta": ("6f757c", "474f57", "2e3239"),
    "negro": ("3f4041", "2a2d32", "1a1a21"), "asiento": ("4a4c50", "363738", "24262d"),
    "piel": ("f2a478", "dd8a62", "a9603f"), "amarillo": ("f7c548", "e3a52f", "b0752a"),
    "pelo": ("7d4532", "5e3024", "41241f"), "gorra": ("e2453a", "c4302c", "8c2226"),
    "bota": ("a4683e", "885f3f", "5a3520"), "raya": ("dbe04a", "c4cc3a", "8f9630"),
    "foco": ("fdf6cf", "f0e6b0", "b9b08a"), "piloto": ("f0523f", "d8392f", "98352e"), "ojos": ("1a1a21",) * 3,
}
MATERIALES = list(TONOS)


# --- En Blender ---------------------------------------------------------------

def modelar():
    import bpy, bmesh
    from mathutils import Vector
    bpy.ops.wm.read_factory_settings(use_empty=True)
    escena = bpy.context.scene
    eje = bpy.data.objects.new("toro", None)
    escena.collection.objects.link(eje)
    col = {}
    for n in ["cuerpo", "alex", "mastil_fijo", "mastil", "carro", "puas"]:
        col[n] = bpy.data.collections.new(n)
        escena.collection.children.link(col[n])

    mats = {}
    for i, n in enumerate(MATERIALES):
        m = bpy.data.materials.new(n)
        m.use_nodes = True
        t = m.node_tree
        t.nodes.clear()
        sal, emi = t.nodes.new("ShaderNodeOutputMaterial"), t.nodes.new("ShaderNodeEmission")
        # Primera pasada: rojo, el material; verde, la luz que le da; azul, la pieza
        geo, luz = t.nodes.new("ShaderNodeNewGeometry"), t.nodes.new("ShaderNodeVectorMath")
        luz.operation = "DOT_PRODUCT"
        luz.inputs[1].default_value = Vector((-0.45, -0.55, 0.72)).normalized()
        mapa = t.nodes.new("ShaderNodeMapRange")
        mapa.inputs[1].default_value = -1
        junta, info = t.nodes.new("ShaderNodeCombineColor"), t.nodes.new("ShaderNodeObjectInfo")
        junta.inputs[0].default_value = (i + 1) / 32
        # Segunda: lo lejos que está
        cam, lejos = t.nodes.new("ShaderNodeCameraData"), t.nodes.new("ShaderNodeMapRange")
        lejos.inputs[1].default_value, lejos.inputs[2].default_value = 300, 700
        hondo, cual, mezcla = t.nodes.new("ShaderNodeCombineColor"), t.nodes.new("ShaderNodeAttribute"), t.nodes.new("ShaderNodeMix")
        cual.attribute_type, cual.attribute_name = "VIEW_LAYER", "pasada"
        mezcla.data_type = "RGBA"
        u = t.links.new
        u(geo.outputs["Normal"], luz.inputs[0]); u(luz.outputs["Value"], mapa.inputs[0])
        u(mapa.outputs[0], junta.inputs[1]); u(info.outputs["Alpha"], junta.inputs[2])
        u(cam.outputs["View Z Depth"], lejos.inputs[0])
        for k in range(3):
            u(lejos.outputs[0], hondo.inputs[k])
        u(cual.outputs["Fac"], mezcla.inputs[0]); u(junta.outputs[0], mezcla.inputs[6]); u(hondo.outputs[0], mezcla.inputs[7])
        u(mezcla.outputs[2], emi.inputs[0]); u(emi.outputs[0], sal.inputs[0])
        mats[n] = m

    cuenta = [0]

    def pon(nombre, donde, mat, malla, bisel=0.0, suave=False):
        o = bpy.data.objects.new(nombre, malla)
        col[donde].objects.link(o)
        o.parent = eje
        if donde == "alex":
            o.location.z = -6  # sentado bajo, para que el techo no le tape la cara
        malla.materials.append(mats[mat])
        cuenta[0] += 1
        o.color = (1, 1, 1, (cuenta[0] * 37 % 251 + 2) / 255)  # cada pieza, distinta: de ahí salen las líneas de dentro
        for p in malla.polygons:
            p.use_smooth = suave
        if bisel:
            b = o.modifiers.new("bisel", "BEVEL")
            b.width, b.segments, b.limit_method = bisel, 2, "ANGLE"
        return o

    def malla(hacer):
        bm = bmesh.new()
        hacer(bm)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        m = bpy.data.meshes.new("m")
        bm.to_mesh(m)
        bm.free()
        return m

    def prisma(nombre, donde, mat, puntos, y0, y1, bisel=0.0):
        """Un perfil visto de lado (x, z), con fondo de y0 a y1."""
        def h(bm):
            a = [bm.verts.new((x, y0, z)) for x, z in puntos]
            b = [bm.verts.new((x, y1, z)) for x, z in puntos]
            bm.faces.new(a); bm.faces.new(b)
            for i in range(len(a)):
                j = (i + 1) % len(a)
                bm.faces.new((a[i], a[j], b[j], b[i]))
        return pon(nombre, donde, mat, malla(h), bisel)

    def caja(nombre, donde, mat, x, y, z, bisel=0.0):
        return prisma(nombre, donde, mat, [(x[0], z[0]), (x[1], z[0]), (x[1], z[1]), (x[0], z[1])], y[0], y[1], bisel)

    def tubo(nombre, donde, mat, puntos, r, r2=None):
        """Un tubo por varios puntos, con los codos redondos."""
        def h(bm):
            pts = [Vector(p) for p in puntos]
            for i in range(len(pts) - 1):
                d = pts[i + 1] - pts[i]
                fin = r if r2 is None else r2
                mat4 = d.to_track_quat("Z", "Y").to_matrix().to_4x4()
                mat4.translation = (pts[i] + pts[i + 1]) / 2
                bmesh.ops.create_cone(bm, cap_ends=True, segments=12, radius1=r, radius2=fin, depth=d.length, matrix=mat4)
            for p in pts[1:-1]:
                m = mat4.Identity(4); m.translation = p
                bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=r, matrix=m)
        return pon(nombre, donde, mat, malla(h), 0, True)

    def bola(nombre, donde, mat, c, r, recorte=None):
        def h(bm):
            bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=14, radius=1)
            for v in bm.verts:
                v.co = Vector((v.co.x * r[0], v.co.y * r[1], v.co.z * r[2]))
                if recorte is not None:
                    v.co.z = max(v.co.z, recorte)
                v.co += Vector(c)
        return pon(nombre, donde, mat, malla(h), 0, True)

    def rueda(n, x, y, r, ancho):
        s = 1 if y > 0 else -1
        def disco(r, d, fuera):
            def h(bm):
                m = Vector((0, 1, 0)).to_track_quat("Z", "Y").to_matrix().to_4x4()
                m.translation = (x, y + s * fuera, r0)
                bmesh.ops.create_cone(bm, cap_ends=True, segments=24, radius1=r, radius2=r, depth=d, matrix=m)
            return malla(h)
        r0 = r
        pon("rueda_" + n, "cuerpo", "goma", disco(r, ancho, 0), 1.6)
        pon("llanta_" + n, "cuerpo", "llanta", disco(r * 0.56, ancho, 0.8))
        pon("buje_" + n, "cuerpo", "acero", disco(r * 0.2, ancho, 1.8))

    # El cuerpo
    prisma("contrapeso", "cuerpo", "rojo", [(-60, 24), (-63, 38), (-60, 48), (-52, 55), (-35, 57), (-35, 24)], -33, 33, 4)
    prisma("rejilla", "cuerpo", "negro", [(-63.2, 32), (-64, 40), (-58, 40), (-58, 32)], -23, 23, 1)
    prisma("labio", "cuerpo", "rojo", [(-63.5, 25), (-64.5, 31), (-58, 31), (-58, 25)], -17, 17, 1)
    caja("enganche", "cuerpo", "chasis", (-62, -54), (-31, 31), (9, 25), 2)
    caja("hueco", "cuerpo", "negro", (-62.6, -60), (-7, 7), (12, 18), 0.5)
    caja("bajos", "cuerpo", "chasis", (-60, -26), (-21, 21), (8, 26), 2)
    prisma("costado", "cuerpo", "rojo", [(-36, 27), (-36, 50), (-24, 48), (8, 23), (24, 23), (24, 8), (-22, 8), (-26, 22)], -32, 32, 1.5)
    prisma("plataforma", "cuerpo", "chasis", [(-35, 24), (-35, 49), (-26, 49), (9, 25), (52, 25), (52, 11), (20, 11)], -28, 28, 1)
    caja("motor", "cuerpo", "chasis", (-34, 0), (-25, 25), (26, 41), 3)
    for s in (-1, 1):
        arco = [(40 + 19 * math.cos(math.radians(g)), 15.4 + 19 * math.sin(math.radians(g))) for g in range(20, 171, 15)]
        dentro = [(40 + 15.8 * math.cos(math.radians(g)), 15.4 + 15.8 * math.sin(math.radians(g))) for g in range(170, 19, -15)]
        prisma("aleta", "cuerpo", "rojo", arco + dentro, s * 22, s * 37)
        rueda("delante", 40, s * 30, 15.4, 12)
        rueda("detras", -41, s * 28, 12.3, 11)
        # El techo se sujeta con dos barras por lado
        tubo("poste", "cuerpo", "chasis", [(-34, s * 29, 58), (-33, s * 29, 116)], 3.2)
        tubo("montante", "cuerpo", "chasis", [(-33, s * 29, 116), (4, s * 29, 117), (15, s * 29, 111), (22, s * 29, 97), (37, s * 29, 32)], 2.7)
        caja("foco", "cuerpo", "foco", (23, 27), (s * 30, s * 37), (84, 92), 0.8)
        caja("caja_foco", "cuerpo", "negro", (19, 24), (s * 29, s * 38), (83, 93), 0.8)
        caja("piloto", "cuerpo", "piloto", (-37.5, -34), (s * 12, s * 26), (110, 115), 0.5)
    for x in (-33, -14, 5):
        tubo("travesano", "cuerpo", "chasis", [(x, -29, 116.5), (x, 29, 116.5)], 2.2)
    for y in (-19, -9.5, 0, 9.5, 19):
        tubo("barra", "cuerpo", "mastil", [(-33, y, 116.5), (5, y, 116.5)], 1.3)
    caja("salpicadero", "cuerpo", "chasis", (27, 34), (-25, 25), (24, 52), 2)
    tubo("columna", "cuerpo", "negro", [(27, 0, 40), (13, 0, 55)], 2.6)
    vuelta = [Vector((12, 0, 57)) + Vector((0.72, 0, 0.69)) * 7.5 * math.cos(a) + Vector((0, 1, 0)) * 7.5 * math.sin(a) for a in [k * math.tau / 14 for k in range(15)]]
    tubo("volante", "cuerpo", "negro", vuelta, 1.3)
    caja("cojin", "cuerpo", "asiento", (-26, -1), (-13, 13), (40, 47), 2.5)
    prisma("respaldo", "cuerpo", "asiento", [(-27, 42), (-31, 73), (-24, 74), (-19, 44)], -12, 12, 2.5)

    # Alex
    prisma("chaleco", "alex", "negro", [(-21, 55), (-23, 80), (-18, 84), (-9, 83), (-7, 76), (-8, 55)], -9.5, 9.5, 3)
    prisma("camiseta", "alex", "amarillo", [(-10, 56), (-10, 84), (-7.5, 82), (-6, 75), (-7, 56)], -3.6, 3.6, 0.8)
    bola("cabeza", "alex", "piel", (-9, 0, 93), (8.4, 8, 9))
    bola("pelo", "alex", "pelo", (-12, 0, 93.5), (8.4, 8.9, 9))
    bola("gorra", "alex", "gorra", (-10, 0, 97), (9.8, 9.6, 8), 0)
    prisma("visera", "alex", "gorra", [(-3, 97.5), (-3, 100), (4.5, 99.5), (4.5, 98)], -6.5, 6.5, 0.8)
    for s in (-1, 1):
        bola("ojo", "alex", "ojos", (-1.3, s * 3.3, 91.5), (0.8, 1.0, 1.7))
        tubo("manga", "alex", "amarillo", [(-15, s * 10, 79), (-7, s * 12, 70)], 4.4, 4)
        tubo("brazo", "alex", "piel", [(-8, s * 12, 71), (11, s * 7.6, 67)], 2.9, 2.3)
        bola("mano", "alex", "piel", (12, s * 7.2, 67), (3, 3, 3))
        tubo("muslo", "alex", "negro", [(-14, s * 5.5, 58), (7, s * 7, 58)], 5, 4.6)
        tubo("pierna", "alex", "negro", [(-1, s * 7, 58), (7, s * 7, 58), (15, s * 7, 41)], 4.4)
        tubo("raya", "alex", "raya", [(-8, s * 10.4, 59), (6, s * 11.2, 59), (14, s * 11, 43)], 0.9)
        prisma("bota", "alex", "bota", [(11, 33), (11, 43), (18, 43), (25, 38), (25, 33)], s * 7 - 4, s * 7 + 4, 1.5)

    # El mástil: lo de fuera va con la máquina; lo de dentro sube
    for s in (-1, 1):
        caja("guia", "mastil_fijo", "mastil", (45, 53), (s * 16, s * 21), (6, 102), 0.8)
        tubo("inclinador", "mastil_fijo", "acero", [(34, s * 18, 24), (46, s * 18, 40)], 1.8)
        caja("guia_dentro", "mastil", "chasis", (50, 57), (s * 11, s * 15.5), (8, 100), 0.6)
    caja("puente", "mastil_fijo", "mastil", (45, 50), (-21, 21), (96, 102), 0.8)
    caja("puente_bajo", "mastil_fijo", "mastil", (45, 50), (-21, 21), (8, 14), 0.8)
    caja("puente_dentro", "mastil", "mastil", (50, 57), (-15.5, 15.5), (95, 100), 0.6)
    tubo("piston", "mastil", "acero", [(53, 0, 10), (53, 0, 95)], 2)

    # El carro, con su reja, y las púas
    for z in ((8, 14), (27, 32), (50, 54)):
        caja("reja", "carro", "mastil", (58, 62), (-27, 27), z, 0.6)
    for y in (-25.5, -8.5, 0, 8.5, 25.5):
        caja("barrote", "carro", "mastil", (58.5, 61.5), (y - 1.5, y + 1.5), (12, 52))
    for s in (-1, 1):
        caja("talon", "carro", "acero", (61, 65), (s * 13.5 - 4, s * 13.5 + 4), (1, 34), 0.6)
        def pua(bm, s=s):
            c = s * 13.5
            abajo = [(62, c - 4), (112, c - 4), (126, c - 2), (126, c + 2), (112, c + 4), (62, c + 4)]
            a = [bm.verts.new((x, y, 1)) for x, y in abajo]
            b = [bm.verts.new((x, y, 5 if x < 120 else 3)) for x, y in abajo]
            bm.faces.new(a); bm.faces.new(b)
            for i in range(6):
                bm.faces.new((a[i], a[(i + 1) % 6], b[(i + 1) % 6], b[i]))
        pon("pua", "puas", "acero", malla(pua))

    # La cámara, siempre quieta
    c = bpy.data.cameras.new("camara")
    c.type, c.ortho_scale, c.clip_end = "ORTHO", LADO / 2, 2000
    cam = bpy.data.objects.new("camara", c)
    escena.collection.objects.link(cam)
    e = math.radians(ELEVACION)
    mira = Vector((0, math.cos(e), -math.sin(e)))
    arriba = Vector((0, math.sin(e), math.cos(e)))
    # El origen cae en el píxel ORIGEN
    cam.location = -mira * 500 - Vector((1, 0, 0)) * (ORIGEN[0] - LADO / 2) / 2 + arriba * (ORIGEN[1] - LADO / 2) / 2
    cam.rotation_euler = (math.pi / 2 - e, 0, 0)
    escena.camera = cam
    return escena, eje, col


def sacar():
    import bpy
    escena, eje, col = modelar()
    r = escena.render
    r.engine = "BLENDER_EEVEE"
    r.resolution_x = r.resolution_y = LADO
    r.filter_size = 0.0
    r.film_transparent = True
    r.dither_intensity = 0
    r.image_settings.file_format, r.image_settings.color_mode = "PNG", "RGBA"
    r.image_settings.compression = 10
    escena.eevee.taa_render_samples = 1
    escena.view_settings.view_transform = "Raw"
    escena.view_layers[0]["pasada"] = 0.0
    bpy.context.preferences.filepaths.save_version = 0  # sin copia .blend1
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(AQUI, "toro.blend"))
    os.makedirs(PASADAS, exist_ok=True)
    grupos = {"maquina": ["cuerpo", "alex", "mastil_fijo"], "mastil": ["mastil"], "carro": ["carro"], "puas": ["puas"]}
    solo = [int(a) for a in sys.argv[sys.argv.index("--") + 1:]] if "--" in sys.argv else range(DIRECCIONES)
    for i in solo:
        eje.rotation_euler.z = -i * math.tau / DIRECCIONES  # en el juego los ángulos van al revés
        for capa, van in grupos.items():
            for n, k in col.items():
                k.hide_render = n not in van
            for pasada in (0, 1):
                escena.view_layers[0]["pasada"] = float(pasada)
                r.image_settings.color_depth = "16" if pasada else "8"
                r.filepath = os.path.join(PASADAS, "%s_%02d_%d.png" % (capa, i, pasada))
                bpy.ops.render.render(write_still=True)


# --- En Python ----------------------------------------------------------------

def pintar(capa, i):
    import numpy as np
    from PIL import Image
    a = np.asarray(Image.open(os.path.join(PASADAS, "%s_%02d_0.png" % (capa, i))).convert("RGBA")).astype(int)
    lejos = leer16(os.path.join(PASADAS, "%s_%02d_1.png" % (capa, i)))
    hay = a[..., 3] > 127
    mat = np.clip(np.rint(a[..., 0] / 255 * 32).astype(int) - 1, 0, len(MATERIALES) - 1)
    luz = a[..., 1] / 255 * 2 - 1
    pieza = a[..., 2]
    tono = np.where(luz > 0.62, 0, np.where(luz > 0.12, 1, 2))
    tabla = np.array([[[int(t[k:k + 2], 16) for k in (0, 2, 4)] for t in TONOS[m]] for m in MATERIALES])
    color = tabla[mat, tono]
    # Donde se juntan dos piezas, una línea en la que está detrás
    linea = np.zeros_like(hay)
    borde = np.zeros_like(hay)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        v = lambda m: np.roll(m, (dy, dx), (0, 1))
        linea |= hay & v(hay) & (v(pieza) != pieza) & (v(lejos) < lejos - 1.0)
        borde |= ~hay & v(hay)
    fuera = hay | borde
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        borde |= ~fuera & np.roll(fuera, (dy, dx), (0, 1))
    color[linea] = CONTORNO
    color[borde] = CONTORNO
    color[~(hay | borde)] = 0
    return np.dstack([color, np.where(hay | borde, 255, 0)]).astype("uint8")


def leer16(ruta):
    """La distancia, en px de juego. PIL no lee PNG de 16 bits en color."""
    import struct, zlib
    import numpy as np
    d = open(ruta, "rb").read()
    p, datos = 8, b""
    while p < len(d):
        n, tipo = struct.unpack(">I4s", d[p:p + 8])
        if tipo == b"IHDR":
            w, h, bits, clase = struct.unpack(">IIBB", d[p + 8:p + 18])
        elif tipo == b"IDAT":
            datos += d[p + 8:p + 8 + n]
        p += 12 + n
    assert bits == 16 and clase == 6
    f = np.frombuffer(zlib.decompress(datos), "uint8").reshape(h, 1 + w * 8)
    sal = np.zeros((h, w * 8), "uint8")
    for y in range(h):
        t, fila = f[y, 0], f[y, 1:].astype(int)
        antes = sal[y - 1].astype(int) if y else np.zeros(w * 8, int)
        if t == 0: sal[y] = fila
        elif t == 2: sal[y] = (fila + antes) & 255
        elif t == 1: sal[y] = (np.cumsum(fila.reshape(w, 8), 0) & 255).reshape(-1)
        else:
            o = [0] * (w * 8)
            for x in range(w * 8):
                izq, arr, dia = (o[x - 8] if x > 7 else 0), int(antes[x]), (int(antes[x - 8]) if x > 7 else 0)
                if t == 3: s = (izq + arr) // 2
                else:
                    q = izq + arr - dia
                    pa, pb, pc = abs(q - izq), abs(q - arr), abs(q - dia)
                    s = izq if pa <= pb and pa <= pc else arr if pb <= pc else dia
                o[x] = (int(fila[x]) + s) & 255
            sal[y] = o
    v = sal.reshape(h, w, 8)
    return 300 + (v[..., 0].astype(float) * 256 + v[..., 1]) / 65535 * 400


def juntar():
    """Todo en una sola imagen de colores contados y, al lado, dónde está cada trozo."""
    from concurrent.futures import ProcessPoolExecutor
    import numpy as np
    from PIL import Image
    cuales = [(c, i) for c in CAPAS for i in range(DIRECCIONES)]
    with ProcessPoolExecutor(8) as ex:
        trozos = [Image.fromarray(t) for t in ex.map(pintar, *zip(*cuales))]
    sitios = {c: [None] * DIRECCIONES for c in CAPAS}
    ancho, x, y, alto = 2048, 0, 0, 0
    puestos = []
    cajas = [t.getchannel("A").getbbox() for t in trozos]
    for k in sorted(range(len(trozos)), key=lambda k: cajas[k][1] - cajas[k][3]):
        c = cajas[k]
        w, h = c[2] - c[0], c[3] - c[1]
        if x + w + 2 > ancho:
            x, y, alto = 0, y + alto + 2, 0
        capa, i = cuales[k]
        sitios[capa][i] = [x, y, w, h, c[0] - ORIGEN[0], c[1] - ORIGEN[1]]
        puestos.append((trozos[k].crop(c), (x, y)))
        x, alto = x + w + 2, max(alto, h)
    hoja = Image.new("RGBA", (ancho, y + alto))
    for t, p in puestos:
        hoja.paste(t, p)
    # Con paleta: el 0 es lo transparente
    colores = sorted(hoja.getcolors(256), key=lambda c: c[1][3])
    a = np.asarray(hoja)
    dibujo = np.zeros(a.shape[:2], "uint8")
    for i, (_, c) in enumerate(colores):
        dibujo[(a == c).all(2)] = i
    con_paleta = Image.frombytes("P", hoja.size, dibujo.tobytes())
    con_paleta.putpalette([v for _, c in colores for v in c[:3]])
    con_paleta.save(os.path.join(RAIZ, "assets", "sprites", "toro_nuevo.png"), transparency=0)
    fin = Image.open(os.path.join(RAIZ, "assets", "sprites", "toro_nuevo.png")).convert("RGBA")
    assert {c for _, c in fin.getcolors(9999)} == {c for _, c in colores}, "se han perdido colores"
    json.dump(sitios, open(os.path.join(RAIZ, "datos", "toro_nuevo.json"), "w"), separators=(",", ":"))
    print(hoja.size, len(colores), "colores", os.path.getsize(os.path.join(RAIZ, "assets", "sprites", "toro_nuevo.png")) // 1024, "KB")


if __name__ == "__main__":
    try:
        import bpy
    except ImportError:
        juntar()
    else:
        sacar()
