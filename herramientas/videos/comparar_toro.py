"""El toro de siempre y el de 32 direcciones, los dos a la vez: capturas y un vídeo de una vuelta entera.

    python herramientas/videos/comparar_toro.py "ruta/a/godot.exe"

Deja videos/toro_comparado.mp4, toro_muelle.png y toro_alturas.png. Necesita ffmpeg y Pillow.
"""
import os, subprocess, sys, tempfile
from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
VIDEOS = os.path.join(RAIZ, "videos")
tmp = tempfile.mkdtemp().replace("\\", "/")
os.makedirs(VIDEOS, exist_ok=True)


def toma(nuevo, foto):
    avi = "%s/%d.avi" % (tmp, nuevo)
    orden = [sys.argv[1], "--path", RAIZ, "--resolution", "1280x720"] + ([] if foto else ["--write-movie", avi, "--fixed-fps", "30", "--disable-vsync"])
    orden += ["-s", "herramientas/videos/graba.gd", "--", "res://herramientas/videos/comparar_toro.gd", "nuevo=%d" % nuevo, tmp] + (["foto"] if foto else [])
    r = subprocess.run(orden, capture_output=True, text=True, encoding="utf8", timeout=110)
    print("\n".join(x for x in (r.stdout + r.stderr).splitlines() if "ERROR" in x))
    return avi


# De una en una: las dos usan la misma partida de pruebas
avis = [toma(n, False) for n in (0, 1)]
for n in (0, 1):
    toma(n, True)
letra = ImageFont.truetype(os.path.join(RAIZ, "assets", "fuentes", "Jersey20.ttf"), 56)
for nombre, vertical in (("muelle", False), ("alturas", True)):
    a, b = [Image.open("%s/%s_%s.png" % (tmp, q, nombre)).convert("RGB") for q in ("actual", "nuevo")]
    hoja = Image.new("RGB", (a.width, a.height * 2 + 10) if vertical else (a.width * 2 + 10, a.height), "white")
    hoja.paste(a, (0, 0))
    hoja.paste(b, (0, a.height + 10) if vertical else (a.width + 10, 0))
    d = ImageDraw.Draw(hoja)
    for k, texto in enumerate(("TORO ACTUAL", "TORO NUEVO")):
        d.text((24, 12 + k * (a.height + 10)) if vertical else (24 + k * (a.width + 10), 12), texto, "white", letra, stroke_width=5, stroke_fill="black")
    hoja.save(os.path.join(VIDEOS, "toro_%s.png" % nombre))
rotulo = Image.new("RGBA", (1440, 90))
d = ImageDraw.Draw(rotulo)
for k, texto in enumerate(("TORO ACTUAL", "TORO NUEVO")):
    d.text((360 + 720 * k, 45), texto, "white", letra, "mm", stroke_width=5, stroke_fill="black")
rotulo.save(tmp + "/rotulo.png")
sal = os.path.join(VIDEOS, "toro_comparado.mp4")
corte = "crop=ih:ih,scale=720:720:flags=lanczos"
subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", avis[0], "-i", avis[1], "-i", tmp + "/rotulo.png", "-filter_complex",
    f"[0:v]{corte}[a];[1:v]{corte}[b];[a][b]hstack[c];[c][2:v]overlay=0:0,trim=start=0.25,setpts=PTS-STARTPTS[v]", "-map", "[v]", "-an",
    "-r", "30", "-c:v", "libx264", "-crf", "16", "-pix_fmt", "yuv420p", "-movflags", "+faststart", sal], check=True)
print(sal)
