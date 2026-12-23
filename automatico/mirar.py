"""Decide que toca hacer: compilar un perfil nuevo, rehacer el lanzador, una prueba o nada."""
import json, os, pathlib, re, subprocess
from comun import AMIGO, adjunto, avisar, salida, webhook

ESTADO = pathlib.Path(os.environ["ESTADO"])
estado = json.loads(ESTADO.read_text()) if ESTADO.exists() else {}
modo = os.environ.get("MODO", "").strip()


def version_nueva():
    """Avisa una vez cuando sale un VODKA estable nuevo (no lo pone solo)."""
    try:
        t = subprocess.run(["git", "ls-remote", "--tags", "--refs", "https://git.gtahub.st/skuza/vodka"],
                           capture_output=True, text=True, timeout=60, check=True).stdout
    except (subprocess.SubprocessError, OSError):
        return
    num = lambda v: tuple(map(int, v.split(".")))
    vs = [m[1] for m in re.finditer(r"refs/tags/v(\d+\.\d+\.\d+)$", t, re.M)]
    ultima = max(vs, key=num, default="0.0.0")
    if num(ultima) > num(AMIGO["vodka"]) and estado.get("version_avisada") != ultima:
        avisar(f"🆕 Ha salido **VODKA {ultima}** (WISKY lleva la {AMIGO['vodka']}). Dile a Claude si quieres que la mire.")
        estado["version_avisada"] = ultima


if modo == "" and not webhook():
    print("::notice::Falta el secreto WEBHOOK_FER: no miro el buzon.")
    modo = "nada"
elif modo in ("", "perfil"):
    a = adjunto()
    if a is None:
        print("El buzon esta vacio.")
        modo = "nada"
    elif modo == "" and a["id"] == estado.get("perfil"):
        print("Ese perfil ya se intento.")
        modo = "nada"
    else:
        estado["perfil"] = a["id"]
        modo = "perfil"
        avisar(f"⚙️ Ha llegado el perfil de **{AMIGO['corto']}** ({a['filename']}). GitHub empieza a compilar su versión; avisaré al acabar.")
if webhook() and modo in ("nada", "perfil"):
    version_nueva()
ESTADO.write_text(json.dumps(estado, indent=2) + "\n")
salida(modo=modo)
