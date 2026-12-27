# LMB-Amigo 4060 Ti: GTA VI en PC, listo para jugar

Un doble clic para jugar a **tu propia copia** de GTA VI de Xbox Series con
[larp-more-better](https://github.com/larp-more-better/larp-more-better) (LMB) **0.8.1** y unos ajustes ya probados
en una NVIDIA de 8 GB.

No trae nada del juego ni de LMB: descarga LMB de su GitHub oficial y comprueba su huella.

## Cómo se usa

1. **[Descarga el zip](https://github.com/MoradGE/LMB-Amigo/archive/refs/heads/rtx-4060-ti.zip)** y descomprímelo en una carpeta **nueva**, por
   ejemplo `C:\Juegos\LMB-Amigo-4060Ti`. Deja **15 GB libres**.
2. Doble clic en **`Jugar GTA VI.cmd`**. Si Windows avisa, pulsa *Más información → Ejecutar de todas formas*.
3. Elige **tu partida de LMB 0.6.3** en la ventana que sale. Si no aparece, pulsa **Otra carpeta...** y busca la
   carpeta de tu LMB 0.6.3.
4. Si Windows pide **permiso de administrador**, pulsa **Sí**. Es para el perfil de NVIDIA: sin él, el juego puede
   cerrarse.

Y ya está. **La primera vez tarda media hora o más**, porque prepara los shaders. Solo pasa una vez.

A partir de ahí, usa el acceso directo **"GTA VI (LMB 0.8.1)"** del Escritorio. No cierres la ventana negra mientras
juegas.

## Qué deja configurado

| | |
|---|---|
| Consola | Xbox Series X |
| Resolución | 1920x1080 |
| DLSS | Ray Reconstruction en Calidad, preset F |
| Ray tracing | Encendido, con reflejos nítidos (*crisp*) |
| Pelo | Memoria y simulación en ultra |
| Texturas | Completas, sin que LMB las rebaje al llenarse la VRAM |
| Frame generation | DLSS 2x, con Reflex |
| Perfil de NVIDIA | 2048 MB de memoria de shaders, lo que pide LMB |

Si tu 4060 Ti es la de 16 GB, LMB usa además un almacén de texturas mayor.

## Tu partida

La de la 0.6.3 **no se toca**: se copia, y se comprueba archivo por archivo. Las dos versiones guardan por separado,
así que lo que juegues en una no aparece en la otra.

## Si algo no va

- **Has cambiado algo con F10 y quieres volver:** cierra el juego y abre `Restaurar ajustes.cmd`.
- **No trajiste la partida, o quieres traerla otra vez:** `Traer partida.cmd`. Si ya habías jugado aquí, esa partida
  se guarda antes en `LMB-0.8.1\copias-partida`.
- **Conduces con mando:** en F10, quita la conducción con teclado.
- **Tu monitor es de más de 1080p:** puedes subir la resolución en F10, pero gasta más VRAM y bajan los fps.
- **Se cierra yendo rápido en coche tras un buen rato:** es un fallo conocido de LMB cuando se llena la VRAM. Guarda
  a menudo y reinicia el juego cada hora y media. Si se repite, baja en F10 los reflejos *crisp* a normal.
- **Va lento:** F9 enseña los fps. Baja la calidad del RR a *Equilibrado*, con el juego recién abierto.
- **Quieres volver a la 0.6.3:** ábrela como siempre. Sigue en su carpeta, igual que estaba.

## Licencia

larp-more-better es GPL-3.0 y se descarga de su
[página oficial](https://github.com/larp-more-better/larp-more-better/releases/tag/v0.8.1).
