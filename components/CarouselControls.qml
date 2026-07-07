import "../config.js" as Config
import QtQuick

Row {
    id: root

    signal previousClicked()
    signal nextClicked()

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
            font.family: Config.general.fontFamily
            font.pixelSize: Config.general.fontSize + 2
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.previousClicked()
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
            font.family: Config.general.fontFamily
            font.pixelSize: Config.general.fontSize + 2
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.nextClicked()
        }

    }

}
