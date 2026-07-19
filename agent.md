# agent.md

## Proyecto
Shell modular en Quickshell para Hyprland con widgets de:
- selector de wallpapers multi-monitor
- clipboard con historial real
- emoji picker para copiar/pegar rapido

## Objetivos de Mantenimiento y Mejora
- Mantener cambios pequeños y localizados.
- Implementar mejoras progresivas para mejorar la usabilidad.
- No romper el flujo actual de aplicación por monitor.
- Optimizar el rendimiento de los widgets para una experiencia más fluida.
- Priorizar estabilidad sobre refactors agresivos.
- Validar siempre errores QML despues de editar.

## Arquitectura actual
- `shell.qml`: host central de panel unificado (IPC, animaciones, mount/unmount y cambio de contenido).
- `components/SharedFloatingPanelContent.qml`: contenedor visual reutilizable del panel (layout, radio, alpha, sombra).
- `widgets/WallpaperSelectorWidget.qml`: widget principal del selector.
- `widgets/ClipboardWidget.qml`: widget de clipboard en panel inferior.
- `widgets/EmojiPickerWidget.qml`: grid de emojis con copy/paste al click.
- `components/WallpaperSelectorHeader.qml`: controles superiores (monitor, metodo, busqueda).
- `components/WallpaperCard.qml`: tarjeta del carrusel.
- `components/CarouselControls.qml`: botones de navegacion del carrusel.
- `utils/wallpaper-utils.js`: helpers de texto, ratio y thumbnails.
- `utils/wallpaper-selection.js`: parse/migracion/consulta de seleccion.
- `utils/wallpaper-commands.js`: comandos shell para aplicar/stop wallpapers.
- `config.js`: configuracion por secciones (`general`, `panel`, `widgets`, `data`).
- `wallpaper-selection.json`: estado persistente por monitor.

## Reglas Funcionales y Convenciones Clave
- El estado persistente preferido es `byMonitor`:
  - `byMonitor.<monitor>.wallpaper`
  - `byMonitor.<monitor>.type`
- Mantener compatibilidad con formato legacy (single monitor) al leer JSON.
- Al aplicar un wallpaper por monitor se debe detener solo la instancia de ese monitor.
- Evitar el uso de `killall` global para no afectar otros monitores.
- Documentar todos los cambios en la versión actual del proyecto.
- En clipboard, refrescar historial solo al abrir el panel (no polling continuo).

## Backends por tipo
- `video`: `mpvpaper`.
- `image`: `hyprpaper` via `hyprctl hyprpaper ...`.
- `wallpaperengine`: `linux-wallpaperengine --silent --screen-root <monitor> --fps 60 <path>`.

## Convenciones UI
- Selector de wallpapers:
  - marco purple para item seleccionado
  - check en esquina para wallpaper aplicado
  - badge de tipo (image/video/wallpaperengine)
  - badge de relacion de aspecto para image/video
- Clipboard:
  - panel inferior con `margin.bottom = -25`
  - separador final de 20px para no cortar contenido
  - filas con marco purple en seleccion
  - filas con imagen de mayor altura y preview conservando aspecto
- Mantener consistencia de radios entre marco y previews.
- Usar tipografia desde `general.fontFamily` y tamanos configurables por widget.
- Mantener la sombra del panel configurable via `panel.shadow*`.

## Checklist y Pruebas Antes de Cerrar Cambios
1. Verificar que no haya errores en `shell.qml` y `widgets/WallpaperSelectorWidget.qml`.
2. Confirmar que cambiar de tipo mata/reemplaza correctamente por monitor.
3. Confirmar que el check de aplicado coincide con `wallpaper-selection.json`.
4. Confirmar que la restauracion al inicio aplica por monitor.
5. Confirmar que `clipboardPanel` abre, carga historial y pega al seleccionar item.
6. Confirmar que `emojiPanel` abre, permite desplazamiento y copia/pega con un clic.
7. Confirmar que hacer clic fuera del panel lo cierra sin bloquear la entrada en el escritorio.
- Verificar que los widgets no interfieran con las acciones del usuario durante su uso.

## Siguientes pasos recomendados
- Implementar una barra de sistema con hora, control de workspaces, volumen, red, wifi y bluetooth, y un systray.
- Crear un contenedor para registrar multiples widgets desde `shell.qml`.
- Separar IPC en componente/modulo dedicado del selector.
- Hacer configurable `fps` y timeouts desde `config.js`.
- Agregar filtrado/busqueda en clipboard y acciones de borrar entrada.

