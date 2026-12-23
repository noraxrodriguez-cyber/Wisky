"""Monta la version nueva a partir de la publicada: cambia el lanzador y, si toca, el vodka.exe. No publica nada si algo falla.
   empaquetar.py <modo> <carpeta descargas> <carpeta de trabajo> [vodka.exe nuevo]"""
import datetime, hashlib, json, os, pathlib, re, shutil, struct, subprocess, sys, zipfile
from comun import AMIGO, RAIZ, salida

modo, desc, trab = sys.argv[1], pathlib.Path(sys.argv[2]), pathlib.Path(sys.argv[3])
nuevo_exe = pathlib.Path(sys.argv[4]) if len(sys.argv) > 4 else None
sha = lambda p: hashlib.sha256(pathlib.Path(p).read_bytes()).hexdigest()
falla = lambda t: sys.exit("NO SE PUBLICA: " + t)

actual = json.loads((desc / "latest.json").read_text(encoding="utf-8-sig"))
zip_actual = desc / f"WISKY-{actual['tag']}.zip"
if sha(zip_actual).upper() != actual["sha"].upper():
    falla("el paquete publicado no coincide con su huella")
s = trab / "WISKY"
shutil.rmtree(s, ignore_errors=True); s.mkdir(parents=True)
with zipfile.ZipFile(zip_actual) as z:
    for i in z.infolist():
        n = i.filename.replace("\\", "/")
        if n.endswith("/"):
            continue
        p = (s / n).resolve()
        if not p.is_relative_to(s.resolve()):
            falla("ruta rara en el paquete")
        p.parent.mkdir(parents=True, exist_ok=True); p.write_bytes(z.read(i))
b = s / "bin"
# Sin el PSModulePath de PowerShell 7: con el, Windows PowerShell no encuentra sus propios comandos (Get-FileHash).
limpio = {k: v for k, v in os.environ.items() if k.upper() not in ("PSMODULEPATH", "WEBHOOK")}

# El lanzador de este repositorio.
for f in ("Lanzador Vodka.ps1", "WISKY.cs", "instalar.ps1"):
    shutil.copy(RAIZ / "lanzador" / f, s / f)
shutil.copy(RAIZ / "lanzador" / "wisky.ico", b / "wisky.ico")
shutil.rmtree(b / "fuentes", ignore_errors=True); shutil.copytree(RAIZ / "lanzador" / "fuentes", b / "fuentes")
(s / "WISKY.exe").unlink(missing_ok=True)
lz = b / "WISKY-lanzador.exe"; lz.unlink(missing_ok=True)
ps = ["powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass"]
sma = subprocess.run(ps + ["-Command", "[psobject].Assembly.Location"], capture_output=True, text=True, check=True, env=limpio).stdout.strip()
csc = pathlib.Path(os.environ["WINDIR"]) / "Microsoft.NET/Framework64/v4.0.30319/csc.exe"
r = subprocess.run([str(csc), "/nologo", "/target:winexe", "/optimize+", f"/out:{lz}", f"/win32icon:{b / 'wisky.ico'}",
                    f"/reference:{sma}", "/reference:System.Windows.Forms.dll", str(s / "WISKY.cs")], capture_output=True, text=True)
if r.returncode or not lz.exists():
    falla("no compila WISKY.exe: " + r.stdout)

hoy = datetime.datetime.now(datetime.timezone.utc).astimezone(__import__("zoneinfo").ZoneInfo("Europe/Madrid"))
if nuevo_exe:
    d = nuevo_exe.read_bytes()
    pe = struct.unpack_from("<I", d, 0x3C)[0]
    if d[:2] != b"MZ" or d[pe:pe + 4] != b"PE\0\0" or struct.unpack_from("<H", d, pe + 4)[0] != 0x8664 or len(d) < 20_000_000:
        falla("el vodka.exe compilado no parece bueno")
    for f in ("vodka.exe", "vodka.exe.pgo"):
        (b / f).write_bytes(d)
    (b / "limpiar.txt").unlink(missing_ok=True)
    (b / "perfil-origen.txt").write_text("amigo\n")
    (s / "BUILD.txt").write_text(f"VODKA {AMIGO['vodka']} ({AMIGO['vodka_commit'][:12]}), compilado en GitHub {hoy:%d/%m/%Y %H:%M} para {AMIGO['pc']} ({AMIGO['cpu']}) con PGO (su propia partida)\n")
if sha(b / "vodka.exe.oficial") != AMIGO["vodka_exe_oficial_sha256"]:
    falla("el vodka.exe oficial no es el de su autor")

# Prueba del lanzador sin ventanas, y fuera lo que deja.
env = {**limpio, "LANZADOR_PRUEBA": "1"}
subprocess.run(["powershell.exe", "-NoProfile", "-STA", "-ExecutionPolicy", "Bypass", "-File", str(s / "Lanzador Vodka.ps1")], env=env, timeout=300)
pr = s / "lanzador-prueba.txt"
texto = pr.read_text(encoding="utf-8-sig") if pr.exists() else "sin resultado"
print("Prueba del lanzador:", texto)
if not texto.startswith("OK"):
    falla("el lanzador no pasa la prueba")
for x in ("lanzador-prueba.txt", "lanzador.ini", "historial.csv", "copias-partidas", "logs", "data"):
    p = s / x
    shutil.rmtree(p) if p.is_dir() else p.unlink(missing_ok=True)

m = re.fullmatch(r"v(\d+)\.(\d+)\.(\d+)\.(\d+)", actual["tag"])
base = (hoy.year, hoy.month, hoy.day)
antes = tuple(map(int, m.groups()))
n = antes[3] + 1 if antes[:3] >= base else 1
tag = "v%d.%d.%d.%d" % ((antes[:3] if antes[:3] > base else base) + (n,))
(s / "version.txt").write_text(tag + "\n")

for p in s.rglob("*"):
    if p.is_file():
        if p.suffix.lower() == ".rpf" or "scarlett" in p.name.lower():
            falla(f"{p.name} es del juego")
        if p.stat().st_size < 5_000_000 and re.search(rb"api/webhooks/\d{10}", p.read_bytes()):
            falla(f"{p.name} lleva un enlace de Discord")

fuera = trab / "publicar"; shutil.rmtree(fuera, ignore_errors=True); fuera.mkdir()
zp = fuera / f"WISKY-{tag}.zip"
with zipfile.ZipFile(zp, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for p in sorted(s.rglob("*")):
        if p.is_file():
            z.write(p, p.relative_to(s).as_posix())
if zp.stat().st_size > 95_000_000:
    falla("el paquete pasa de 95 MB y GitHub no lo admite")
que = (f"Compilada para tu {AMIGO['pc']} y optimizada con tu partida." if nuevo_exe else (RAIZ / "lanzador" / "novedades.txt").read_text(encoding="utf-8").strip())
notas = "\n".join([f"WISKY {AMIGO['nombre']} {tag} (VODKA {AMIGO['vodka']})", que,
                   "Se actualiza desde el lanzador: Herramientas > Actualizar.",
                   "Codigo fuente: https://github.com/skuza-oss/vodka (GPL-3.0); los cambios estan en este repositorio."])
info = {"tag": tag, "fecha": hoy.isoformat(), "notas": notas,
        "url": f"https://raw.githubusercontent.com/noraxrodriguez-cyber/Wisky/descargas/{zp.name}",
        "tam": zp.stat().st_size, "sha": sha(zp).upper()}
(fuera / "latest.json").write_text(json.dumps(info, indent=2, ensure_ascii=False), encoding="utf-8")
salida(tag=tag, viejo=zip_actual.name, mb=round(info["tam"] / 1e6, 1))
