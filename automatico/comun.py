"""Lo que comparten los pasos: configuracion, Discord y salidas de GitHub."""
import json, os, pathlib, urllib.error, urllib.request

RAIZ = pathlib.Path(__file__).resolve().parent.parent
AMIGO = json.loads((RAIZ / "automatico" / "amigo.json").read_text(encoding="utf-8"))
AGENTE = {"User-Agent": "WISKY (https://github.com/noraxrodriguez-cyber/Wisky, 1.0)"}


def webhook():
    return os.environ.get("WEBHOOK", "").strip().rstrip("/")


def pedir(url, datos=None, metodo=None, tope=20_000_000):
    cab = dict(AGENTE)
    if datos is not None:
        datos = json.dumps(datos).encode()
        cab["Content-Type"] = "application/json"
    try:
        with urllib.request.urlopen(urllib.request.Request(url, data=datos, headers=cab, method=metodo), timeout=60) as r:
            cuerpo = r.read(tope + 1)
    except urllib.error.HTTPError as e:
        # Sin la direccion: lleva la clave del webhook.
        raise SystemExit(f"El servidor contesto {e.code}") from None
    if len(cuerpo) > tope:
        raise SystemExit("La respuesta es demasiado grande")
    return cuerpo


def avisar(texto):
    if not webhook():
        print("(sin webhook) " + texto)
        return
    pedir(webhook(), {"username": "WISKY · GitHub", "content": texto[:1900], "allowed_mentions": {"parse": []}})


def adjunto():
    """El perfil que hay en el buzon, o None."""
    m = json.loads(pedir(f"{webhook()}/messages/{AMIGO['buzon']}"))
    for a in m.get("attachments", []):
        if a["filename"].startswith("PERFIL-WISKY") and a["filename"].endswith(".zip"):
            return a
    return None


def salida(**valores):
    with open(os.environ.get("GITHUB_OUTPUT", os.devnull), "a", encoding="utf-8") as f:
        for k, v in valores.items():
            print(f"{k}={v}")
            f.write(f"{k}={v}\n")
