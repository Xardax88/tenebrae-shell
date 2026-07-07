function parseJsonSafe(raw) {
    if (!raw || raw.length === 0)
        return ({})

    try {
        return JSON.parse(raw)
    } catch (e) {
        return ({})
    }
}

function buildSelectionPayload(raw, monitorName, path, type) {
    const current = parseJsonSafe(raw)

    let payload = ({})
    if (current && typeof current === "object" && !Array.isArray(current))
        payload = current

    if (!payload.byMonitor || typeof payload.byMonitor !== "object" || Array.isArray(payload.byMonitor)) {
        const migrated = ({})

        if (payload.monitor && payload.wallpaper) {
            migrated[String(payload.monitor)] = {
                wallpaper: String(payload.wallpaper),
                type: payload.type ? String(payload.type) : ""
            }
        }

        payload = { byMonitor: migrated }
    }

    payload.byMonitor[monitorName] = {
        wallpaper: path ? String(path) : "",
        type: type ? String(type) : ""
    }

    return payload
}

function isAppliedWallpaper(raw, monitorName, path, type) {
    if (!monitorName || monitorName.length === 0)
        return false

    const current = parseJsonSafe(raw)
    if (!current || typeof current !== "object" || Array.isArray(current))
        return false

    if (current.byMonitor && typeof current.byMonitor === "object" && !Array.isArray(current.byMonitor)) {
        const entry = current.byMonitor[monitorName]
        if (!entry || typeof entry !== "object")
            return false

        return String(entry.wallpaper || "") === String(path || "")
            && String(entry.type || "") === String(type || "")
    }

    return String(current.monitor || "") === monitorName
        && String(current.wallpaper || "") === String(path || "")
        && String(current.type || "") === String(type || "")
}

function restoreEntries(raw) {
    const current = parseJsonSafe(raw)
    if (!current || typeof current !== "object" || Array.isArray(current))
        return []

    const entries = []
    if (current.byMonitor && typeof current.byMonitor === "object" && !Array.isArray(current.byMonitor)) {
        const monitors = Object.keys(current.byMonitor)
        for (let i = 0; i < monitors.length; i++) {
            const monitorName = monitors[i]
            const entry = current.byMonitor[monitorName]
            if (!entry || typeof entry !== "object")
                continue

            const type = entry.type ? String(entry.type) : ""
            const path = entry.wallpaper ? String(entry.wallpaper) : ""
            if (path.length > 0)
                entries.push({ monitorName: monitorName, type: type, path: path })
        }
        return entries
    }

    if (current.monitor && current.wallpaper) {
        entries.push({
            monitorName: String(current.monitor),
            type: String(current.type || ""),
            path: String(current.wallpaper)
        })
    }

    return entries
}
