<div align="center">

# Tenebrae QuickShell

Un Shell modular en Quickshell para Hyprland.

</div>

<!-- Badges -->
<div align="center">

[![Status](https://img.shields.io/badge/Status-En%20Desarrollo-blue?logo=devdotto&style=for-the-badge)](https://github.com/Xardax88/Tenebrae-shell/)
[![Quickshell](https://img.shields.io/badge/QUICKSHELL-black?style=for-the-badge&color=bb9af7&labelColor=1a1b26&logo=qt&logoColor=white)](https://github.com/quickshell-mirror/quickshell)
![GitHub Commit](https://img.shields.io/github/last-commit/Xardax88/Tenebrae-Shell?&style=for-the-badge&color=8ad7eb&logo=git&logoColor=D9E0EE&labelColor=1E202B)
![GitHub Size](https://img.shields.io/github/repo-size/Xardax88/Tenebrae-Shell?color=86dbce&label=SIZE&logo=protondrive&style=for-the-badge&logoColor=D9E0EE&labelColor=1E202B)
[![GitHub License](https://img.shields.io/github/license/Xardax88/Tenebrae-Shell?logo=readme&logoColor=fff&style=for-the-badge&labelColor=101418&color=b9c8da)](https://img.shields.io/github/license/Xardax88/Tenebrae-Shell/LICENSE)

</div>

---

> [!WARNING]
> Este shell esta pensado para usarse en Hyperland 0.55. Si no tienes esta vercion el mismo podria funcionar mal.

## Tabla de Contenidos
- [Tenebrae QuickShell](#tenebrae-quickshell)
  - [Tabla de Contenidos](#tabla-de-contenidos)
  - [Características](#características)
  - [Modo de uso](#modo-de-uso)
    - [Flujo del Selector de Wallpapers](#flujo-del-selector-de-wallpapers)
    - [Flujo del clipboard](#flujo-del-clipboard)
    - [Comandos IPC](#comandos-ipc)
  - [Configuración](#configuración)
  - [Pre Requisitos](#pre-requisitos)
    - [Dependencias del sistema](#dependencias-del-sistema)
    - [Compatibilidad](#compatibilidad)
  - [Instalación](#instalación)
  - [Troubleshooting](#troubleshooting)
  - [Autor](#autor)
  - [Licencia](#licencia)

---

<div align="center">

## Características
</div>

- Carrusel de sellccion de wallpapers:
  - Soporte para imagenes, videos y Wallpaper Engine.
  - Persistencia de selección en JSON.
  - Restauración automática al iniciar.
  - Generación y caché de miniaturas.
- Panel de emojis en grilla:
  - Click para copiar
  - Pegado automatico opcional con `wtype`
- Widget de clipboard en panel inferior:
  - Historial real vía `cliphist`
  - Miniaturas para entradas de imagen
  - Click para copiar y pegar (si `wtype` esta disponible)
- Aplicación por monitor (Soporte multiples monitores).

---

<div align="center">

## Modo de uso
</div>

- Agrega el shell al inicio del sistema en el `hyprland.lua`
```lua
-- hyprland.lua
hl.on("hyprland.start", function()
  hl.exec("qs -c Tenebrae-shell")
end)
```

- Luego agrega los binds
```lua
-- hyprland.lua
hl.bind(
  mainMod .. " + SHIFT + V", 
  hl.dsp.exec_cmd("quickshell ipc -c Tenebrae-shell call clipboardPanel toggle")
)

hl.bind(
  mainMod .. " + W", 
  hl.dsp.exec_cmd("quickshell ipc -c Tenebrae-shell call wallpaperPanel toggle")
)
```

- Adicioanl: Si aun no lo has hecho, no olvides agregar la configuracion de trasparecia y de blur al `hyprland.lua`
```lua
-- hyprland.lua
hl.layer_rule({
	match = { namespace = "quickshell" },
	ignore_alpha = 0.5,
	blur = true, -- Opcional, si se desea aplicar el efecto de desenfoque.
})
```
### Flujo del Selector de Wallpapers
1. Abrir panel con IPC `wallpaperPanel`.
2. El usuario selecciona un wallpaper en el carrusel.
3. Se guarda la selección en `wallpaper-selection.json`.
4. Se aplica por monitor con backend según tipo.
5. Al iniciar, el widget restaura las selecciones guardadas por monitor.

### Flujo del clipboard
1. Abrir panel con IPC `clipboardPanel`.
2. El widget refresca historial una vez al abrir.
3. Si una entrada es imagen, genera preview en cache.
4. Al click en una fila:
  - decodifica y copia al clipboard
  - intenta pegar automáticamente si `wtype` está disponible

### Comandos IPC

- `quickshell ipc -c Tenebrae-shell call wallpaperPanel toggle`
- `quickshell ipc -c Tenebrae-shell call wallpaperPanel show`
- `quickshell ipc -c Tenebrae-shell call wallpaperPanel hide`
- `quickshell ipc -c Tenebrae-shell call clipboardPanel toggle`
- `quickshell ipc -c Tenebrae-shell call clipboardPanel show`
- `quickshell ipc -c Tenebrae-shell call clipboardPanel hide`
- `quickshell ipc -c Tenebrae-shell call emojiPanel toggle`
- `quickshell ipc -c Tenebrae-shell call emojiPanel show`
- `quickshell ipc -c Tenebrae-shell call emojiPanel hide`

---

<div align="center">

## Configuración
</div>

La configuracion vive en `config.js` y se divide en bloques:

- **`colors`**: Define la paleta de colores utilizada en la interfaz.
  - `bg`, `bgDark`, `fg`, `cian`, `purple`, `red`, `yellow`, `blue`
- **`general`**: Ajustes globales de la apariencia.
  - `fontFamily`: Familia de fuentes principal.
  - `fontSize`: Tamaño de fuente base.
  - `alpha`: Nivel de transparencia general.
- **`bar`**: Configuración de la barra (si aplica).
  - `height`: Altura de la barra.
  - `radius`: Radio de los bordes.
- **`panel`**: Propiedades de los paneles flotantes.
  - `animationDuration`: Duración de las animaciones.
  - `radius`: Radio de los bordes del panel.
  - `bottomRevealOffset`, `hiddenOffset`: Posicionamiento y ocultación.
  - `unmountDelay`: Retardo antes de desmontar el componente.
  - `shadow*`: Propiedades de la sombra.
- **`widgets`**: Ajustes específicos para cada widget.
  - `wallpaper.*`, `clipboard.*`, `emoji.*`
- **`data`**: Rutas a los directorios de contenido.
  - `urlWallpaperEngine`: Ruta a los wallpapers de Wallpaper Engine.
  - `urlVideoWallpaper`: Ruta a los wallpapers de video.
  - `urlImageWallpaper`: Ruta a los wallpapers de imagen.

> [!TIP]
> Para un look mas suave, sube `panel.shadowRadius` y baja `general.alpha` ligeramente.

---

<div align="center">

## Pre Requisitos
</div>

### Dependencias del sistema

Asegúrate de tener instalados los siguientes paquetes en tu sistema:

- **Entorno de escritorio**:
  - `Hyprland`
  - `Quickshell`
- **Gestión de Wallpapers**:
  - `mpvpaper` (para wallpapers de video)
  - `hyprpaper` / `hyprctl` (para wallpapers de imagen)
  - `linux-wallpaperengine` (para wallpapers de Wallpaper Engine)
- **Utilidades de Clipboard**:
  - `cliphist` (para el historial del portapapeles)
  - `wl-clipboard` (incluye `wl-copy`)
  - `wtype` (opcional, para pegado automático)
- **Otras utilidades**:
  - `ffmpeg` (para la generación de miniaturas)
  - `file` (para la detección de tipos MIME)

### Compatibilidad
- **Entorno objetivo**: Wayland + Hyprland.
- El selector de wallpapers funciona con múltiples monitores.
- El widget de clipboard usa `cliphist`; si no está disponible, no mostrará historial.
- Si `wtype` no está instalado, no habrá pegado automático (solo copia al clipboard).

---

<div align="center">

## Instalación
</div>

1. Clona este repositorio en tu directorio de configuración de `quickshell`:
   ```sh
   git clone https://github.com/Xardax88/Tenebrae-shell.git ~/.config/quickshell/tenebrae-shell
   ```
2. Asegúrate de que todas las [dependencias](#dependencias-del-sistema) estén instaladas.
3. Configura `hyprland` para lanzar el shell y manejar los atajos de teclado como se indica en la sección [Modo de uso](#modo-de-uso).
4. Personaliza el archivo `config.js` según tus preferencias.

---

<div align="center">

## Troubleshooting
</div>

- **El panel de clipboard aparece vacío**:
  - Verifica que `cliphist` esté instalado y funcionando (`cliphist list | head`).
- **No pega automáticamente al seleccionar una fila**:
  - Verifica que `wtype` esté instalado.
  - Asegúrate de que la ventana destino tenga foco.
- **Un wallpaper de video no se aplica**:
  - Verifica que `mpvpaper` esté en tu `PATH`.
  - Prueba manualmente: `mpvpaper -o "loop" <MONITOR> <RUTA_VIDEO>`.
- **Un wallpaper de imagen no se aplica**:
  - Verifica `hyprpaper` y `hyprctl`.
  - Prueba manualmente: `hyprctl hyprpaper wallpaper "<MONITOR>,<RUTA_IMAGEN>"`.
- **El panel se ve mal o las sombras son muy duras**:
  - Asegúrate de haber añadido la `layer_rule` a tu configuración de Hyprland.

---

<div align="center">

## Formato de persistencia de los wallpapers
</div>

```json
{
  "byMonitor": {
    "DP-1": {
      "wallpaper": "/ruta/archivo",
      "type": "video"
    }
  }
}
```

---

<div align="center">

## Licencia
</div>

- Este proyecto está licenciado bajo la Licencia MIT. Consulta el archivo `LICENSE` para más detalles.
