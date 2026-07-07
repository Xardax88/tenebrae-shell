import "../components"
import "../config.js" as Config
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Item {
    id: root

    property var panelScreen: null
    property int preferredPanelWidth: 800
    property int preferredPanelHeight: 430
    property string emojiApplyCommand: ""
    property var emojis: ["😀", "😃", "😄", "😁", "😆", "😅", "😂", "🤣", "😊", "😇", "🙂", "🙃", "😉", "😌", "😍", "🥰", "😘", "😗", "😙", "😚", "😋", "😛", "😝", "😜", "🤪", "🤨", "🧐", "🤓", "😎", "🥸", "🤩", "🥳", "😏", "😒", "😞", "😔", "😟", "😕", "🙁", "☹️", "😣", "😖", "😫", "😩", "🥺", "😢", "😭", "😤", "😠", "😡", "🤬", "🤯", "😳", "🥵", "🥶", "😱", "😨", "😰", "😥", "😓", "🤗", "🤔", "🫡", "🤭", "🫢", "🫣", "🤫", "🤥", "😶", "🫠", "👍", "👎", "👏", "🙌", "🫶", "🤝", "🙏", "💪", "🧠", "🔥", "✨", "⭐", "💫", "🌟", "🎉", "🎊", "✅", "❌", "💡", "🚀", "❤️"]

    signal requestClose()
    signal requestScreenChange(var screen)

    function shellQuote(value) {
        return "'" + String(value).replace(/'/g, "'\\''") + "'";
    }

    function applyEmoji(emoji) {
        if (!emoji || emoji.length === 0)
            return ;

        let cmd = "command -v wl-copy >/dev/null 2>&1 || exit 127";
        cmd += " ; printf '%s' " + root.shellQuote(emoji) + " | wl-copy";
        cmd += " ; if command -v wtype >/dev/null 2>&1; then ";
        cmd += "sleep 0.06; wtype -M ctrl v -m ctrl >/dev/null 2>&1 || true; ";
        cmd += "fi";
        root.emojiApplyCommand = cmd;
        emojiApplyProcess.startDetached();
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
    }

    Component.onCompleted: {
        root.movePanelToPointerMonitor();
    }

    Process {
        id: emojiApplyProcess

        command: ["sh", "-c", root.emojiApplyCommand]
    }

    SharedFloatingPanelContent {
        anchors.fill: parent
        panelHeight: Config.widgets.emoji.panelHeight

        Text {
            text: "Emoji Picker"
            color: Config.colors.fg
            font.family: Config.general.fontFamily
            font.pixelSize: Config.widgets.emoji.titleFontSize
            font.bold: true
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 16
            color: Qt.alpha(Config.colors.bgDark, 0.5)
            clip: true

            Flickable {
                id: emojiFlick

                anchors.fill: parent
                anchors.margins: 10
                clip: true
                flickableDirection: Flickable.VerticalFlick
                boundsBehavior: Flickable.StopAtBounds
                contentWidth: width
                contentHeight: emojiGrid.implicitHeight

                WheelHandler {
                    onWheel: function(event) {
                        const maxY = Math.max(0, emojiFlick.contentHeight - emojiFlick.height);
                        const nextY = emojiFlick.contentY - event.angleDelta.y;
                        emojiFlick.contentY = Math.max(0, Math.min(maxY, nextY));
                        event.accepted = true;
                    }
                }

                GridLayout {
                    id: emojiGrid

                    width: emojiFlick.width
                    columns: Config.widgets.emoji.columns
                    rowSpacing: Config.widgets.emoji.gridSpacing
                    columnSpacing: Config.widgets.emoji.gridSpacing

                    Repeater {
                        model: root.emojis

                        delegate: Rectangle {
                            required property string modelData

                            Layout.fillWidth: true
                            Layout.preferredHeight: Math.max(Config.widgets.emoji.cellMinSize, Math.floor((emojiGrid.width - (emojiGrid.columnSpacing * (Config.widgets.emoji.columns - 1))) / Config.widgets.emoji.columns))
                            radius: 10
                            color: Qt.alpha(Config.colors.bg, 0.65)
                            border.width: 1
                            border.color: Qt.alpha(Config.colors.fg, 0.12)

                            Text {
                                anchors.centerIn: parent
                                text: modelData
                                font.pixelSize: Config.widgets.emoji.emojiFontSize
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                onEntered: parent.border.color = Qt.alpha(Config.colors.purple, 0.8)
                                onExited: parent.border.color = Qt.alpha(Config.colors.fg, 0.12)
                                onClicked: {
                                    root.applyEmoji(modelData);
                                    root.requestClose();
                                }
                            }

                        }

                    }

                }

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                }

            }

        }

    }

}
