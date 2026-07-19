function shellQuote(value) {
    return "'" + String(value).replace(/'/g, "'\\''") + "'"
}

function regexEscape(value) {
    return String(value).replace(/[.*+?^${}()|[\]\\]/g, "\\$&")
}

function buildStopAnimatedWallpaperCommand(monitorName) {
    if (!monitorName || monitorName.length === 0)
        return ""

    const monitorRegex = regexEscape(monitorName)
    const mpvKillPattern = shellQuote("[m]pvpaper.*[[:space:]]" + monitorRegex + "([[:space:]]|$)")
    const weKillPattern = shellQuote("[l]inux-wallpaperengine.*[[:space:]]" + monitorRegex + "([[:space:]]|$)")

    let cmd = "pkill -f " + mpvKillPattern + " >/dev/null 2>&1 || true "
    cmd += " ; for i in 1 2 3 4 5; do pgrep -f " + mpvKillPattern + " >/dev/null 2>&1 || break; sleep 0.1; done"
    cmd += " ; pkill -f " + weKillPattern + " >/dev/null 2>&1 || true "
    cmd += " ; for i in 1 2 3 4 5; do pgrep -f " + weKillPattern + " >/dev/null 2>&1 || break; sleep 0.1; done"
    return cmd
}

function buildApplyVideoCommand(monitorName, path) {
    const monitorArg = shellQuote(monitorName)
    const wallpaperArg = shellQuote(path)
    // const mpvOptions = shellQuote("hwdec=vaapi-copy vaapi-device=/dev/dri/renderD129 vo=gpu-next loop --no-keepaspect-window --video-unscaled=no --panscan=1.0")
    // const mpvOptions = shellQuote("loop --no-keepaspect-window --video-unscaled=no --panscan=1.0")
    const mpvOptions = shellQuote("loop --no-keepaspect-window")

    let cmd = "command -v mpvpaper >/dev/null 2>&1 || exit 127"
    cmd += " ; " + buildStopAnimatedWallpaperCommand(monitorName)
    //cmd += " ; LIBVA_DRIVER_NAME=radeonsi mpvpaper -o " + mpvOptions + " " + monitorArg + " " + wallpaperArg
    cmd += " ; mpvpaper -o " + mpvOptions + " " + monitorArg + " " + wallpaperArg
    return cmd
}

function buildApplyImageCommand(monitorName, path) {
    const wallpaperArg = shellQuote(path)

    let cmd = "command -v hyprctl >/dev/null 2>&1 || exit 127"
    cmd += " ; " + buildStopAnimatedWallpaperCommand(monitorName)
    cmd += " ; pgrep -x hyprpaper >/dev/null 2>&1 || (hyprpaper >/dev/null 2>&1 & sleep 0.2)"
    cmd += " ; hyprctl hyprpaper preload " + wallpaperArg
    cmd += " ; hyprctl hyprpaper wallpaper " + shellQuote(monitorName + "," + path)
    cmd += " ; hyprctl hyprpaper unload unused >/dev/null 2>&1 || true"
    return cmd
}

function buildApplyWallpaperEngineCommand(monitorName, path) {
    const monitorArg = shellQuote(monitorName)
    const wallpaperArg = shellQuote(path)

    let cmd = "command -v linux-wallpaperengine >/dev/null 2>&1 || exit 127"
    cmd += " ; " + buildStopAnimatedWallpaperCommand(monitorName)
    cmd += " ; linux-wallpaperengine --silent --screen-root " + monitorArg + " --fps 60 " + wallpaperArg
    return cmd
}
