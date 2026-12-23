"""Deja en DESTINO los .profraw del perfil: del buzon o, en una prueba, de una ejecucion corta del perfilador."""
import io, os, pathlib, subprocess, sys, zipfile
from comun import AMIGO, RAIZ, adjunto, pedir

destino = pathlib.Path(sys.argv[2]); destino.mkdir(parents=True, exist_ok=True)
if sys.argv[1] == "perfil":
    a = adjunto()
    if a is None:
        raise SystemExit("El buzon esta vacio")
    z = zipfile.ZipFile(io.BytesIO(pedir(a["url"])))
    nombres = {n.replace("\\", "/").split("/")[-1]: n for n in z.namelist()}
    version = z.read(nombres["vodka-version.txt"]).decode("ascii", "replace").strip() if "vodka-version.txt" in nombres else "anterior"
    if version != AMIGO["vodka"]:
        raise SystemExit(f"El perfil es de VODKA {version} y ahora toca {AMIGO['vodka']}: tiene que repetir la partida")
    n = 0
    for info in z.infolist():
        if info.filename.lower().endswith(".profraw") and 0 < info.file_size < 500_000_000:
            n += 1
            (destino / f"{n}.profraw").write_bytes(z.read(info))   # nombre propio: no se usa ninguna ruta del zip
else:
    zip_actual = next(pathlib.Path(sys.argv[3]).glob("WISKY-v*.zip"))
    d = destino / "exe"; d.mkdir(exist_ok=True)
    with zipfile.ZipFile(zip_actual) as z:
        for i in z.namelist():
            b = i.replace("\\", "/")
            if b == "bin/vodka.exe.perfilar" or (b.startswith("bin/") and b.endswith(".dll") and b.count("/") == 1):
                (d / b[4:].replace("vodka.exe.perfilar", "vodka.exe")).write_bytes(z.read(i))
    env = {**os.environ, "LLVM_PROFILE_FILE": str(destino / "1.profraw"), "LARP_DATA_DIR": str(d / "data"), "LARP_CACHE_DIR": str(d / "cache")}
    r = subprocess.run([str(d / "vodka.exe"), "config"], env=env, capture_output=True, timeout=120)
    print("perfilador:", r.returncode, r.stdout[-300:].decode("utf8", "replace"), r.stderr[-300:].decode("utf8", "replace"))
crudos = [p for p in destino.glob("*.profraw") if p.stat().st_size]
print(f"{len(crudos)} archivo(s) de perfil, {sum(p.stat().st_size for p in crudos) // 1024} KB")
if not crudos:
    raise SystemExit("No hay ningun .profraw que sirva")
