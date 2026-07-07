function gcd(a, b) {
    let x = Math.abs(Math.round(a))
    let y = Math.abs(Math.round(b))
    while (y !== 0) {
        const t = x % y
        x = y
        y = t
    }
    return x || 1
}

function aspectLabelFromRatio(ratio) {
    if (!ratio || ratio <= 0)
        return ""

    if (ratio >= 2.2 && ratio <= 2.5)
        return "21:9"
    if (ratio >= 1.7 && ratio <= 1.9)
        return "16:9"

    const canonical = [
        { label: "21:9", value: 21 / 9 },
        { label: "16:9", value: 16 / 9 },
        { label: "32:9", value: 32 / 9 },
        { label: "16:10", value: 16 / 10 },
        { label: "3:2", value: 3 / 2 },
        { label: "4:3", value: 4 / 3 },
        { label: "5:4", value: 5 / 4 },
        { label: "1:1", value: 1 }
    ]

    let bestLabel = ""
    let bestDiff = 999
    for (let i = 0; i < canonical.length; i++) {
        const relDiff = Math.abs(ratio - canonical[i].value) / canonical[i].value
        if (relDiff < bestDiff) {
            bestDiff = relDiff
            bestLabel = canonical[i].label
        }
    }

    if (bestDiff <= 0.16)
        return bestLabel

    const precision = 100
    const num = Math.round(ratio * precision)
    const den = precision
    const div = gcd(num, den)
    return String(Math.round(num / div)) + ":" + String(Math.round(den / div))
}

function thumbKey(path) {
    return encodeURIComponent(path).replace(/%/g, "_")
}

function videoThumbPath(cacheDir, path) {
    return cacheDir + "/" + thumbKey(path) + ".jpg"
}

function wallpaperEngineThumbPath(cacheDir, path) {
    return cacheDir + "/" + thumbKey(path) + ".jpg"
}

function wallpaperEngineThumbPathFromName(cacheDir, name) {
    return cacheDir + "/" + String(name) + ".jpg"
}

function normalizedText(value) {
    return String(value || "").toLowerCase().trim()
}
