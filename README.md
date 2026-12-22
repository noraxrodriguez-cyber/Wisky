# WISKY

WISKY es **VODKA 0.8.1** ([skuza-oss/vodka](https://github.com/skuza-oss/vodka)) compilado y preparado para un PC
concreto (**Ryzen 7 2700X + RTX 3060 12 GB**), con un lanzador propio y actualizaciones automáticas.

No incluye ningún archivo del juego ni partidas: solo el programa (VODKA) y el lanzador.

## Instalar

1. Descarga **[`Instalar WISKY.exe`](https://github.com/noraxrodriguez-cyber/Wisky/raw/descargas/Instalar%20WISKY.exe)** (rama [`descargas`](../../tree/descargas)).
2. Ábrelo, elige carpeta y pulsa Instalar. Después se abre solo el instalador, que te pide la carpeta del juego y
   descarga lo que falta (de Microsoft, NVIDIA y AMD).

## Actualizar

Automático: al abrir el lanzador mira `latest.json` de la rama `descargas`. Si hay una versión nueva, **Herramientas → Actualizar**.
Cada versión lleva su `WISKY-<versión>.zip` y su SHA-256; el lanzador lo comprueba antes de instalar.

## Qué lleva

- VODKA 0.8.1 compilado para Zen+ (`-C target-cpu=znver1`) y optimizado con PGO, más una versión "perfiladora"
  para hacer el perfilado en el propio PC desde el lanzador.
- Los cambios sobre VODKA están en [`cambios/`](cambios/) y el código del lanzador en [`lanzador/`](lanzador/).

## Licencia

VODKA es software libre (GPL-3.0); su código fuente completo está en
[github.com/skuza-oss/vodka](https://github.com/skuza-oss/vodka) (etiqueta `v0.8.1`). Las licencias de VODKA y de los
componentes que usa van dentro de cada paquete (`LICENSE.txt` y `licenses/`).
