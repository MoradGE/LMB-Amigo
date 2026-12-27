# LMB-Amigo: GTA VI en PC a máxima calidad, en un clic

Launcher de un clic para jugar a **tu propia copia** de GTA VI de Xbox Series en PC con
[larp-more-better](https://github.com/larp-more-better/larp-more-better) (LMB) **0.8.1**, para una NVIDIA RTX.

- **Modo de máxima calidad** (*High End PC*), por encima de PS5 Pro.
- **Beer RR** activado de serie, con la calidad del RR a elegir.
- **Texturas completas:** quitado el ajuste de LMB que las rebaja cuando se llena la VRAM.
- **Frame generation 2x.**
- **Botón para traer tu partida** de LMB 0.6.3.

> **¿Tienes una RTX 4060 Ti?** Usa la versión con todo ya ajustado:
> [descargar](https://github.com/MoradGE/LMB-Amigo/archive/refs/heads/rtx-4060-ti.zip) · [instrucciones](https://github.com/MoradGE/LMB-Amigo/tree/rtx-4060-ti#readme)

Este paquete no trae nada del juego ni de LMB: descarga LMB de su GitHub oficial y comprueba su huella.

## Cómo se usa

1. Descarga este repositorio (botón verde **Code → Download ZIP**) y descomprímelo en una carpeta **nueva**, por
   ejemplo `C:\Juegos\LMB-Amigo-081`. Deja unos **15 GB libres**.
2. Doble clic en **`Jugar LMB.cmd`**. Si Windows avisa de que el archivo viene de Internet, pulsa
   *Más información → Ejecutar de todas formas*.
3. La primera vez descarga LMB 0.8.1 (unos 220 MB) y te pide **la carpeta del juego**, la que tiene
   `game_scarlett_master.exe`. Si encuentra tu LMB 0.6.3, la toma de ahí.
4. En el menú, pulsa **Traer partida de LMB 0.6.3...** antes de jugar.
5. Pulsa **MÁXIMA CALIDAD**. LMB puede pedir permiso de administrador una vez, para darle más memoria de shaders a
   `larp.exe` en el driver de NVIDIA. Acéptalo: sin eso el juego puede cerrarse.

**La primera partida tarda bastante en arrancar** (media hora o más, según el procesador): LMB prepara los shaders
para esta versión. Es una sola vez. Las siguientes, usa el acceso directo **"LMB 0.8.1 GTA VI"** del Escritorio.

No cierres la ventana negra mientras juegas.

## Los modos

| Modo | Qué es |
|---|---|
| **MÁXIMA CALIDAD** | El *High End PC* de LMB: texturas, sombras, reflejos y agua en ultra. Pide 16 GB de VRAM. |
| **PS5 Pro** | Casi todo en alto. Algo menos de calidad y más fps. |
| **Series X** | Los gráficos de Xbox Series X. |
| **Series S** | Para gráficas de 8 GB. Mejor sin Beer RR y con el RR en rendimiento. |

Todos salen a la resolución de tu monitor y con frame generation 2x.

## Ray Reconstruction (RR)

RR es el DLSS que, además de reescalar, limpia el ruido del trazado de rayos. En el menú hay dos cosas distintas:

- **Beer RR:** si está marcado, los reflejos llegan a RR sin pasar por los filtros del juego y salen más nítidos.
  Gasta más VRAM. Al quitarlo se queda el RR normal.
- **Calidad del RR:** a qué resolución se dibuja el juego antes de reescalar. De más nítido a más rápido: *Nativa*,
  *Calidad*, *Equilibrado* (el de serie), *Rendimiento* y *Ultra rendimiento*.

La calidad también se cambia **dentro del juego con F10**. Beer RR, no: se aplica al volver a abrir el juego.

## Traer la partida de LMB 0.6.3

El botón busca tus partidas y te las enseña con la fecha del último guardado. Si no aparece la tuya, pulsa
**Otra carpeta...** y elige la carpeta de tu LMB 0.6.3.

- La partida original **no se toca**: solo se copia.
- Si ya habías jugado en esta versión, esa partida se guarda antes en `LMB-0.8.1\copias-partida`.
- Cada archivo copiado se comprueba.

Las partidas de las dos versiones van por separado: lo que juegues en una no aparece en la otra.

## Fallos conocidos de LMB 0.8.1

Son de LMB, no de este paquete:

- **Manchas negras en los reflejos de las nubes o del sol** con Beer RR
  ([aviso](https://github.com/larp-more-better/larp-more-better/issues/416)). Se quitan desactivando Beer RR.
- **Pérdida de nitidez a ratos ante algunos espejos y cristales** con RR
  ([aviso](https://github.com/larp-more-better/larp-more-better/issues/424)).
- **Cierres al poco de empezar en una RTX 4080**
  ([aviso](https://github.com/larp-more-better/larp-more-better/issues/438)). Es un caso, con otros añadidos
  instalados. Si te pasa, prueba el modo PS5 Pro.

**Volver a la 0.6.3:** no borres su carpeta. Este paquete no la toca, así que basta con abrirla como siempre.

## Si va justo

Por este orden: baja la calidad del RR a *Rendimiento*, quita **Beer RR** o usa el modo **PS5 Pro**. F9 enseña los fps.

## Más

- **Ajustes:** lo que cambies con F10 se conserva. Solo se reinicia al elegir en el menú otro modo distinto.
- **Conducir con teclado:** casilla del menú, marcada de serie (W acelera, S frena). Quítala si conduces con mando.
- **RTX 20 y 30:** se descarga además el MFG Unlocker 1.7.3, necesario para el frame generation de DLSS.
- **Desde una consola:** `"Jugar LMB.cmd" -Mode high_end_pc -Rr quality -Beer si` abre directo.
  Modos: `high_end_pc`, `ps5_pro`, `series_x`, `series_s`. RR: `native`, `quality`, `balanced`, `perf`, `ultra-perf`.
- **La versión anterior de este paquete** (LMB 0.6.3) sigue en la etiqueta
  [v1.1](https://github.com/MoradGE/LMB-Amigo/tree/v1.1).

## Licencias

larp-more-better es GPL-3.0 y se descarga de su
[página oficial](https://github.com/larp-more-better/larp-more-better/releases/tag/v0.8.1).
`launcher/modos.json` recoge los valores de sus modos, sacados de su código (GPL-3.0).
