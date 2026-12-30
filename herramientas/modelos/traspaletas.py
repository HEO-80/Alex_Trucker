"""Las dos traspaletas y Alex, modelados en 3D y sacados con cel shading como el toro.

    blender -b --factory-startup -P herramientas/modelos/traspaletas.py    modela, guarda traspaletas.blend y saca las pasadas
    python herramientas/modelos/traspaletas.py                             las colorea y las junta en assets/

Alex es el mismo empujando y a pie: solo cambian los brazos y lo que lleva en las manos. Cuando empuja,
el timón va en su dibujo, para que las manos lo agarren bien desde cualquier lado; sin él, el timón se
queda de pie en la máquina. Todo mira a +X, Z es arriba. El origen de las máquinas es su centro; el de
Alex, entre los pies. Con `-- 0 1 2` Blender saca solo esas direcciones.
"""
import math, os, sys, tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import taller

PASADAS = os.path.join(tempfile.gettempdir(), "traspaletas_pasadas")
DIRECCIONES = 64
CADA_A_PIE = 2  # a pie, una de cada dos: 32
PASOS = 6  # posturas de un paso entero; después va la de quieto
LADO, ORIGEN = 480, (240, 290)  # el dibujo de las máquinas
LADO_ALEX, ORIGEN_ALEX = 340, (170, 270)
ELEVACION = 30.0
ELEVACION_ALEX = 9.0  # más de frente, como en su ficha: si no, la gorra le tapa la cara
## En el juego, el palet queda casi igual de lejos hacia arriba que hacia los lados. La cámara
## aplasta el suelo a la mitad, así que las máquinas se estiran a lo hondo para que coincida.
HONDO = 1.85
PIVOTE = (31.0, 21.0)  # dónde nace el timón, desde los pies de Alex: lejos y alto
MANOS = (23.0, 63.0)


# --- En Blender ---------------------------------------------------------------

def lofteado(t, nombre, donde, mat, cortes, desde=0.0, hasta=360.0, y=0.0, n=20, cuadrado=2.6):
    """Un cuerpo por cortes (alto, x, radio en x, radio en y). Con `desde` y `hasta`, abierto por delante."""
    def h(bm):
        entero = hasta - desde >= 360
        angulos = [math.radians(desde + (hasta - desde) * k / (n if entero else n - 1)) for k in range(n)]
        filas = []
        for z, x, rx, ry in cortes:
            f = []
            for a in angulos:
                c, s = math.cos(a), math.sin(a)
                r = (abs(c) ** cuadrado + abs(s) ** cuadrado) ** (-1 / cuadrado)
                f.append(bm.verts.new((x + rx * r * c, y + ry * r * s, z)))
            filas.append(f)
        for a, b in zip(filas, filas[1:]):
            for i in range(n if entero else n - 1):
                j = (i + 1) % n
                bm.faces.new((a[i], a[j], b[j], b[i]))
        if entero:
            bm.faces.new(filas[0]); bm.faces.new(filas[-1])
    o = t.pon(nombre, donde, mat, t.malla(h), 0, True)
    if hasta - desde < 360:
        g = o.modifiers.new("grueso", "SOLIDIFY")
        g.thickness, g.offset = 1.6, 0
    return o


def alex(t, g, paso, empuja):
    """Alex en una postura. `paso`: de 0 a 1 a lo largo de los dos pasos, o None si está quieto."""
    from mathutils import Vector
    V = Vector
    # Las piernas primero: el pie más bajo toca el suelo y manda en la altura de todo
    MUSLO, ESPINILLA, TOBILLO = 17.5, 16.5, 8.0
    piernas, baja = [], 0.0
    for s in (1, -1):
        if paso is None:
            muslo, rodilla = 0.0, 0.0
        else:
            f = paso * math.tau + (0 if s > 0 else math.pi)
            muslo = math.radians(27 * math.cos(f) + 2)
            rodilla = math.radians(4 + 48 * max(0.0, -math.sin(f - 0.35)))
        cadera = V((0, s * 5.8, 0))
        rod = cadera + V((math.sin(muslo), 0, -math.cos(muslo))) * MUSLO
        rod.y += s * 0.8
        tob = rod + V((math.sin(muslo - rodilla), 0, -math.cos(muslo - rodilla))) * ESPINILLA + V((0, s * 1.0, 0))
        pie = (muslo - rodilla) * (0.75 if muslo - rodilla < 0 else 0.6)
        punta = tob + V((math.cos(pie), 0, math.sin(pie))) * 11 - V((0, 0, TOBILLO))
        baja = min(baja, tob.z - TOBILLO, punta.z)
        piernas.append((s, cadera, rod, tob, pie))
    alto = -baja  # de la cadera al suelo
    A = lambda p: p + V((0, 0, alto))
    for s, cadera, rod, tob, pie in piernas:
        c, r, b = A(cadera), A(rod), A(tob)
        t.tubo("muslo", g, "vaquero", [c + V((0, 0, 3)), r], 6.4, 5.3)
        t.tubo("pierna", g, "vaquero", [c + V((0, 0, 2)), r, b], 5.1)
        t.tubo("bajo", g, "vaquero", [b + (r - b) * 0.35, b + (r - b) * 0.02], 5.2, 5.7)
        fuera = V((0, s * 5.7, 0))
        t.tubo("raya", g, "banda", [c + fuera + V((0, 0, 1)), r + fuera * 0.92, b + (r - b) * 0.06 + fuera], 1.0)
        # La bota gira con el pie
        co, se = math.cos(pie), math.sin(pie)
        G = lambda x, z: (b.x + x * co - z * se, b.z + x * se + z * co)
        t.prisma("suela", g, "pelo", [G(-6, -8), G(-6, -6), G(12.4, -6), G(12.4, -8)], b.y - 5.0, b.y + 5.0, 0.6)
        t.prisma("bota", g, "bota", [G(-5.5, -6), G(-5.5, 3), G(4.5, 3), G(6.5, -0.5), G(11.5, -2.4), G(12, -6)], b.y - 4.5, b.y + 4.5, 1.7)

    z = alto - 44  # lo que sube o baja el tronco al andar
    echa = 3.0 if empuja and paso is not None else 0.0  # se echa un poco hacia delante
    X = lambda alto_: echa * max(0, alto_ - 46) / 34
    lofteado(t, "cadera", g, "vaquero", [(41 + z, 0, 6.2, 10.6), (49 + z, 0, 7.2, 11.2)])
    lofteado(t, "camiseta", g, "amarillo", [(46 + z, X(46), 7.3, 10.8), (58 + z, X(58), 7.4, 11), (72 + z, X(72), 7.2, 11.4), (79 + z, X(79), 5, 7), (81 + z, X(81), 4, 5)])
    lofteado(t, "chaleco", g, "tela", [(45 + z, X(46), 8.5, 12.4), (58 + z, X(58), 8.7, 12.4), (71 + z, X(71), 8.6, 12.6), (77 + z, X(77), 6.6, 9.4), (80 + z, X(80), 5.4, 6.8)], 21, 339, n=30)
    lofteado(t, "cuello", g, "tela", [(77.5 + z, X(78), 5.8, 7.2), (82.5 + z, X(82) - 0.6, 6.2, 7.6)], 38, 322, n=20)
    for s in (-1, 1):
        t.prisma("solapa", g, "tela", [(8.0 + X(68), 66 + z), (8.0 + X(68), 69 + z), (9.5 + X(68), 69 + z), (9.5 + X(68), 66 + z)], s * 7.4 - 2.2, s * 7.4 + 2.2, 0.3)

    # La cabeza, algo grande y con la barbilla recogida
    h = V((1.6 + X(92), 0, 92 + z))
    t.tubo("nuca", g, "cara", [(X(80), 0, 76 + z), (h.x - 1.5, 0, 86 + z)], 4.2)
    cara = lofteado(t, "cara", g, "cara", [(h.z - 12.6, h.x + 1.8, 4.4, 4.6), (h.z - 10.4, h.x + 1.0, 7.0, 7.0), (h.z - 5, h.x + 0.4, 8.7, 8.9), (h.z, h.x, 9.0, 9.5), (h.z + 8, h.x, 9.0, 9.5)], n=24, cuadrado=2.2)
    # La barba de unos días: la mandíbula, un tono más oscura
    barba = lofteado(t, "barba", g, "barba", [(h.z - 12.9, h.x + 1.8, 4.5, 4.7), (h.z - 10.5, h.x + 1.1, 7.3, 7.3), (h.z - 7.4, h.x + 0.8, 8.3, 8.6), (h.z - 6.0, h.x + 0.5, 8.75, 9.0)], n=24, cuadrado=2.2)
    nariz = t.bola("nariz", g, "cara", h + V((9.0, 0, -2.8)), (1.6, 1.2, 1.8))
    boca = t.caja("boca", g, "boca", (h.x + 8.4, h.x + 9.3), (-2.6, 2.6), (h.z - 8.3, h.z - 7.5))
    for o in (barba, nariz, boca):
        o.color = cara.color  # la misma pieza: sin línea alrededor
    for s in (-1, 1):
        blanco = t.bola("blanco", g, "blanco", h + V((8.0, s * 3.9, 0.7)), (1.2, 2.1, 1.9))
        ojo = t.bola("ojo", g, "ojos", h + V((8.9, s * 3.6, 0.6)), (0.8, 1.2, 1.7))
        blanco.color = ojo.color = cara.color
        t.prisma("ceja", g, "pelo", [(h.x + 8.0, h.z + 3.2), (h.x + 8.0, h.z + 4.6), (h.x + 9.8, h.z + 4.6), (h.x + 9.8, h.z + 3.2)], s * 4.1 - 2.5, s * 4.1 + 2.5, 0.2).color = cara.color
        t.bola("oreja", g, "cara", h + V((-0.4, s * 10.0, -1.6)), (2.3, 1.7, 3.0))
        t.tubo("patilla", g, "pelo", [h + V((2.8, s * 9.2, 6)), h + V((3.2, s * 9.4, -3.0))], 1.7, 0.6).color = cara.color
        for x, y, zz, r1 in ((-3.8, 11.0, -3.8, 2.0), (-6.4, 9.8, -5.4, 2.4), (-9.2, 5.6, -6.6, 2.6)):
            t.tubo("mechon", g, "pelo", [h + V((x + 1.0, s * (y - 2.4), 2)), h + V((x - 0.8, s * y, zz))], r1 + 0.8, 0.4)
    lofteado(t, "pelo", g, "pelo", [(h.z - 5.4, h.x - 1.6, 7.8, 8.2), (h.z - 2, h.x - 1.2, 9.6, 9.9), (h.z + 8, h.x - 0.4, 10.1, 10.2)], 100, 260, n=22, cuadrado=2.2)
    t.tubo("mechon", g, "pelo", [h + V((-8.6, 0, 1)), h + V((-10.2, 0, -6.9))], 3.2, 0.5)
    for y, x in ((-6.0, 7.6), (-1.6, 9.0), (3.4, 8.8)):
        t.tubo("flequillo", g, "pelo", [h + V((x - 1.0, y, 8.6)), h + V((x + 0.4, y + 1.6, 4.9))], 2.2, 0.4)
    # La gorra, lisa, con la visera
    def copa(bm):
        import bmesh
        bmesh.ops.create_uvsphere(bm, u_segments=28, v_segments=18, radius=1)
        for v in bm.verts:
            c = max(v.co.z, 0)
            ancho = 1.0 + 0.07 * math.sin(math.pi * min(1.0, c * 1.4))  # alta por los lados, no una bola
            v.co = V((v.co.x * 10.8 * ancho, v.co.y * 10.8 * ancho, (1 - (1 - c) ** 1.35) * 10.6)) + h + V((-0.4, 0, 7.0))
    gorra = t.pon("gorra", g, "gorra", t.malla(copa), 0, True)
    lofteado(t, "banda", g, "gorra", [(h.z + 5.2, h.x - 0.4, 10.6, 10.6), (h.z + 8.0, h.x - 0.4, 10.9, 10.9)], n=28, cuadrado=2.0).color = gorra.color
    t.bola("boton", g, "gorra", h + V((-0.4, 0, 17.5)), (1.5, 1.5, 0.9))
    t.bola("hueco", g, "pelo", h + V((-10.4, 0, 8.6)), (1.2, 3.9, 2.4))  # donde se ajusta, por detrás
    def visera(bm):
        borde = [(9.0 * math.cos(a), 9.6 * math.sin(a)) for a in [math.radians(k) for k in range(-68, 69, 17)]]
        fuera = [(8.6 + 9.6 * math.cos(a), 9.4 * math.sin(a)) for a in [math.radians(k) for k in range(80, -81, -16)]]
        pts = borde + fuera
        cae = lambda x, y: 8.4 - 0.022 * y * y - 0.05 * max(0, x - 9)
        a = [bm.verts.new((h.x + x, y, h.z + cae(x, y) - 1.2)) for x, y in pts]
        b = [bm.verts.new((h.x + x, y, h.z + cae(x, y))) for x, y in pts]
        bm.faces.new(a); bm.faces.new(b)
        for i in range(len(pts)):
            j = (i + 1) % len(pts)
            bm.faces.new((a[i], a[j], b[j], b[i]))
    t.pon("visera", g, "gorra", t.malla(visera), 0, True)

    # Los brazos
    for s in (-1, 1):
        hombro = V((X(74), s * 11.8, 74 + z))
        if empuja:
            mano = V((MANOS[0], s * 7.4, MANOS[1]))
            medio = (hombro + mano) / 2
            largo = (mano - hombro).length
            codo = medio + V((-1.5, s * 3.0, -math.sqrt(max(1.0, 15.0 ** 2 - (largo / 2) ** 2))))
        else:
            f = 0.0 if paso is None else math.cos(paso * math.tau + (math.pi if s > 0 else 0))
            a = math.radians(26 * f) if paso is not None else 0.0
            codo = hombro + V((math.sin(a) * 14.5, s * 3.0, -math.cos(a) * 14.5))
            b = a + math.radians(12 if paso is None else 24)
            mano = codo + V((math.sin(b) * 13.5, -s * 0.4, -math.cos(b) * 13.5))
        manga = t.bola("hombro", g, "amarillo", hombro, (4.4, 4.0, 4.4))
        t.tubo("manga", g, "amarillo", [hombro, hombro + (codo - hombro) * 0.72], 4.3, 4.9).color = manga.color
        brazo = t.tubo("brazo", g, "cara", [hombro + (codo - hombro) * 0.5, codo, mano], 3.1)
        t.bola("mano", g, "cara", mano + (V((0, 0, 0)) if empuja else (mano - codo).normalized() * 1.5), (3.3, 2.9, 3.9)).color = brazo.color
    if empuja:
        timon(t, g, V((PIVOTE[0], 0, PIVOTE[1])), V((MANOS[0], 0, MANOS[1])))


def timon(t, g, pie, asa):
    """De la rueda a las manos: la barra, el mando rojo y el asa cerrada."""
    from mathutils import Vector
    d = (asa - pie).normalized()
    t.tubo("barra", g, "chasis", [pie, asa - d * 9], 2.3)
    t.tubo("collar", g, "negro", [pie - d * 2, pie + d * 7], 3.6, 2.9)
    vuelta = []
    for k in range(17):
        a = k * math.tau / 16
        vuelta.append(asa - d * 1.5 + Vector((0, 1, 0)) * 9.6 * math.cos(a) + d * 6.2 * math.sin(a))
    t.tubo("asa", g, "negro", vuelta, 1.7)
    t.tubo("mando", g, "chasis", [asa - d * 9, asa + d * 4], 2.9)
    t.bola("boton", g, "piloto", asa + d * 5, (2.9, 2.9, 2.2))
    for s in (-1, 1):
        t.bola("gatillo", g, "foco", asa + Vector((0, s * 4.4, 0)) + d * 3.4, (1.6, 1.3, 1.6))


def rueda(t, g, x, y, r, ancho):
    def disco(r_, d, fuera=0.0):
        def h(bm):
            import bmesh
            from mathutils import Vector
            m = Vector((0, 1, 0)).to_track_quat("Z", "Y").to_matrix().to_4x4()
            m.translation = (x, y + (fuera if y >= 0 else -fuera), r)
            bmesh.ops.create_cone(bm, cap_ends=True, segments=24, radius1=r_, radius2=r_, depth=d, matrix=m)
        return t.malla(h)
    t.pon("rueda", g, "goma", disco(r, ancho), 1.0)
    t.pon("llanta", g, "llanta", disco(r * 0.55, ancho, 0.6))


def pua(t, g, mat, x0, x1, y, medio, z0, z1):
    def h(bm):
        abajo = [(x0, y - medio), (x1 - 8, y - medio), (x1 - 2, y - medio * 0.7), (x1, y - medio * 0.3), (x1, y + medio * 0.3), (x1 - 2, y + medio * 0.7), (x1 - 8, y + medio), (x0, y + medio)]
        a = [bm.verts.new((x, y_, z0)) for x, y_ in abajo]
        b = [bm.verts.new((x, y_, z1)) for x, y_ in abajo]
        bm.faces.new(a); bm.faces.new(b)
        for i in range(8):
            bm.faces.new((a[i], a[(i + 1) % 8], b[(i + 1) % 8], b[i]))
    t.pon("pua", g, mat, t.malla(h), 0.5)


def manual(t):
    from mathutils import Vector as V
    # Las púas, con sus rodillos. El palet va encima
    for s in (-1, 1):
        pua(t, "m_puas", "rojo", -4, 86, s * 12.5, 6.0, 5.5, 9.5)
        t.caja("ventana", "m_puas", "negro", (66, 74), (s * 12.5 - 3, s * 12.5 + 3), (9.0, 9.9), 0)
        t.caja("placa", "m_puas", "chasis", (58, 62), (s * 12.5 - 3, s * 12.5 + 3), (9.0, 9.9), 0)
        rueda(t, "m_puas", 70, s * 12.5, 3.2, 6)
    # La caja roja, el cabezal y la bomba con sus ruedas
    t.prisma("caja", "m_cuerpo", "rojo", [(-10, 4), (-10, 33), (-6, 38), (1, 38), (3, 34), (3, 4)], -18.5, 18.5, 2)
    t.prisma("panel", "m_cuerpo", "chasis", [(-7, 37.2), (-7, 38.7), (0, 38.7), (0, 37.2)], -9, 9, 0.5)
    t.prisma("cabezal", "m_cuerpo", "rojo", [(-24, 22), (-24, 27), (-15, 34), (-9, 34), (-9, 22)], -9, 9, 2.5)
    t.prisma("bomba", "m_cuerpo", "chasis", [(-29, 7), (-29, 20), (-26, 23), (-9, 23), (-9, 7)], -10, 10, 2)
    t.tubo("eje", "m_cuerpo", "acero", [(-20, 0, 24), (-20, 0, 33)], 3)
    for s in (-1, 1):
        rueda(t, "m_cuerpo", -21, s * 6.5, 8, 5.5)
        t.bola("perno", "m_cuerpo", "acero", (-4, s * 18.5, 10), (1.5, 0.8, 1.5))
    timon(t, "m_timon", V((-24, 0, 23)), V((-27.5, 0, 66)))


def electrica(t):
    from mathutils import Vector as V
    for s in (-1, 1):  # las patas, por debajo de las púas
        t.caja("pata", "e_cuerpo", "rojo", (0, 46), (s * 21.5 - 3.5, s * 21.5 + 3.5), (2.5, 8), 1)
        rueda(t, "e_cuerpo", 40, s * 21.5, 4, 5)
    t.prisma("caja", "e_cuerpo", "rojo", [(-32, 5), (-32, 24), (-28, 29), (4, 29), (4, 5)], -20, 20, 2.5)
    t.prisma("bateria", "e_cuerpo", "asiento", [(-25, 28), (-25, 46), (-21, 50), (-8, 50), (-8, 28)], -15.5, 15.5, 2.5)
    t.prisma("torre", "e_cuerpo", "rojo", [(-9, 28), (-9, 49), (-6, 53), (4, 53), (4, 28)], -20, 20, 2)
    for s in (-1, 1):
        t.prisma("rejilla", "e_cuerpo", "chasis", [(-6, 33), (-6, 47), (1.5, 47), (1.5, 33)], s * 20.3 - 0.4, s * 20.3 + 0.4, 0.3)
        rueda(t, "e_cuerpo", -20, s * 14, 7, 6)
        t.caja("guia", "e_cuerpo", "mastil", (4, 11), (s * 14.5 - 2.5, s * 14.5 + 2.5), (4, 104), 0.6)
        t.caja("guia_dentro", "e_mastil", "chasis", (9, 14.5), (s * 10 - 2, s * 10 + 2), (6, 103), 0.5)
    t.caja("puente", "e_cuerpo", "mastil", (4, 9), (-17, 17), (99, 105), 0.6)
    t.caja("puente", "e_mastil", "mastil", (9, 14.5), (-12, 12), (97, 102), 0.5)
    t.tubo("piston", "e_mastil", "acero", [(11, 0, 8), (11, 0, 97)], 1.8)
    for z in ((9, 14), (30, 34)):
        t.caja("reja", "e_carro", "mastil", (15.5, 19), (-18, 18), z, 0.5)
    for s in (-1, 1):
        t.caja("barrote", "e_carro", "mastil", (15.5, 19), (s * 16 - 1.6, s * 16 + 1.6), (10, 33), 0.4)
        t.caja("talon", "e_carro", "acero", (18.5, 22), (s * 11 - 3.5, s * 11 + 3.5), (9.5, 28), 0.5)
        pua(t, "e_puas", "acero", 19, 94, s * 11, 3.8, 9.5, 12.5)
    timon(t, "e_timon", V((-33, 0, 22)), V((-37, 0, 66)))


MAQUINAS = {"m": ["puas", "cuerpo", "timon"], "e": ["puas", "carro", "mastil", "cuerpo", "timon"]}


def posturas():
    """(nombre, paso, si empuja). La última de cada una, quieto."""
    return [("%s%d" % (que, k), None if k == PASOS else k / PASOS, que == "empuja") for que in ("empuja", "anda") for k in range(PASOS + 1)]


def sacar():
    import bpy
    capas = ["%s_%s" % (m, c) for m, l in MAQUINAS.items() for c in l]
    t = taller.Taller("traspaletas", capas + [p[0] for p in posturas()])
    manual(t)
    electrica(t)
    for n, paso, empuja in posturas():
        alex(t, n, paso, empuja)
    # El estirado va por encima del giro: siempre a lo hondo de la pantalla
    estira = bpy.data.objects.new("estira", None)
    t.escena.collection.objects.link(estira)
    t.eje.parent = estira
    solo = taller.pedidas(range(DIRECCIONES))
    t.camara(LADO, ORIGEN, ELEVACION)
    if 0 in solo:
        t.guardar("traspaletas")
    estira.scale.y = HONDO
    for i in solo:
        t.eje.rotation_euler.z = -i * math.tau / DIRECCIONES
        for c in capas:
            t.foto(PASADAS, "%s_%02d" % (c, i), [c])
    estira.scale.y = 1.0
    t.camara(LADO_ALEX, ORIGEN_ALEX, ELEVACION_ALEX)
    for i in solo:
        t.eje.rotation_euler.z = -i * math.tau / DIRECCIONES
        for n, _, empuja in posturas():
            if empuja or i % CADA_A_PIE == 0:
                t.foto(PASADAS, "%s_%02d" % (n, i), [n])


# --- En Python ----------------------------------------------------------------

def una(nombre, i):
    return taller.pintar(PASADAS, "%s_%02d" % (nombre, i), LADO) if nombre[1] == "_" else taller.pintar(PASADAS, "%s_%02d" % (nombre, i), LADO_ALEX, 3)


def juntar():
    from concurrent.futures import ProcessPoolExecutor
    from PIL import Image
    todas = range(DIRECCIONES)
    hojas = {"traspaletas": ([("%s_%s" % (m, c), i) for m, l in MAQUINAS.items() for c in l for i in todas], ORIGEN, 2048),
             "alex_empuja": ([("empuja%d" % k, i) for k in range(PASOS + 1) for i in todas], ORIGEN_ALEX, 4096),
             "alex_anda": ([("anda%d" % k, i) for k in range(PASOS + 1) for i in todas if i % CADA_A_PIE == 0], ORIGEN_ALEX, 2048)}
    with ProcessPoolExecutor(8) as ex:
        for nombre, (cuales, origen, ancho) in hojas.items():
            dibujos = [Image.fromarray(d) for d in ex.map(una, *zip(*cuales), chunksize=8)]
            paso = CADA_A_PIE if nombre == "alex_anda" else 1
            taller.hoja([(c, i // paso, d) for (c, i), d in zip(cuales, dibujos)], origen, nombre, nombre, ancho)


if __name__ == "__main__":
    try:
        import bpy
    except ImportError:
        juntar()
    else:
        sacar()
