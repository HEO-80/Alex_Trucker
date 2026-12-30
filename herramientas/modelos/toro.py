"""El toro con Alex, modelado en 3D y sacado en 64 direcciones con cel shading.

    blender -b --factory-startup -P herramientas/modelos/toro.py     modela, guarda toro.blend y saca las pasadas
    python herramientas/modelos/toro.py                              las colorea, las contornea y las junta en assets/

El toro mira a +X, Z es arriba y el origen es el centro de la máquina en el suelo. Las piezas, la
cámara y los colores están en taller.py. Con `-- 0 1 2` Blender saca solo esas direcciones.
"""
import math, os, sys, tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import alex as cuerpo
import taller

PASADAS = os.path.join(tempfile.gettempdir(), "toro_pasadas")
DIRECCIONES = 64
CAPAS = ["maquina", "alex", "mastil", "carro", "puas", "puerta"]
ESPALDAS = 48  # la dirección con la que se deja para cambiar la batería: la puerta abierta solo sale en esa
LADO = 640  # px de cada dibujo, a 2 por px de juego, como los demás
ORIGEN = (320, 420)  # dónde cae el centro de la máquina
ELEVACION = 30.0  # grados de la cámara sobre el suelo
ELEVACION_CARA = 9.0  # la cabeza de Alex se ve como a pie: si no, la gorra le tapa la cara


# --- En Blender ---------------------------------------------------------------

def modelar():
    import bmesh
    from mathutils import Vector
    t = taller.Taller("toro", ["cuerpo", "alex", "cabeza", "mastil_fijo", "mastil", "carro", "puas", "puerta"])
    t.cuello = t.aparte("cabeza", ELEVACION_CARA - ELEVACION)

    def rueda(n, x, y, r, ancho):
        s = 1 if y > 0 else -1
        def disco(r, d, fuera):
            def h(bm):
                m = Vector((0, 1, 0)).to_track_quat("Z", "Y").to_matrix().to_4x4()
                m.translation = (x, y + s * fuera, r0)
                bmesh.ops.create_cone(bm, cap_ends=True, segments=24, radius1=r, radius2=r, depth=d, matrix=m)
            return t.malla(h)
        r0 = r
        t.pon("rueda_" + n, "cuerpo", "goma", disco(r, ancho, 0), 1.6)
        t.pon("llanta_" + n, "cuerpo", "llanta", disco(r * 0.56, ancho, 0.8))
        t.pon("buje_" + n, "cuerpo", "acero", disco(r * 0.2, ancho, 1.8))

    # El cuerpo
    t.prisma("contrapeso", "cuerpo", "rojo", [(-60, 24), (-63, 38), (-60, 48), (-52, 55), (-35, 57), (-35, 24)], -33, 33, 4)
    t.prisma("rejilla", "cuerpo", "negro", [(-63.2, 32), (-64, 40), (-58, 40), (-58, 32)], -23, 23, 1)
    t.prisma("labio", "cuerpo", "rojo", [(-63.5, 25), (-64.5, 31), (-58, 31), (-58, 25)], -17, 17, 1)
    t.caja("enganche", "cuerpo", "chasis", (-62, -54), (-31, 31), (9, 25), 2)
    t.caja("hueco", "cuerpo", "negro", (-62.6, -60), (-7, 7), (12, 18), 0.5)
    t.caja("bajos", "cuerpo", "chasis", (-60, -26), (-21, 21), (8, 26), 2)
    t.prisma("costado", "cuerpo", "rojo", [(-36, 27), (-36, 50), (-24, 48), (8, 23), (24, 23), (24, 8), (-22, 8), (-26, 22)], -32, 32, 1.5)
    t.prisma("plataforma", "cuerpo", "chasis", [(-35, 24), (-35, 49), (-26, 49), (9, 25), (52, 25), (52, 11), (20, 11)], -28, 28, 1)
    t.caja("motor", "cuerpo", "chasis", (-34, 0), (-25, 25), (26, 41), 3)
    for s in (-1, 1):
        arco = [(40 + 19 * math.cos(math.radians(g)), 15.4 + 19 * math.sin(math.radians(g))) for g in range(20, 171, 15)]
        dentro = [(40 + 15.8 * math.cos(math.radians(g)), 15.4 + 15.8 * math.sin(math.radians(g))) for g in range(170, 19, -15)]
        t.prisma("aleta", "cuerpo", "rojo", arco + dentro, s * 22, s * 37)
        rueda("delante", 40, s * 30, 15.4, 12)
        rueda("detras", -41, s * 28, 12.3, 11)
        # El techo se sujeta con dos barras por lado
        t.tubo("poste", "cuerpo", "chasis", [(-34, s * 29, 58), (-33, s * 29, 116)], 3.2)
        t.tubo("montante", "cuerpo", "chasis", [(-33, s * 29, 116), (4, s * 29, 117), (15, s * 29, 111), (22, s * 29, 97), (37, s * 29, 32)], 2.7)
        t.caja("foco", "cuerpo", "foco", (23, 27), (s * 30, s * 37), (84, 92), 0.8)
        t.caja("caja_foco", "cuerpo", "negro", (19, 24), (s * 29, s * 38), (83, 93), 0.8)
        t.caja("piloto", "cuerpo", "piloto", (-37.5, -34), (s * 12, s * 26), (110, 115), 0.5)
    for x in (-33, -14, 5):
        t.tubo("travesano", "cuerpo", "chasis", [(x, -29, 116.5), (x, 29, 116.5)], 2.2)
    for y in (-19, -9.5, 0, 9.5, 19):
        t.tubo("barra", "cuerpo", "mastil", [(-33, y, 116.5), (5, y, 116.5)], 1.3)
    t.caja("salpicadero", "cuerpo", "chasis", (27, 34), (-25, 25), (24, 52), 2)
    t.tubo("columna", "cuerpo", "negro", [(27, 0, 40), (13, 0, 55)], 2.6)
    vuelta = [Vector((12, 0, 57)) + Vector((0.72, 0, 0.69)) * 7.5 * math.cos(a) + Vector((0, 1, 0)) * 7.5 * math.sin(a) for a in [k * math.tau / 14 for k in range(15)]]
    t.tubo("volante", "cuerpo", "negro", vuelta, 1.3)
    t.caja("cojin", "cuerpo", "asiento", (-26, -1), (-13, 13), (40, 47), 2.5)
    t.prisma("respaldo", "cuerpo", "asiento", [(-27, 42), (-31, 73), (-24, 74), (-19, 44)], -12, 12, 2.5)

    # Alex, el mismo que a pie, sentado y con las manos en el volante
    A = Vector((-13.5, 0, -12.0))  # de estar de pie a estar en el asiento
    cuerpo.tronco(t, "alex", lambda alto: A.x + 0.06 * (alto - 46), A.z)
    cuello = Vector((A.x + 2.4, 0, 80 + A.z))
    t.tubo("nuca", "alex", "cara", [cuello - Vector((0, 0, 4)), cuello + Vector((0, 0, 6))], 4.2)
    cuerpo.cabeza(t, "cabeza", Vector((1.6, 0, 12)))
    for s in (-1, 1):
        hombro, mano = Vector((A.x + 1.6, s * 11.8, 74 + A.z)), Vector((12, s * 7.6, 58))
        codo = (hombro + mano) / 2 + Vector((-1.0, s * 4.0, -5.5))
        cuerpo.brazo(t, "alex", hombro, codo, mano, True)
        cadera, rod, tob = Vector((A.x, s * 6.5, 53)), Vector((7, s * 8, 53)), Vector((14, s * 8, 36))
        t.tubo("muslo", "alex", "vaquero", [cadera, rod], 6.2, 5.3)
        t.tubo("pierna", "alex", "vaquero", [rod + Vector((-3, 0, 0)), rod, tob], 5.1)
        fuera = Vector((0, s * 5.5, 0))
        t.tubo("raya", "alex", "banda", [cadera + fuera, rod + fuera * 0.95, tob + fuera * 0.95], 1.0)
        cuerpo.bota(t, "alex", tob, 0.0)

    # El mástil: lo de fuera va con la máquina; lo de dentro sube
    for s in (-1, 1):
        t.caja("guia", "mastil_fijo", "mastil", (45, 53), (s * 16, s * 21), (6, 102), 0.8)
        t.tubo("inclinador", "mastil_fijo", "acero", [(34, s * 18, 24), (46, s * 18, 40)], 1.8)
        t.caja("guia_dentro", "mastil", "chasis", (50, 57), (s * 11, s * 15.5), (8, 100), 0.6)
    t.caja("puente", "mastil_fijo", "mastil", (45, 50), (-21, 21), (96, 102), 0.8)
    t.caja("puente_bajo", "mastil_fijo", "mastil", (45, 50), (-21, 21), (8, 14), 0.8)
    t.caja("puente_dentro", "mastil", "mastil", (50, 57), (-15.5, 15.5), (95, 100), 0.6)
    t.tubo("piston", "mastil", "acero", [(53, 0, 10), (53, 0, 95)], 2)

    # El carro, con su reja, y las púas
    for z in ((8, 14), (27, 32), (50, 54)):
        t.caja("reja", "carro", "mastil", (58, 62), (-27, 27), z, 0.6)
    for y in (-25.5, -8.5, 0, 8.5, 25.5):
        t.caja("barrote", "carro", "mastil", (58.5, 61.5), (y - 1.5, y + 1.5), (12, 52))
    for s in (-1, 1):
        t.caja("talon", "carro", "acero", (61, 65), (s * 13.5 - 4, s * 13.5 + 4), (1, 34), 0.6)
        def pua(bm, s=s):
            c = s * 13.5
            abajo = [(62, c - 4), (112, c - 4), (126, c - 2), (126, c + 2), (112, c + 4), (62, c + 4)]
            a = [bm.verts.new((x, y, 1)) for x, y in abajo]
            b = [bm.verts.new((x, y, 5 if x < 120 else 3)) for x, y in abajo]
            bm.faces.new(a); bm.faces.new(b)
            for i in range(6):
                bm.faces.new((a[i], a[(i + 1) % 6], b[(i + 1) % 6], b[i]))
        t.pon("pua", "puas", "acero", t.malla(pua))

    # La puerta de la batería, abierta: por la derecha y con las bisagras delante
    t.prisma("puerta", "puerta", "rojo", [(13, 9), (13, 47), (17, 47), (17, 9)], -76, -31, 1.5)
    t.prisma("dentro", "puerta", "chasis", [(11.8, 14), (11.8, 42), (13, 42), (13, 14)], -71, -36, 0.6)
    t.prisma("tirador", "puerta", "acero", [(10.5, 25), (10.5, 32), (12, 32), (12, 25)], -69, -64, 0.6)

    t.donde_cuello = cuello
    t.camara(LADO, ORIGEN, ELEVACION)
    return t


def girar(t, i):
    from mathutils import Matrix
    gira = Matrix.Rotation(-i * math.tau / DIRECCIONES, 4, "Z")  # en el juego los ángulos van al revés
    t.eje.matrix_world = gira
    t.cuello.matrix_world = Matrix.Translation(gira @ t.donde_cuello) @ Matrix.Rotation(math.radians(ELEVACION_CARA - ELEVACION), 4, "X") @ gira


def sacar():
    t = modelar()
    solo = taller.pedidas(range(DIRECCIONES))
    girar(t, 0)
    if 0 in solo:
        t.guardar("toro")
    grupos = {"maquina": ["cuerpo", "mastil_fijo"], "alex": ["cuerpo", "alex", "cabeza", "mastil_fijo"], "mastil": ["mastil"], "carro": ["carro"], "puas": ["puas"], "puerta": ["puerta"]}
    for i in solo:
        girar(t, i)
        for capa, van in grupos.items():
            if capa != "puerta" or i == ESPALDAS:
                t.foto(PASADAS, "%s_%02d" % (capa, i), van)


# --- En Python ----------------------------------------------------------------

def pintar(capa, i):
    return taller.pintar(PASADAS, "%s_%02d" % (capa, i), LADO)


def solo_alex(i):
    """Lo que cambia en la máquina cuando va Alex: puesto encima de la vacía, queda sentado dentro."""
    import numpy as np
    con, sin = pintar("alex", i), pintar("maquina", i)
    cambia = (np.abs(con.astype(int) - sin.astype(int)).max(2) > 3) & (con[..., 3] > 0)
    con[~cambia, 3] = 0
    return con


def una(capa, i):
    return solo_alex(i) if capa == "alex" else pintar(capa, i)


def juntar():
    from concurrent.futures import ProcessPoolExecutor
    from PIL import Image
    cuales = [(c, i) for c in CAPAS for i in (range(DIRECCIONES) if c != "puerta" else [ESPALDAS])]
    with ProcessPoolExecutor(8) as ex:
        trozos = [Image.fromarray(t) for t in ex.map(una, *zip(*cuales))]
    taller.hoja([(c, i, t) for (c, i), t in zip(cuales, trozos)], ORIGEN, "toro")
    # Sueltos: para la tienda y los botones, y la horquilla vista desde atrás, para las estanterías
    de = dict(zip(cuales, trozos))
    vacio = [de[c, 0] for c in ("puas", "carro", "mastil", "maquina")]
    taller.suelto("toro_lado", vacio + [de["alex", 0]])
    taller.suelto("toro_lado_vacio", vacio)
    taller.suelto("toro_horquilla", [de["puas", ESPALDAS], de["carro", ESPALDAS]])


if __name__ == "__main__":
    try:
        import bpy
    except ImportError:
        juntar()
    else:
        sacar()
