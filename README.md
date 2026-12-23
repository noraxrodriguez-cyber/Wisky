# WISKY

WISKY es **VODKA 0.9.0** ([skuza-oss/vodka](https://github.com/skuza-oss/vodka)) compilado y preparado para un PC
concreto (**Ryzen 7 2700X + RTX 3060 12 GB**), con un lanzador propio y actualizaciones automáticas.

No incluye ningún archivo del juego ni partidas: solo el programa (VODKA) y el lanzador.

## Instalar

1. Descarga **[`Instalar WISKY.exe`](https://github.com/noraxrodriguez-cyber/Wisky/raw/descargas/Instalar%20WISKY.exe)** (rama [`descargas`](../../tree/descargas)).
2. Ábrelo, elige carpeta y pulsa Instalar. Después se abre solo el instalador, que te pide la carpeta del juego y
   descarga lo que falta (de Microsoft, NVIDIA y AMD).

## Actualizar

Al abrir el lanzador mira `latest.json` de la rama `descargas`. Si hay una versión nueva, avisa: **Herramientas → Actualizar**.
Cada versión lleva su `WISKY-<versión>.zip` y su SHA-256; el lanzador lo comprueba antes de instalar.

## Horas jugadas

El lanzador apunta cada partida en `historial.csv` (solo en ese PC): horas, rachas, objetivos y cómo fue de fps. La primera
vez lee los registros que haya guardados.

## Informes y perfil por Discord

Si se pega un webhook de Discord en **Herramientas → Pegar enlace**, el lanzador manda allí el resumen de cada partida y,
al hacer el perfilado, el archivo `PERFIL-WISKY`. El enlace se guarda solo en ese PC (`informes.ini`) y nunca va en el paquete.

## Compilación automática

El lanzador deja el perfil en un mensaje fijo de Discord. [GitHub Actions](.github/workflows/wisky.yml) lo mira cada 5
minutos: si es nuevo compila la versión optimizada, prueba el lanzador, comprueba el paquete y lo publica en `descargas`.
Necesita el secreto `WEBHOOK_FER`. Los datos de cada amigo están en `automatico/amigo.json`.

## Qué lleva

- La versión oficial de VODKA 0.9.0, más una versión "perfiladora" compilada para Zen+ (`-C target-cpu=znver1`) con la
  que se hace el perfilado en el propio PC desde el lanzador. Con ese perfil se publica después una versión optimizada (PGO).
- Los cambios sobre VODKA están en [`cambios/`](cambios/) y el código del lanzador en [`lanzador/`](lanzador/).

## Licencia

VODKA es software libre (GPL-3.0); su código fuente completo está en
[github.com/skuza-oss/vodka](https://github.com/skuza-oss/vodka) (etiqueta `v0.9.0`). Las licencias de VODKA y de los
componentes que usa van dentro de cada paquete (`LICENSE.txt` y `licenses/`). La letra del lanzador es Barlow, con licencia
OFL ([`lanzador/fuentes`](lanzador/fuentes/Barlow-OFL.txt)). La ciudad de la portada es un dibujo propio.
