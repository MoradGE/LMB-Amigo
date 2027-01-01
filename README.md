# Darner-Amigo RTX 4080: GTA VI en PC a 1440p, a tope

Un doble clic para jugar a **tu propia copia** de GTA VI de Xbox Series con
[Darner](https://git.gtahub.st/TrustNo1/Darner) **v2026.12.30.01** y unos ajustes altos ya hechos para una RTX 4080 de
16 GB y un monitor de 1440p.

No trae nada del juego, ni de Darner, ni de NVIDIA: descarga cada cosa de su sitio oficial y la comprueba.

## Cómo se usa

1. **[Descarga el zip](https://github.com/MoradGE/LMB-Amigo/archive/refs/heads/Darner-amigo.zip)** y descomprímelo en una
   carpeta **nueva**, por ejemplo `C:\Juegos\Darner-Amigo`. Deja **15 GB libres**.
2. Doble clic en **`Jugar GTA VI.cmd`**. Si Windows avisa, pulsa *Más información → Ejecutar de todas formas*.
3. Elige **tu partida** en la ventana que sale, o pulsa **Ahora no**. Si no aparece, pulsa **Otra carpeta...** y busca la
   carpeta de tu LMB.
4. Si Windows pide **permiso de administrador**, pulsa **Sí**. Es para el perfil de NVIDIA: sin él, el juego puede
   cerrarse.

**La primera vez prepara los shaders y puede tardar media hora.** No pulses *Play now*: si lo dejas terminar, luego no
da tirones por eso. Solo pasa una vez.

A partir de ahí, usa el acceso directo **"GTA VI (Darner)"** del Escritorio. No cierres la ventana negra mientras juegas.

- **F1**: ajustes. **F3**: fps.
- **Para salir:** F1 → la flecha junto a *Save* → *Save and close game*.

## Qué deja configurado

| | |
|---|---|
| Consola | Xbox Series X |
| Resolución | 2560x1440 |
| DLSS | Calidad, con Ray Reconstruction (modelo automático: el F con un driver 580 o posterior) |
| Ray tracing | Encendido, con reflejos en ultra y *Beer RR* (reflejos sin recortar) |
| **Pelo** | **Memoria y simulación en ultra** |
| Piel, personajes y ropa | Ultra |
| Texturas | Completas, con filtro anisotrópico 16x |
| Agua, niebla, partículas e iluminación | Ultra |
| Frame Generation | DLSS 2x, con Reflex |

Las **sombras por ray tracing** se quedan como vienen a propósito: el creador de Darner avisa de que subirlas puede parar
la gráfica y hacer desaparecer sombras.

## Si quieres más fps

Todo está en F1. Cambia una cosa cada vez, en este orden:

1. **Raw reflections (Beer RR)** → Off. Se aplica al reiniciar el juego.
2. **Upscaler mode** → Balanced.
3. **Reflection quality** → High. También al reiniciar.

Si te sobran fps, pon **Upscaler mode** en **Native (DLAA)**: es la imagen más nítida, y la que más gasta.

El pelo déjalo para el final, que es lo más bonito.

## Si algo no va

- **Se corta una descarga:** vuelve a abrir `Jugar GTA VI.cmd`. Sigue por donde iba.
- **Has cambiado algo y quieres volver:** cierra el juego y abre `Restaurar ajustes.cmd`.
- **Quieres traer la partida más tarde:** `Traer partida.cmd`. La original no se toca, y si ya habías jugado aquí, esa
  partida se guarda antes en `Darner\copias-partida`.
- **Se cierra o se para la gráfica:** apaga primero *Beer RR*. Si sigue igual, usa *Zip logs for a bug report* en F1 y
  mira el zip antes de enviárselo a nadie.
- **Tirones con FG a 3x:** el creador dice que pasa en algunas RTX 40. Déjalo en 2x.
- **Tu LMB** sigue en su carpeta, igual que estaba.

## Sin probar en una 4080

La instalación está probada, pero estos ajustes **no se han probado jugando en una RTX 4080**. Si va justo, empieza por
la lista de *más fps*.

## Licencia

Darner es GPL-3.0 y se descarga de su
[página oficial](https://git.gtahub.st/TrustNo1/Darner/releases/tag/v2026.12.30.01). Los archivos de DLSS son de NVIDIA y
se descargan de [su GitHub](https://github.com/NVIDIA-RTX/Streamline).
