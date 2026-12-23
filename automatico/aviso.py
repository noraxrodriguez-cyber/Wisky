"""Mensaje final a Discord."""
import os
from comun import AMIGO, avisar
e = os.environ
enlace = f"{e['GITHUB_SERVER_URL']}/{e['GITHUB_REPOSITORY']}/actions/runs/{e['GITHUB_RUN_ID']}"
modo, bien = e["MODO"], e["BIEN"] == "true"
if modo.startswith("prueba"):
    t = "🧪 Prueba completa superada: no se ha publicado nada." if bien else f"🧪 La prueba ha fallado: <{enlace}>"
elif bien:
    t = f"✅ **WISKY {e['TAG']}** publicado. A {AMIGO['corto']} le saldrá «Nueva versión» al abrir el lanzador."
else:
    t = f"❌ No se ha podido hacer la versión de {AMIGO['corto']} y **no se ha publicado nada**. Pásale esto a Claude: <{enlace}>"
avisar(t)
