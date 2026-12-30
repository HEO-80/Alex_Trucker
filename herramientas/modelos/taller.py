"""Lo común de los modelos: los materiales, las piezas sencillas, la cámara, el cel shading y juntar
los dibujos en una hoja. Lo usan toro.py y traspaletas.py, que son los que se ejecutan.

Medidas en px de juego, a 2 px de dibujo cada una. Se saca al doble y se reduce: de ahí salen los
bordes suaves. La cámara y la luz no se mueven: gira el modelo. Hace falta ffmpeg para leer las
pasadas de 16 bits.
"""
import json, math, os, subprocess, sys, tempfile

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "..", ".."))
FINO = 2  # las pasadas, tantas veces más grandes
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
    "blanco": ("f6f1ea", "e6ded4", "b9b0a6"), "cara": ("fcc79c", "f6b387", "dc8e66"), "barba": ("d7a684", "c79473", "a5745a"), "boca": ("a4604a",) * 3,
    "reflejo": ("cfd2cf", "b4b8b4", "7f8480"), "tela": ("3f4144", "303235", "222327"), "vaquero": ("393b3f", "2d2f33", "212226"), "banda": ("f0cf4a", "e2bb3a", "ad8a2c"),
}
MATERIALES = list(TONOS)
BRILLO = 0.955  # lo que mira de lleno a la luz, en lo que está pintado o es metal
BRILLAN = {"rojo", "gorra", "acero", "llanta", "foco"}
CONTORNO_GRUESO = 4  # px de las pasadas


# --- En Blender ---------------------------------------------------------------

class Taller:
    """Una escena vacía con sus materiales. `eje` es lo que gira; `grupos`, las colecciones."""

    def __init__(self, nombre, grupos):
        import bpy
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.escena = bpy.context.scene
        self.eje = bpy.data.objects.new(nombre, None)
        self.escena.collection.objects.link(self.eje)
        self.col, self.cuenta, self.sube = {}, 0, {}  # sube: lo que se levanta un grupo entero
        for n in grupos:
            self.col[n] = bpy.data.collections.new(n)
            self.escena.collection.children.link(self.col[n])
        self.mats = self._materiales()

    def _materiales(self):
        import bpy
        from mathutils import Vector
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
        return mats

    def pon(self, nombre, donde, mat, malla, bisel=0.0, suave=False):
        import bpy
        o = bpy.data.objects.new(nombre, malla)
        self.col[donde].objects.link(o)
        o.parent = self.eje
        o.location.z = self.sube.get(donde, 0)
        malla.materials.append(self.mats[mat])
        self.cuenta += 1
        o.color = (1, 1, 1, (self.cuenta * 37 % 251 + 2) / 255)  # cada pieza, distinta: de ahí salen las líneas de dentro
        for p in malla.polygons:
            p.use_smooth = suave
        if bisel:
            b = o.modifiers.new("bisel", "BEVEL")
            b.width, b.segments, b.limit_method = bisel, 2, "ANGLE"
        return o

    def malla(self, hacer):
        import bpy, bmesh
        bm = bmesh.new()
        hacer(bm)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        m = bpy.data.meshes.new("m")
        bm.to_mesh(m)
        bm.free()
        return m

    def prisma(self, nombre, donde, mat, puntos, y0, y1, bisel=0.0):
        """Un perfil visto de lado (x, z), con fondo de y0 a y1."""
        def h(bm):
            a = [bm.verts.new((x, y0, z)) for x, z in puntos]
            b = [bm.verts.new((x, y1, z)) for x, z in puntos]
            bm.faces.new(a); bm.faces.new(b)
            for i in range(len(a)):
                j = (i + 1) % len(a)
                bm.faces.new((a[i], a[j], b[j], b[i]))
        return self.pon(nombre, donde, mat, self.malla(h), bisel)

    def caja(self, nombre, donde, mat, x, y, z, bisel=0.0):
        return self.prisma(nombre, donde, mat, [(x[0], z[0]), (x[1], z[0]), (x[1], z[1]), (x[0], z[1])], y[0], y[1], bisel)

    def tubo(self, nombre, donde, mat, puntos, r, r2=None):
        """Un tubo por varios puntos, con los codos redondos."""
        import bmesh
        from mathutils import Vector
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
        return self.pon(nombre, donde, mat, self.malla(h), 0, True)

    def bola(self, nombre, donde, mat, c, r, recorte=None):
        import bmesh
        from mathutils import Vector
        def h(bm):
            bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=14, radius=1)
            for v in bm.verts:
                v.co = Vector((v.co.x * r[0], v.co.y * r[1], v.co.z * r[2]))
                if recorte is not None:
                    v.co.z = max(v.co.z, recorte)
                v.co += Vector(c)
        return self.pon(nombre, donde, mat, self.malla(h), 0, True)

    def camara(self, lado, origen, elevacion):
        """Quieta y sin perspectiva: el origen cae en el píxel `origen` de un dibujo de `lado` px."""
        import bpy
        from mathutils import Vector
        c = bpy.data.cameras.new("camara")
        c.type, c.ortho_scale, c.clip_end = "ORTHO", lado / 2, 2000
        cam = bpy.data.objects.new("camara", c)
        self.escena.collection.objects.link(cam)
        e = math.radians(elevacion)
        mira = Vector((0, math.cos(e), -math.sin(e)))
        arriba = Vector((0, math.sin(e), math.cos(e)))
        cam.location = -mira * 500 - Vector((1, 0, 0)) * (origen[0] - lado / 2) / 2 + arriba * (origen[1] - lado / 2) / 2
        cam.rotation_euler = (math.pi / 2 - e, 0, 0)
        self.escena.camera = cam
        r = self.escena.render
        r.engine = "BLENDER_EEVEE"
        r.resolution_x = r.resolution_y = lado * FINO
        r.filter_size = 0.0
        r.film_transparent = True
        r.dither_intensity = 0
        r.image_settings.file_format, r.image_settings.color_mode = "PNG", "RGBA"
        r.image_settings.compression = 10
        self.escena.eevee.taa_render_samples = 1
        self.escena.view_settings.view_transform = "Raw"
        self.escena.view_layers[0]["pasada"] = 0.0

    def guardar(self, nombre):
        import bpy
        bpy.context.preferences.filepaths.save_version = 0  # sin copia .blend1
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(AQUI, nombre + ".blend"))

    def foto(self, carpeta, nombre, van):
        """Las dos pasadas de los grupos que `van`: material, luz y pieza, y lo lejos que está."""
        import bpy
        os.makedirs(carpeta, exist_ok=True)
        r = self.escena.render
        for n, k in self.col.items():
            k.hide_render = n not in van
        for pasada in (0, 1):
            self.escena.view_layers[0]["pasada"] = float(pasada)
            r.image_settings.color_depth = "16" if pasada else "8"
            r.filepath = os.path.join(carpeta, "%s_%d.png" % (nombre, pasada))
            bpy.ops.render.render(write_still=True)


def pedidas(todas):
    """Con `-- 0 1 2`, solo esas direcciones: para repartirlas entre varios Blender a la vez."""
    return [int(a) for a in sys.argv[sys.argv.index("--") + 1:]] if "--" in sys.argv else list(todas)


# --- En Python ----------------------------------------------------------------

def gordo(m, veces):
    """Una máscara, tantos px más gruesa y con las esquinas redondas."""
    import numpy as np
    for v in range(veces):
        r = m.copy()
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)) + (((1, 1), (1, -1), (-1, 1), (-1, -1)) if v % 2 else ()):
            r |= np.roll(m, (dy, dx), (0, 1))
        m = r
    return m


def pintar(carpeta, nombre, lado, contorno=CONTORNO_GRUESO):
    """Colores planos con contorno, al doble, y reducido con bordes suaves."""
    import numpy as np
    from PIL import Image
    a = np.asarray(Image.open(os.path.join(carpeta, nombre + "_0.png")).convert("RGBA")).astype(int)
    lejos = leer16(os.path.join(carpeta, nombre + "_1.png"), lado)
    hay = a[..., 3] > 127
    mat = np.clip(np.rint(a[..., 0] / 255 * 32).astype(int) - 1, 0, len(MATERIALES) - 1)
    luz = a[..., 1] / 255 * 2 - 1
    pieza = a[..., 2]
    tono = np.where(luz > BRILLO, 3, np.where(luz > 0.62, 0, np.where(luz > 0.12, 1, 2)))
    tabla = []
    for m in MATERIALES:
        t = [[int(x[k:k + 2], 16) for k in (0, 2, 4)] for x in TONOS[m]]
        tabla.append(t + [[int(c + (255 - c) * 0.3) for c in t[0]] if m in BRILLAN else t[0]])
    color = np.array(tabla)[mat, tono].astype(float)
    # Donde se juntan dos piezas, una línea en la que está detrás
    linea = np.zeros_like(hay)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        v = lambda m: np.roll(m, (dy, dx), (0, 1))
        linea |= hay & v(hay) & (v(pieza) != pieza) & (v(lejos) < lejos - 1.0)
    linea = gordo(linea, 1) & hay
    todo = gordo(hay, contorno)
    color[linea | (todo & ~hay)] = CONTORNO
    # Se reduce con el color multiplicado por lo que tapa: sin halos
    n = lado
    junta = lambda m: m.reshape(n, FINO, n, FINO, -1).mean((1, 3))
    tapa = junta(todo.astype(float))
    c = junta(color * todo[..., None])
    c = np.where(tapa > 0, c / np.maximum(tapa, 1e-6), np.array(CONTORNO, float))
    return np.dstack([np.rint(c), np.rint(tapa * 255)]).astype("uint8")


def leer16(ruta, lado):
    """La distancia, en px de juego. PIL no lee PNG de 16 bits en color."""
    import numpy as np
    d = subprocess.run(["ffmpeg", "-v", "error", "-i", ruta, "-f", "rawvideo", "-pix_fmt", "gray16le", "-vf", "extractplanes=r", "-"], capture_output=True, check=True).stdout
    return 300 + np.frombuffer(d, "<u2").reshape(lado * FINO, lado * FINO) / 65535 * 400


def hoja(trozos, origen, nombre, datos, ancho=4096):
    """Todos los dibujos en una sola imagen, recortados. `trozos`: [(capa, número, imagen)]. En
    datos/ queda, por capa, dónde está cada uno: x, y, ancho, alto y su sitio desde el origen."""
    from PIL import Image
    sitios, puestos, x, y, alto = {}, [], 0, 0, 0
    con = [(capa, i, t, t.getchannel("A").getbbox()) for capa, i, t in trozos]
    for capa, i, t, c in sorted(con, key=lambda k: k[3][1] - k[3][3]):
        w, h = c[2] - c[0], c[3] - c[1]
        if x + w + 2 > ancho:
            x, y, alto = 0, y + alto + 2, 0
        sitios.setdefault(capa, {})[i] = [x, y, w, h, c[0] - origen[0], c[1] - origen[1]]
        puestos.append((t.crop(c), (x, y)))
        x, alto = x + w + 2, max(alto, h)
    im = Image.new("RGBA", (ancho, y + alto))
    for t, p in puestos:
        im.paste(t, p)
    ruta = os.path.join(RAIZ, "assets", "sprites", nombre + ".png")
    im.save(ruta, optimize=True)
    listas = {}
    for capa, _, _ in trozos:
        if capa not in listas:
            listas[capa] = [sitios[capa].get(i) for i in range(max(64, max(sitios[capa]) + 1))]
    json.dump(listas, open(os.path.join(RAIZ, "datos", datos + ".json"), "w"), separators=(",", ":"))
    print(nombre, im.size, os.path.getsize(ruta) // 1024, "KB")
