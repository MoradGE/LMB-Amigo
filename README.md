# LMB-Amigo: GTA VI (PS5 Pro, Series X o Series S) en PC, en un clic

Launcher de un clic para jugar a **tu propia copia** de GTA VI de Xbox Series en PC con
[larp-more-better](https://github.com/larp-more-better/larp-more-better) v0.6.3 (GPL-3.0), para una NVIDIA RTX:

- **12 GB de VRAM o más** (RTX 4070 Ti, 4080, 4090...): PS5 Pro y Series X, la máxima calidad.
- **8 GB** (RTX 4060 Ti, 3060 Ti, 3070...): Series S.

Este paquete no trae nada del juego ni de LMB: descarga LMB de su GitHub oficial y comprueba su huella.

## Cómo se usa

1. Descarga este repositorio (botón verde **Code → Download ZIP**) y descomprímelo donde tengas sitio, por ejemplo
   `C:\Juegos\LMB-Amigo`. Necesitas unos **10 GB libres** para LMB y su caché de shaders.
2. Doble clic en **`Jugar LMB.cmd`**. Si Windows avisa de que el archivo viene de Internet, pulsa
   *Más información → Ejecutar de todas formas*.
3. La primera vez hace esto solo:
   - descarga larp-more-better v0.6.3 (unos 190 MB) y comprueba la huella SHA-256 del zip y de cada archivo;
   - te pide **la carpeta del juego** (la que tiene `game_scarlett_master.exe`), solo una vez;
   - en una **RTX 20 o 30** descarga además el **MFG Unlocker** 1.7.3 (comprobando su huella), que hace falta para
     que el FG de DLSS funcione en esas gráficas (las RTX 40 y 50 lo traen de serie);
   - crea el acceso directo **"LMB GTA VI"** en el Escritorio.
4. Sale el menú: eliges cómo jugar y se abre el juego. Las siguientes veces, doble clic en el acceso directo.

No cierres la ventana negra mientras juegas: es la que mantiene LMB abierto.

## Las seis opciones

El menú avisa de cuánta VRAM tiene tu gráfica y qué opciones te van.

| Opción | Qué es |
|---|---|
| **PS5 Pro - ajustes de LMB** | El preset *PS5 Pro* del creador, sin cambiar nada: Xbox Series X, resolución del monitor, gráficos en alto (BVH ultra, GI, reflejos y sombras altas), **Ray Reconstruction en equilibrado**, FG DLSS 2x, Reflex Boost. |
| **PS5 Pro - con nuestro RR** | El mismo preset, con **Ray Reconstruction preset F** (el modelo de DLSS 4.5) **en calidad**. La imagen más limpia. |
| **Series X - ajustes de LMB** | El preset *XSX* del creador, sin cambiar nada: Xbox Series X a 1440p, DLSS calidad (preset K), **sin RR**, FG DLSS 2x, Reflex Boost. |
| **Series X - con nuestro RR** | El mismo preset, con **Ray Reconstruction preset F en calidad**. |
| **Series S - ajustes de LMB** | El preset *Series S* del creador, sin cambiar nada: Xbox Series S a 1440p, DLSS equilibrado (preset K), **sin RR**, FG DLSS 2x. Para gráficas de 8 GB. |
| **Series S - con nuestro RR** | El mismo preset, con **Ray Reconstruction preset F en rendimiento**: la vegetación y las sombras se ven limpias y sigue yendo fluido en 8 GB. |

**¿Los ajustes de LMB ya traen RR?** El de PS5 Pro sí (en equilibrado, con el modelo que elija NVIDIA). Los de
Series X y Series S no: usan DLSS normal.

**¿Qué es RR?** DLSS Ray Reconstruction: el modelo de DLSS que, además de reescalar, limpia el ruido del trazado
de rayos (sombras, reflejos, luz) en vez de los filtros del juego. Se nota mucho en la vegetación y en las sombras
que, sin él, salen con "grano de tele antigua". Cuesta algo más que DLSS normal; con una 4080 va sobrado.

"Nuestro RR" solo añade tres líneas al `env.ini` de LMB (el archivo que el creador deja para estos ajustes):

```
LARP_UPSCALER = dlss-rr
LARP_DLSS_RR_PRESET = f
LARP_DLSS_RR_SCALE = quality        (performance en Series S)
```

Al elegir una opción "ajustes de LMB" esas líneas se quitan. Mientras juegas con "nuestro RR", esos tres ajustes
salen bloqueados en F10; todo lo demás se puede cambiar.

## Conducir con teclado

LMB trae apagado conducir con teclado: sin eso, en el coche se acelera y se frena con los clics del ratón. En el
menú está la casilla **"Conducir con teclado"**, marcada de serie: **W** acelera, **S** frena o da marcha atrás y
**Espacio** es el freno de mano. Si juegas con mando, quítala. (Pone `LARP_KEYBOARD_DRIVING = 1` en `env.ini`.)

## Shaders: ¿hay que prepararlos otra vez al cambiar de consola?

No. LMB tiene **una sola caché de shaders** (en `%LOCALAPPDATA%\larp-epoch3-frontier\cache-v06`) para Series S,
Series X y PS5 Pro, y no hay un paso de "warmup" aparte:

- **La primera partida** tarda en arrancar: LMB traduce y compila los shaders antes de dejarte jugar. Es una vez.
- **Cambiar entre las seis opciones no repite eso.** La primera vez que uses una opción nueva puede compilar
  un poco más dentro del juego (por ejemplo, los efectos de RR); después queda guardado.
- Solo se rehace entera si actualizas LMB a otra versión.

## Partidas

Las partidas de LMB están en `LMB\data`. Para seguir con tu partida de VODKA-Amigo, en el menú pulsa
**Traer partida de VODKA...** y elige la carpeta de VODKA-Amigo. Copia la partida (la de VODKA no se toca) y
antes guarda la que tenga LMB en `LMB\copias-partida`.

## Más

- **Perfil de NVIDIA:** la primera vez, LMB pide permiso de administrador para darle a `larp.exe` más memoria de
  shaders en el driver (sin eso el juego puede cerrarse con "Device Removed"). Solo afecta a `larp.exe`.
- **Dentro del juego:** F10 abre los ajustes rápidos, Shift+F10 el menú completo, F9 el rendimiento.
- **Launcher original de LMB:** está en el menú, por si quieres tocar algo a fondo.
- **Desde una consola** en esta carpeta: `"Jugar LMB.cmd" -Mode ps5pro-rr` abre directo una opción
  (`ps5pro`, `ps5pro-rr`, `seriesx`, `seriesx-rr`, `seriess`, `seriess-rr`); `-ChangeGame` vuelve a pedir la carpeta del juego;
  `-NoPlay` lo prepara todo sin abrir el juego.

## Licencias

larp-more-better es GPL-3.0 y se descarga de su
[página oficial](https://github.com/larp-more-better/larp-more-better/releases/tag/v0.6.3). Este launcher solo lo
descarga, lo comprueba y lo abre con sus propios scripts.
