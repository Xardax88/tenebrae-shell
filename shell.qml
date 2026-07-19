// 
//    ████████╗███████╗███╗   ██╗███████╗██████╗ ██████╗  █████╗ ███████╗    ███████╗██╗  ██╗███████╗██╗     ██╗     
//    ╚══██╔══╝██╔════╝████╗  ██║██╔════╝██╔══██╗██╔══██╗██╔══██╗██╔════╝    ██╔════╝██║  ██║██╔════╝██║     ██║     
//       ██║   █████╗  ██╔██╗ ██║█████╗  ██████╔╝██████╔╝███████║█████╗█████╗███████╗███████║█████╗  ██║     ██║     
//       ██║   ██╔══╝  ██║╚██╗██║██╔══╝  ██╔══██╗██╔══██╗██╔══██║██╔══╝╚════╝╚════██║██╔══██║██╔══╝  ██║     ██║     
//       ██║   ███████╗██║ ╚████║███████╗██████╔╝██║  ██║██║  ██║███████╗    ███████║██║  ██║███████╗███████╗███████╗
//       ╚═╝   ╚══════╝╚═╝  ╚═══╝╚══════╝╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═╝╚══════╝    ╚══════╝╚═╝  ╚═╝╚══════╝╚══════╝╚══════╝
//                                                                                                        by Xardax88                       


import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import "config.js" as Config
import "widgets"
//mport "bar"

Scope {
    id: root

    property bool panelVisible: false
    property bool panelMounted: false
    property string activeWidget: "wallpaper"
    property var panelScreen: null
    property real animatedPanelWidth: 800
    property real animatedPanelHeight: 400
    property int panelAnimDuration: Config.panel.animationDuration

    function resolveFocusedScreen() {
        if (!Hyprland.focusedMonitor)
            return null

        const monitorName = Hyprland.focusedMonitor.name
        for (let i = 0; i < Quickshell.screens.length; i++) {
            const candidate = Quickshell.screens[i]
            if (candidate && candidate.name === monitorName)
                return candidate
        }

        return null
    }

    function ensurePanelScreen() {
        if (root.panelScreen)
            return

        const focused = root.resolveFocusedScreen()
        if (focused)
            root.panelScreen = focused
        else if (Quickshell.screens.length > 0)
            root.panelScreen = Quickshell.screens[0]
    }

    function syncScreenInWidgets() {
        wallpaperWidget.panelScreen = root.panelScreen
        clipboardWidget.panelScreen = root.panelScreen
        emojiWidget.panelScreen = root.panelScreen
    }

    function updatePanelSize() {
        let target = wallpaperWidget
        if (root.activeWidget === "clipboard")
            target = clipboardWidget
        else if (root.activeWidget === "emoji")
            target = emojiWidget

        root.animatedPanelWidth = target.preferredPanelWidth
        root.animatedPanelHeight = target.preferredPanelHeight
    }

    function openWidget(kind) {
        if (!root.panelMounted) {
            const focused = root.resolveFocusedScreen()
            if (focused)
                root.panelScreen = focused
        }

        closeUnmountTimer.stop()
        root.panelMounted = true
        root.activeWidget = kind
        root.updatePanelSize()
        root.syncScreenInWidgets()
        Qt.callLater(function() {
            root.panelVisible = true
        })

        if (kind === "clipboard")
            clipboardWidget.onPanelShown()
        else if (kind === "emoji")
            emojiWidget.onPanelShown()
        else
            wallpaperWidget.onPanelShown()
    }

    function toggleWidget(kind) {
        if (root.panelVisible && root.activeWidget === kind) {
            root.closePanel()
            return
        }

        root.openWidget(kind)
    }

    function closePanel() {
        if (!root.panelMounted)
            return

        root.panelVisible = false
        closeUnmountTimer.restart()
    }

    Component.onCompleted: {
        root.ensurePanelScreen()
        root.syncScreenInWidgets()
        root.updatePanelSize()
    }

    onPanelScreenChanged: {
        root.syncScreenInWidgets()
        root.updatePanelSize()
    }

    IpcHandler {
        target: "wallpaperPanel"

        function toggle(): void {
            root.toggleWidget("wallpaper")
        }

        function show(): void {
            root.openWidget("wallpaper")
        }

        function hide(): void {
            root.closePanel()
        }
    }

    IpcHandler {
        target: "clipboardPanel"

        function toggle(): void {
            root.toggleWidget("clipboard")
        }

        function show(): void {
            root.openWidget("clipboard")
        }

        function hide(): void {
            root.closePanel()
        }
    }

    IpcHandler {
        target: "emojiPanel"

        function toggle(): void {
            root.toggleWidget("emoji")
        }

        function show(): void {
            root.openWidget("emoji")
        }

        function hide(): void {
            root.closePanel()
        }
    }

    Timer {
        id: closeUnmountTimer

        interval: root.panelAnimDuration + Config.panel.unmountDelay
        repeat: false
        onTriggered: {
            if (!root.panelVisible)
                root.panelMounted = false
        }
    }

    PanelWindow {
        id: floatingPanel

        screen: root.panelScreen
        visible: root.panelMounted
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        focusable: true

        onVisibleChanged: {
            if (visible)
                floatingPanel.requestActivate()
        }

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.panelVisible
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

            onClicked: {
                root.closePanel()
                mouse.accepted = true
            }
        }

        Item {
            id: panelContainer

            width: root.animatedPanelWidth
            height: root.animatedPanelHeight
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.panelVisible
                ? (parent.height - height + Config.panel.bottomRevealOffset)
                : (parent.height + Config.panel.hiddenOffset)

            Behavior on width {
                NumberAnimation {
                    duration: root.panelAnimDuration
                    easing.type: Easing.InOutCubic
                }
            }

            Behavior on height {
                NumberAnimation {
                    duration: root.panelAnimDuration
                    easing.type: Easing.InOutCubic
                }
            }

            Behavior on y {
                NumberAnimation {
                    duration: root.panelAnimDuration
                    easing.type: Easing.InOutCubic
                }
            }

            Item {
                anchors.fill: parent

                WallpaperSelectorWidget {
                    id: wallpaperWidget

                    anchors.fill: parent
                    visible: root.activeWidget === "wallpaper"
                    panelScreen: root.panelScreen

                    onRequestScreenChange: function(screen) {
                        root.panelScreen = screen
                    }
                }

                ClipboardWidget {
                    id: clipboardWidget

                    anchors.fill: parent
                    visible: root.activeWidget === "clipboard"
                    panelScreen: root.panelScreen

                    onRequestClose: root.closePanel()
                    onRequestScreenChange: function(screen) {
                        root.panelScreen = screen
                    }
                }

                EmojiPickerWidget {
                    id: emojiWidget

                    anchors.fill: parent
                    visible: root.activeWidget === "emoji"
                    panelScreen: root.panelScreen

                    onRequestClose: root.closePanel()
                    onRequestScreenChange: function(screen) {
                        root.panelScreen = screen
                    }
                }
            }
        }

    }
}
