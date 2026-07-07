import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Io

import "config.js" as Config
import "components"
import "utils/wallpaper-utils.js" as WallpaperUtils
import "utils/wallpaper-selection.js" as WallpaperSelection
import "utils/wallpaper-commands.js" as WallpaperCommands


Scope {
    id: root
    property bool panelVisible: false
    property string searchQuery: ""
    property string wallpaperSelectionPath: Quickshell.shellRoot + "/wallpaper-selection.json"
    property string videoThumbCacheDir: Quickshell.cachePath("video-thumbs")
    property string videoThumbCommand: ""
    property int thumbRefreshToken: 0
    property string wallpaperEngineThumbCacheDir: Quickshell.cachePath("wallpaperengine-thumbs")
    property string wallpaperEngineThumbCommand: ""
    property int wallpaperEngineThumbRefreshToken: 0
    property string wallpaperEngineIndexCachePath: Quickshell.cachePath("wallpaperengine-index.tsv")
    property string wallpaperEngineIndexBuildCommand: ""
    property string wallpaperApplyCommand: ""
    property bool wallpapersRestoredAtStartup: false

    function shellQuote(value) {
        return WallpaperCommands.shellQuote(value)
    }

    function regexEscape(value) {
        return WallpaperCommands.regexEscape(value)
    }

    function gcd(a, b) {
        return WallpaperUtils.gcd(a, b)
    }

    function aspectLabelFromRatio(ratio) {
        return WallpaperUtils.aspectLabelFromRatio(ratio)
    }

    function thumbKey(path) {
        return WallpaperUtils.thumbKey(path)
    }

    function videoThumbPath(path) {
        return WallpaperUtils.videoThumbPath(root.videoThumbCacheDir, path)
    }

    function wallpaperEngineThumbPath(path) {
        return WallpaperUtils.wallpaperEngineThumbPath(root.wallpaperEngineThumbCacheDir, path)
    }

    function wallpaperEngineThumbPathFromName(name) {
        return WallpaperUtils.wallpaperEngineThumbPathFromName(root.wallpaperEngineThumbCacheDir, name)
    }

    function parseJsonSafe(raw) {
        return WallpaperSelection.parseJsonSafe(raw)
    }

    function generateWallpaperEngineThumbnails() {
        const basePath = Config.data.urlWallpaperEngine
        if (!basePath || basePath.length === 0)
            return

        let cmd = "mkdir -p " + root.shellQuote(root.wallpaperEngineThumbCacheDir)
        cmd += " ; find " + root.shellQuote(basePath) + " -mindepth 1 -maxdepth 1 -type d | while read -r dir; do "
        cmd += "name=$(basename \"$dir\"); "
        cmd += "thumb=" + root.shellQuote(root.wallpaperEngineThumbCacheDir) + "/$name.jpg; "
        cmd += "if [ ! -f \"$thumb\" ]; then "
        cmd += "input=\"\"; "
        cmd += "for candidate in \"$dir/preview.gif\" \"$dir/preview.jpg\" \"$dir/preview.jpeg\" \"$dir/preview.png\" \"$dir/preview.webp\" \"$dir/scene.pkg\"; do "
        cmd += "if [ -f \"$candidate\" ]; then input=\"$candidate\"; break; fi; "
        cmd += "done; "
        cmd += "if [ -z \"$input\" ]; then "
        cmd += "input=$(find \"$dir\" -maxdepth 2 -type f \\( -iname 'preview.*' -o -iname 'screenshot.*' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.bmp' -o -iname '*.gif' -o -iname '*.mp4' -o -iname '*.webm' -o -iname '*.mkv' -o -iname '*.mov' -o -iname '*.avi' \\) | head -n 1); "
        cmd += "fi; "
        cmd += "if [ -n \"$input\" ]; then ffmpeg -hide_banner -loglevel error -y -i \"$input\" -frames:v 1 -vf scale=640:-1 \"$thumb\" >/dev/null 2>&1 || true; fi; "
        cmd += "fi; "
        cmd += "done"

        root.wallpaperEngineThumbCommand = cmd
        wallpaperEngineThumbGenerator.running = true
    }

    function buildWallpaperEngineIndex() {
        const basePath = Config.data.urlWallpaperEngine
        if (!basePath || basePath.length === 0)
            return

        const cachePath = root.wallpaperEngineIndexCachePath
        const cacheDir = cachePath.slice(0, cachePath.lastIndexOf("/"))
        let cmd = "mkdir -p " + root.shellQuote(cacheDir)
        cmd += " ; tmp=" + root.shellQuote(cachePath + ".tmp")
        cmd += " ; : > \"$tmp\""
        cmd += " ; for dir in " + root.shellQuote(basePath) + "/*; do "
        cmd += "[ -d \"$dir\" ] || continue; "
        cmd += "id=$(basename \"$dir\"); "
        cmd += "title=\"$id\"; "
        cmd += "if [ -f \"$dir/project.json\" ]; then "
        cmd += "raw=$(grep -m1 -E '\"title\"[[:space:]]*:' \"$dir/project.json\" | sed -E 's/.*\"title\"[[:space:]]*:[[:space:]]*\"([^\"]*)\".*/\\1/' | tr '\t' ' '); "
        cmd += "[ -n \"$raw\" ] && title=\"$raw\"; "
        cmd += "fi; "
        cmd += "thumb=" + root.shellQuote(root.wallpaperEngineThumbCacheDir) + "/$id.jpg; "
        cmd += "printf '%s\\t%s\\t%s\\t%s\\n' \"$title\" \"$id\" \"$dir\" \"$thumb\" >> \"$tmp\"; "
        cmd += "done; "
        cmd += "LC_ALL=C sort -f \"$tmp\" > " + root.shellQuote(cachePath) + "; rm -f \"$tmp\""

        root.wallpaperEngineIndexBuildCommand = cmd
        wallpaperEngineIndexBuilder.running = true
    }

    function generateVideoThumbnails() {
        if (videoWallpaperModel.count === 0)
            return

        let cmd = "mkdir -p " + root.shellQuote(root.videoThumbCacheDir)

        for (let i = 0; i < videoWallpaperModel.count; i++) {
            const source = videoWallpaperModel.get(i, "filePath")
            const thumb = root.videoThumbPath(source)
            cmd += " ; if [ ! -f " + root.shellQuote(thumb) + " ]; then "
            cmd += "ffmpeg -hide_banner -loglevel error -y -ss 00:00:01 -i " + root.shellQuote(source)
            cmd += " -frames:v 1 -vf scale=640:-1 " + root.shellQuote(thumb) + " >/dev/null 2>&1 || true; fi"
        }

        root.videoThumbCommand = cmd
        videoThumbGenerator.running = true
    }

    function methodKey() {
        if (!methodSelector)
            return "image"

        if (methodSelector.currentText === "Imagen")
            return "image"
        if (methodSelector.currentText === "Video")
            return "video"
        if (methodSelector.currentText === "WallpaperEngine")
            return "wallpaperengine"
        return "all"
    }

    function normalizedText(value) {
        return WallpaperUtils.normalizedText(value)
    }

    function matchesSearch(value) {
        const query = root.normalizedText(root.searchQuery)
        if (query.length === 0)
            return true

        return root.normalizedText(value).indexOf(query) !== -1
    }

    function shouldIncludeType(type) {
        const key = root.methodKey()
        return key === "all" || key === type
    }

    function saveWallpaperSelection(path, type) {
        const monitorName = floatingPanel.screen ? String(floatingPanel.screen.name) : "unknown"
        const payload = WallpaperSelection.buildSelectionPayload(
            wallpaperSelectionFile.text(),
            monitorName,
            path,
            type
        )
        wallpaperSelectionFile.setText(JSON.stringify(payload, null, 2) + "\n")
    }

    function currentTargetMonitorName() {
        if (monitorSelector && monitorSelector.currentText && monitorSelector.currentText.length > 0)
            return String(monitorSelector.currentText)
        if (floatingPanel.screen)
            return String(floatingPanel.screen.name)
        return ""
    }

    function isAppliedWallpaper(path, type) {
        const monitorName = root.currentTargetMonitorName()
        return WallpaperSelection.isAppliedWallpaper(
            wallpaperSelectionFile.text(),
            monitorName,
            path,
            type
        )
    }

    function stopAnimatedWallpaperForMonitor(monitorName) {
        return WallpaperCommands.buildStopAnimatedWallpaperCommand(monitorName)
    }

    function applyVideoWallpaperForMonitor(monitorName, path) {
        if (!path || path.length === 0 || !monitorName || monitorName.length === 0)
            return

        root.wallpaperApplyCommand = WallpaperCommands.buildApplyVideoCommand(monitorName, path)
        wallpaperApplyProcess.startDetached()
    }

    function applyImageWallpaperForMonitor(monitorName, path) {
        if (!path || path.length === 0 || !monitorName || monitorName.length === 0)
            return

        root.wallpaperApplyCommand = WallpaperCommands.buildApplyImageCommand(monitorName, path)
        wallpaperApplyProcess.startDetached()
    }

    function applyWallpaperEngineForMonitor(monitorName, path) {
        if (!path || path.length === 0 || !monitorName || monitorName.length === 0)
            return

        root.wallpaperApplyCommand = WallpaperCommands.buildApplyWallpaperEngineCommand(monitorName, path)
        wallpaperApplyProcess.startDetached()
    }

    function restoreSavedWallpapers() {
        if (root.wallpapersRestoredAtStartup)
            return

        const raw = wallpaperSelectionFile.text()
        if (!raw || raw.length === 0)
            return

        root.wallpapersRestoredAtStartup = true

        const entries = WallpaperSelection.restoreEntries(raw)
        for (let i = 0; i < entries.length; i++) {
            const entry = entries[i]
            if (entry.type === "video")
                root.applyVideoWallpaperForMonitor(entry.monitorName, entry.path)
            else if (entry.type === "image")
                root.applyImageWallpaperForMonitor(entry.monitorName, entry.path)
            else if (entry.type === "wallpaperengine")
                root.applyWallpaperEngineForMonitor(entry.monitorName, entry.path)
        }
    }

    function applySelectedWallpaper(path, type) {
        const monitorName = (monitorSelector && monitorSelector.currentText && monitorSelector.currentText.length > 0)
            ? String(monitorSelector.currentText)
            : (floatingPanel.screen ? String(floatingPanel.screen.name) : "")
        if (!path || path.length === 0 || monitorName.length === 0)
            return

        if (type === "video")
            root.applyVideoWallpaperForMonitor(monitorName, path)
        else if (type === "image")
            root.applyImageWallpaperForMonitor(monitorName, path)
        else if (type === "wallpaperengine")
            root.applyWallpaperEngineForMonitor(monitorName, path)
    }

    function addWallpaperEngineEntriesFromCache() {
        const raw = wallpaperEngineIndexFile.text()
        if (!raw || raw.length === 0)
            return false

        const lines = raw.split("\n")
        let added = 0

        for (let i = 0; i < lines.length; i++) {
            const line = lines[i]
            if (!line || line.length === 0)
                continue

            const parts = line.split("\t")
            if (parts.length < 4)
                continue

            const title = parts[0]
            const id = parts[1]
            const dir = parts[2]
            const thumb = parts[3]

            if (!root.matchesSearch(title))
                continue

            wallpaperCarouselModel.append({
                sourcePath: dir,
                sourceName: id,
                displayTitle: title,
                sourceType: "wallpaperengine",
                sourceThumbPath: thumb
            })
            added += 1
        }

        return added > 0
    }

    function addFolderEntries(folderModel, type) {
        if (!root.shouldIncludeType(type))
            return

        if (type === "wallpaperengine" && root.addWallpaperEngineEntriesFromCache())
            return

        for (let i = 0; i < folderModel.count; i++) {
            const path = folderModel.get(i, "filePath")
            const name = folderModel.get(i, "fileName")

            if (!root.matchesSearch(name))
                continue

            wallpaperCarouselModel.append({
                sourcePath: path,
                sourceName: name,
                displayTitle: name,
                sourceType: type,
                sourceThumbPath: type === "video"
                    ? root.videoThumbPath(path)
                    : (type === "wallpaperengine" ? root.wallpaperEngineThumbPathFromName(name) : "")
            })
        }
    }

    function sortWallpaperCarousel() {
        let currentSourcePath = ""
        if (imageCarousel
            && imageCarousel.currentIndex >= 0
            && imageCarousel.currentIndex < wallpaperCarouselModel.count) {
            const currentItem = wallpaperCarouselModel.get(imageCarousel.currentIndex)
            currentSourcePath = currentItem && currentItem.sourcePath ? currentItem.sourcePath : ""
        }

        const rows = []
        for (let i = 0; i < wallpaperCarouselModel.count; i++) {
            const item = wallpaperCarouselModel.get(i)
            rows.push({
                sourcePath: item && item.sourcePath ? item.sourcePath : "",
                sourceName: item && item.sourceName ? item.sourceName : "",
                displayTitle: item && item.displayTitle ? item.displayTitle : (item && item.sourceName ? item.sourceName : ""),
                sourceType: item && item.sourceType ? item.sourceType : "",
                sourceThumbPath: item && item.sourceThumbPath ? item.sourceThumbPath : ""
            })
        }

        rows.sort(function(a, b) {
            const at = (a.displayTitle || a.sourceName || "").toString()
            const bt = (b.displayTitle || b.sourceName || "").toString()
            return at.localeCompare(bt, "es", {sensitivity: "base"})
        })

        wallpaperCarouselModel.clear()
        for (let i = 0; i < rows.length; i++) {
            wallpaperCarouselModel.append(rows[i])
        }

        if (currentSourcePath.length > 0 && imageCarousel) {
            for (let i = 0; i < wallpaperCarouselModel.count; i++) {
                const row = wallpaperCarouselModel.get(i)
                if (row && row.sourcePath === currentSourcePath) {
                    imageCarousel.currentIndex = i
                    break
                }
            }
        }
    }

    function scheduleResort() {
        resortTimer.restart()
    }

    function rebuildWallpaperCarousel() {
        wallpaperCarouselModel.clear()
        root.addFolderEntries(imageWallpaperModel, "image")
        root.addFolderEntries(videoWallpaperModel, "video")
        root.addFolderEntries(wallpaperEngineModel, "wallpaperengine")
        root.sortWallpaperCarousel()
        root.generateVideoThumbnails()
        root.generateWallpaperEngineThumbnails()
    }

    function syncMonitorSelector() {
        if (!floatingPanel.screen)
            return

        for (let i = 0; i < Quickshell.screens.length; i++) {
            const candidate = Quickshell.screens[i]
            if (candidate && candidate.name === floatingPanel.screen.name) {
                monitorSelector.currentIndex = i
                return
            }
        }
    }

    function movePanelToPointerMonitor() {
        if (!Hyprland.focusedMonitor)
            return

        const monitorName = Hyprland.focusedMonitor.name
        for (let i = 0; i < Quickshell.screens.length; i++) {
            const candidate = Quickshell.screens[i]
            if (candidate && candidate.name === monitorName) {
                floatingPanel.screen = candidate
                root.syncMonitorSelector()
                return
            }
        }
    }

    Component.onCompleted: {
        root.movePanelToPointerMonitor()
        root.syncMonitorSelector()
        root.buildWallpaperEngineIndex()
        root.rebuildWallpaperCarousel()
        root.restoreSavedWallpapers()
    }

    ListModel {
        id: wallpaperCarouselModel
    }

    Timer {
        id: resortTimer
        interval: 250
        repeat: false
        onTriggered: {
            if (imageCarousel && (imageCarousel.moving || imageCarousel.flicking)) {
                restart()
                return
            }

            root.sortWallpaperCarousel()
        }
    }

    FileView {
        id: wallpaperEngineIndexFile
        path: root.wallpaperEngineIndexCachePath
        preload: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.rebuildWallpaperCarousel()
    }

    FileView {
        id: wallpaperSelectionFile
        path: root.wallpaperSelectionPath
        preload: true
        printErrors: true
        onLoaded: root.restoreSavedWallpapers()
    }

    FolderListModel {
        id: imageWallpaperModel
        folder: "file://" + Config.data.urlImageWallpaper
        showDirs: false
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.bmp"]
        onCountChanged: root.rebuildWallpaperCarousel()
    }

    FolderListModel {
        id: videoWallpaperModel
        folder: "file://" + Config.data.urlVideoWallpaper
        showDirs: false
        nameFilters: ["*.mp4", "*.mkv", "*.webm", "*.mov", "*.avi", "*.MP4", "*.MKV", "*.WEBM", "*.MOV", "*.AVI"]
        onCountChanged: root.rebuildWallpaperCarousel()
    }

    Process {
        id: videoThumbGenerator
        running: false
        command: ["sh", "-c", root.videoThumbCommand]

        onExited: {
            root.thumbRefreshToken += 1
        }
    }

    Process {
        id: wallpaperEngineThumbGenerator
        running: false
        command: ["sh", "-c", root.wallpaperEngineThumbCommand]

        onExited: {
            root.wallpaperEngineThumbRefreshToken += 1
        }
    }

    Process {
        id: wallpaperEngineIndexBuilder
        running: false
        command: ["sh", "-c", root.wallpaperEngineIndexBuildCommand]

        onExited: {
            wallpaperEngineIndexFile.reload()
            root.rebuildWallpaperCarousel()
        }
    }

    Process {
        id: wallpaperApplyProcess
        command: ["sh", "-c", root.wallpaperApplyCommand]
    }

    FolderListModel {
        id: wallpaperEngineModel
        folder: "file://" + Config.data.urlWallpaperEngine
        showDirs: true
        showFiles: false
        showDotAndDotDot: false
        onCountChanged: {
            root.generateWallpaperEngineThumbnails()
            root.buildWallpaperEngineIndex()
            root.rebuildWallpaperCarousel()
        }
    }

    IpcHandler {
        target: "wallpaperPanel"

        function toggle(): void {
            if (!root.panelVisible)
                root.movePanelToPointerMonitor()
            root.panelVisible = !root.panelVisible
        }

        function show(): void {
            root.movePanelToPointerMonitor()
            root.panelVisible = true
        }

        function hide(): void {
            root.panelVisible = false
        }
    }

    PanelWindow {
        id: floatingPanel
        implicitWidth: 800
        implicitHeight: 400
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        focusable: true

        onVisibleChanged: {
            if (visible)
                searchField.forceActiveFocus()
        }

        anchors {
            bottom: true
            left: true
            right: true
        }

        margins {
            bottom: root.panelVisible ? -25 : -implicitHeight
            left: 100
            right: 100
        }

        Behavior on margins.bottom {
            NumberAnimation {
                duration: 260
                easing.type: Easing.InOutCubic
            }
        }

        ColumnLayout {
            id: wallpaperSelectorLayout

            spacing: 10

            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
            }

            Rectangle {
                id: wallpaperSelectionPanel

                Layout.fillWidth: true
                Layout.preferredHeight: 325
                radius: 24
                color: Qt.alpha(Config.colors.bg, Config.general.alpha)
                border.width: 0
                border.color: Config.colors.bgDark

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 12

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        ComboBox {
                            id: monitorSelector
                            Layout.preferredWidth: 220
                            model: Quickshell.screens
                            textRole: "name"

                            onActivated: {
                                const selectedScreen = Quickshell.screens[currentIndex]
                                if (selectedScreen)
                                    floatingPanel.screen = selectedScreen
                            }
                        }

                        ComboBox {
                            id: methodSelector
                            Layout.preferredWidth: 220
                            model: ["Todos", "Imagen", "Video", "WallpaperEngine"]
                            currentIndex: 0
                            onActivated: root.rebuildWallpaperCarousel()
                        }

                        TextField {
                            id: searchField
                            Layout.fillWidth: true
                            placeholderText: "Buscar wallpapers..."
                            selectByMouse: true
                            onTextChanged: {
                                root.searchQuery = text
                                root.rebuildWallpaperCarousel()
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 16
                        color: Qt.alpha(Config.colors.bgDark, 0.5)
                        clip: true

                        ListView {
                            id: imageCarousel
                            anchors.fill: parent
                            anchors.margins: 10
                            orientation: ListView.Horizontal
                            spacing: 0
                            model: wallpaperCarouselModel
                            snapMode: ListView.SnapOneItem
                            highlightRangeMode: ListView.StrictlyEnforceRange
                            preferredHighlightBegin: width * 0.15
                            preferredHighlightEnd: width * 0.85
                            highlightMoveDuration: 220
                            clip: true

                            delegate: WallpaperCard {
                                displayTitle: model.displayTitle
                                sourcePath: model.sourcePath
                                sourceType: model.sourceType
                                sourceThumbPath: model.sourceThumbPath
                                thumbRefreshToken: root.thumbRefreshToken
                                wallpaperEngineThumbRefreshToken: root.wallpaperEngineThumbRefreshToken
                                matchesSearchQuery: root.matchesSearch(model.displayTitle)
                                isSelected: imageCarousel.currentIndex === index
                                isApplied: root.isAppliedWallpaper(model.sourcePath, model.sourceType)
                                viewportHeight: imageCarousel.height
                                aspectLabelResolver: root.aspectLabelFromRatio

                                onCardClicked: {
                                    imageCarousel.currentIndex = index
                                    root.saveWallpaperSelection(model.sourcePath, model.sourceType)
                                    root.applySelectedWallpaper(model.sourcePath, model.sourceType)
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.NoButton

                            onWheel: function(wheel) {
                                if (wheel.angleDelta.y < 0)
                                    imageCarousel.incrementCurrentIndex()
                                else if (wheel.angleDelta.y > 0)
                                    imageCarousel.decrementCurrentIndex()

                                wheel.accepted = true
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: wallpaperCarouselModel.count === 0
                            text: "No se encontraron wallpapers para el metodo seleccionado"
                            color: Config.colors.fg
                            font.family: Config.general.fontFamily
                            font.pixelSize: 13
                        }

                        Row {
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.margins: 10
                            spacing: 8

                            Rectangle {
                                width: 34
                                height: 34
                                radius: 17
                                color: Qt.alpha(Config.colors.bg, 0.85)

                                Text {
                                    anchors.centerIn: parent
                                    text: "<"
                                    color: Config.colors.fg
                                    font.pixelSize: 16
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: imageCarousel.decrementCurrentIndex()
                                }
                            }

                            Rectangle {
                                width: 34
                                height: 34
                                radius: 17
                                color: Qt.alpha(Config.colors.bg, 0.85)

                                Text {
                                    anchors.centerIn: parent
                                    text: ">"
                                    color: Config.colors.fg
                                    font.pixelSize: 16
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: imageCarousel.incrementCurrentIndex()
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 20
                        color: "transparent"
                    }
                }
            }


        }

    }

}
