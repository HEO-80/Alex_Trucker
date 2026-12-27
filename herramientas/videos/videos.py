"""Graba un vídeo vertical para TikTok jugando al juego de verdad.

    python herramientas/videos/videos.py 1 "ruta/a/godot.exe"

Deja videos/video_1.mp4 (1080x1920, 30 fps, H.264 y AAC). Necesita ffmpeg.
Mientras graba hay un override.cfg en la raíz, que pone el juego en vertical; se quita al acabar.
"""
import os, re, subprocess, sys, tempfile

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OVERRIDE = os.path.join(RAIZ, "override.cfg")
n, godot = sys.argv[1], sys.argv[2]
avi = os.path.join(tempfile.mkdtemp(), "toma.avi")
if os.path.exists(OVERRIDE):
    sys.exit("Ya hay un override.cfg: no lo toco.")
try:
    with open(OVERRIDE, "w") as f:
        f.write("[display]\nwindow/size/viewport_width=1080\nwindow/size/viewport_height=1920\nwindow/size/borderless=true\nwindow/size/mode=0\n[editor]\nmovie_writer/mjpeg_quality=0.95\n")
    r = subprocess.run([godot, "--path", RAIZ, "--write-movie", avi, "--fixed-fps", "30", "--disable-vsync",
        "-s", "herramientas/videos/graba.gd", "--", "res://herramientas/videos/video_%s.gd" % n],
        capture_output=True, text=True, encoding="utf8", timeout=300)
finally:
    os.remove(OVERRIDE)
print("\n".join(x for x in (r.stdout + r.stderr).splitlines() if "ERROR" in x or "CORTE" in x))
c = [int(x) for x in re.findall(r"CORTE \w+ (\d+)", r.stdout)]
trozos, filtro = len(c) // 2, ""
for i in range(trozos):
    a, b = c[2 * i] / 30 + 0.04, c[2 * i + 1] / 30
    filtro += f"[0:v]trim={a}:{b},setpts=PTS-STARTPTS[v{i}];[0:a]atrim={a}:{b},asetpts=PTS-STARTPTS[a{i}];"
filtro += "".join(f"[v{i}][a{i}]" for i in range(trozos)) + f"concat=n={trozos}:v=1:a=1[v][a]"
os.makedirs(os.path.join(RAIZ, "videos"), exist_ok=True)
sal = os.path.join(RAIZ, "videos", "video_%s.mp4" % n)
subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", avi, "-filter_complex", filtro, "-map", "[v]", "-map", "[a]", "-r", "30",
    "-c:v", "libx264", "-crf", "18", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", sal], check=True)
print(sal)
