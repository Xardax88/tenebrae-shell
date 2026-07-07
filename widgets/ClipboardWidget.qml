import "../components"
import "../config.js" as Config
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

Item {
    id: root

    property var panelScreen: null
    property int preferredPanelWidth: 800
    property int preferredPanelHeight: 430
    property int selectedIndex: -1
    property string clipboardCachePath: Quickshell.cachePath("clipboard-history.txt")
    property string clipboardThumbCacheDir: Quickshell.cachePath("clipboard-thumbs")
    property string clipboardFetchCommand: ""
    property string clipboardApplyCommand: ""

    signal requestClose()
    signal requestScreenChange(var screen)

    function shellQuote(value) {
        return "'" + String(value).replace(/'/g, "'\\''") + "'";
    }

    function refreshClipboardHistory() {
        let cmd = "command -v cliphist >/dev/null 2>&1 || exit 127";
        cmd += " ; mkdir -p " + root.shellQuote(root.clipboardThumbCacheDir);
        cmd += " ; cliphist list > " + root.shellQuote(root.clipboardCachePath);
        cmd += " ; rm -f " + root.shellQuote(root.clipboardThumbCacheDir) + "/* >/dev/null 2>&1 || true";
        cmd += " ; command -v file >/dev/null 2>&1 || exit 127";
        cmd += " ; while IFS= read -r line; do ";
        cmd += "id=$(printf '%s' \"$line\" | cut -f1); ";
        cmd += "[ -n \"$id\" ] || continue; ";
        cmd += "mime=$(printf '%s\\n' \"$line\" | cliphist decode 2>/dev/null | file --mime-type -b - 2>/dev/null || true); ";
        cmd += "case \"$mime\" in image/*) printf '%s\\n' \"$line\" | cliphist decode 2>/dev/null > " + root.shellQuote(root.clipboardThumbCacheDir) + "/$id.bin || true ;; esac; ";
        cmd += "done < " + root.shellQuote(root.clipboardCachePath);
        root.clipboardFetchCommand = cmd;
        clipboardFetchProcess.running = true;
    }

    function parseClipboardHistory() {
        clipboardHistoryModel.clear();
        const raw = clipboardHistoryFile.text();
        if (!raw || raw.length === 0)
            return ;

        const lines = raw.split("\n");
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i];
            if (!line || line.length === 0)
                continue;

            const tabIndex = line.indexOf("\t");
            const entryId = tabIndex >= 0 ? line.slice(0, tabIndex) : "";
            const preview = tabIndex >= 0 ? line.slice(tabIndex + 1) : line;
            clipboardHistoryModel.append({
                "rawEntry": line,
                "previewText": preview,
                "thumbPath": entryId.length > 0 ? (root.clipboardThumbCacheDir + "/" + entryId + ".bin") : ""
            });
        }
    }

    function applyClipboardEntry(rawEntry) {
        if (!rawEntry || rawEntry.length === 0)
            return ;

        let cmd = "command -v cliphist >/dev/null 2>&1 || exit 127";
        cmd += " ; command -v wl-copy >/dev/null 2>&1 || exit 127";
        cmd += " ; printf '%s\\n' " + root.shellQuote(rawEntry);
        cmd += " | cliphist decode | wl-copy";
        cmd += " ; if command -v wtype >/dev/null 2>&1; then ";
        cmd += "sleep 0.06; wtype -M ctrl v -m ctrl >/dev/null 2>&1 || true; ";
        cmd += "fi";
        root.clipboardApplyCommand = cmd;
        clipboardApplyProcess.startDetached();
    }

    function syncMonitorToPanel() {
        if (!root.panelScreen)
            return ;

        for (let i = 0; i < Quickshell.screens.length; i++) {
            const candidate = Quickshell.screens[i];
            if (candidate && candidate.name === root.panelScreen.name) {
                root.panelScreen = candidate;
                return ;
            }
        }
    }

    function movePanelToPointerMonitor() {
        if (!Hyprland.focusedMonitor)
            return ;

        const monitorName = Hyprland.focusedMonitor.name;
        for (let i = 0; i < Quickshell.screens.length; i++) {
            const candidate = Quickshell.screens[i];
            if (candidate && candidate.name === monitorName) {
                root.panelScreen = candidate;
                root.requestScreenChange(candidate);
                root.syncMonitorToPanel();
                return ;
            }
        }
    }

    function onPanelShown() {
        root.syncMonitorToPanel();
        root.refreshClipboardHistory();
    }

    Component.onCompleted: {
        root.movePanelToPointerMonitor();
    }

    ListModel {
        id: clipboardHistoryModel
    }

    FileView {
        id: clipboardHistoryFile

        path: root.clipboardCachePath
        preload: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.parseClipboardHistory()
    }

    Process {
        id: clipboardFetchProcess

        running: false
        command: ["sh", "-c", root.clipboardFetchCommand]
        onExited: clipboardHistoryFile.reload()
    }

    Process {
        id: clipboardApplyProcess

        command: ["sh", "-c", root.clipboardApplyCommand]
    }

    SharedFloatingPanelContent {
        anchors.fill: parent
        panelHeight: Config.widgets.clipboard.panelHeight

        Text {
            text: "Clipboard"
            color: Config.colors.fg
            font.family: Config.general.fontFamily
            font.pixelSize: Config.widgets.clipboard.titleFontSize
            font.bold: true
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 16
            color: Qt.alpha(Config.colors.bgDark, 0.5)
            clip: true

            ListView {
                id: clipboardListView

                anchors.fill: parent
                anchors.margins: 10
                spacing: 8
                model: clipboardHistoryModel
                clip: true

                delegate: Rectangle {
                    property bool hasThumb: thumbFile.loaded
                    property bool isSelected: root.selectedIndex === index
                    property real previewHeight: Config.widgets.clipboard.previewHeight
                    property real previewWidth: {
                        if (!hasThumb)
                            return 0;

                        const ratio = (thumbPreview.sourceSize.width > 0 && thumbPreview.sourceSize.height > 0) ? (thumbPreview.sourceSize.width / thumbPreview.sourceSize.height) : 1;
                        const ideal = previewHeight * ratio;
                        const maxWidth = Math.max(previewHeight, width * 0.45);
                        return Math.max(previewHeight, Math.min(ideal, maxWidth));
                    }

                    width: clipboardListView.width
                    height: hasThumb ? (previewHeight + 24) : 54
                    radius: 10
                    color: Qt.alpha(Config.colors.bg, 0.65)
                    border.width: isSelected ? 2 : 1
                    border.color: isSelected ? Config.colors.purple : Qt.alpha(Config.colors.fg, 0.12)

                    FileView {
                        id: thumbFile

                        path: model.thumbPath
                        preload: true
                        printErrors: false
                    }

                    Image {
                        id: thumbPreview

                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 8
                        width: hasThumb ? previewWidth : 38
                        height: hasThumb ? previewHeight : 38
                        fillMode: Image.PreserveAspectFit
                        source: thumbFile.loaded ? ("file://" + model.thumbPath) : ""
                        visible: thumbFile.loaded
                        cache: false
                    }

                    Rectangle {
                        anchors.fill: thumbPreview
                        radius: 6
                        color: "transparent"
                        border.width: thumbPreview.visible ? 1 : 0
                        border.color: Qt.alpha(Config.colors.fg, 0.2)
                    }

                    Text {
                        visible: hasThumb
                        anchors.left: thumbPreview.right
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.topMargin: 10
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 10
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        text: model.previewText
                        textFormat: Text.PlainText
                        color: Config.colors.fg
                        elide: Text.ElideNone
                        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                        maximumLineCount: 6
                        font.family: Config.general.fontFamily
                        font.pixelSize: Config.widgets.clipboard.itemFontSize
                        verticalAlignment: Text.AlignTop
                    }

                    Text {
                        visible: !hasThumb
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        text: model.previewText
                        textFormat: Text.PlainText
                        color: Config.colors.fg
                        elide: Text.ElideRight
                        wrapMode: Text.NoWrap
                        maximumLineCount: 1
                        font.family: Config.general.fontFamily
                        font.pixelSize: Config.widgets.clipboard.itemFontSize
                        verticalAlignment: Text.AlignVCenter
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            root.selectedIndex = index;
                            root.requestClose();
                            root.applyClipboardEntry(model.rawEntry);
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        color: "transparent"
                        radius: parent.radius
                        border.width: isSelected ? 3 : 0
                        border.color: Qt.alpha(Config.colors.purple, 0.95)
                        z: 20
                    }

                }

            }

            Text {
                anchors.centerIn: parent
                visible: clipboardHistoryModel.count === 0
                text: "Clipboard vacio o cliphist no disponible"
                color: Config.colors.fg
                font.family: Config.general.fontFamily
                font.pixelSize: Config.widgets.clipboard.emptyStateFontSize
            }

        }

    }

}
