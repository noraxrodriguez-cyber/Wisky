"""Mensaje final a Discord; si algo ha fallado, con el registro del paso que fallo."""
import json, os, re, urllib.request, uuid
from comun import AGENTE, AMIGO, avisar, webhook

e = os.environ
enlace = f"{e['GITHUB_SERVER_URL']}/{e['GITHUB_REPOSITORY']}/actions/runs/{e['GITHUB_RUN_ID']}"
modo, bien = e["MODO"], e["BIEN"] == "true"


class SinClave(urllib.request.HTTPRedirectHandler):
    """El registro se sirve desde otro servidor: alli no va la clave de GitHub."""
    def redirect_request(self, *a):
        n = super().redirect_request(*a)
        if n:
            n.remove_header("Authorization")
        return n


def github(ruta):
    r = urllib.request.Request(f"{e['GITHUB_API_URL']}/repos/{e['GITHUB_REPOSITORY']}/actions/{ruta}",
                               headers={**AGENTE, "Authorization": f"Bearer {e['GITHUB_TOKEN']}"})
    return urllib.request.build_opener(SinClave).open(r, timeout=60).read()


def registro():
    for j in json.loads(github(f"runs/{e['GITHUB_RUN_ID']}/jobs"))["jobs"]:
        if j["conclusion"] in ("failure", "timed_out"):
            t = re.sub(r"\x1b\[[0-9;]*m", "", github(f"jobs/{j['id']}/logs").decode("utf8", "replace"))
            return j["name"], "\n".join(re.sub(r"^\S+Z ", "", x) for x in t.splitlines()[-1500:])
    return None, ""


def con_archivo(texto, nombre, datos):
    f = uuid.uuid4().hex
    carta = json.dumps({"username": "WISKY · GitHub", "content": texto[:1900], "allowed_mentions": {"parse": []}})
    cuerpo = (f'--{f}\r\nContent-Disposition: form-data; name="payload_json"\r\nContent-Type: application/json\r\n\r\n{carta}\r\n'
              f'--{f}\r\nContent-Disposition: form-data; name="files[0]"; filename="{nombre}"\r\nContent-Type: text/plain\r\n\r\n').encode()
    cuerpo += datos.encode() + f"\r\n--{f}--\r\n".encode()
    urllib.request.urlopen(urllib.request.Request(webhook(), data=cuerpo, headers={**AGENTE, "Content-Type": f"multipart/form-data; boundary={f}"}), timeout=60)


if modo.startswith("prueba") and bien:
    texto = "🧪 Prueba superada: no se ha publicado nada."
elif bien:
    texto = f"✅ **WISKY {e['TAG']}** publicado. A {AMIGO['corto']} le saldrá «Nueva versión» al abrir el lanzador."
else:
    texto = (f"🧪 La prueba ha fallado: <{enlace}>" if modo.startswith("prueba") else
             f"❌ No se ha podido hacer la versión de {AMIGO['corto']} y **no se ha publicado nada**. Pásale esto a Claude: <{enlace}>")
    try:
        paso, datos = registro()
        if datos and webhook():
            con_archivo(f"{texto}\nHa fallado en «{paso}». Te dejo el registro.", "registro.txt", datos)
            raise SystemExit(0)
    except (OSError, KeyError, ValueError) as x:
        print("No se pudo adjuntar el registro:", type(x).__name__)
avisar(texto)
