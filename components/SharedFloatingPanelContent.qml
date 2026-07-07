import "../config.js" as Config
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property real panelHeight: 325
    property real panelRadius: Config.panel.radius
    property real panelOpacity: Config.general.alpha
    default property alias contentData: contentSlot.data

    ColumnLayout {
        spacing: 10

        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }

        Rectangle {
            id: panelFrame

            Layout.fillWidth: true
            Layout.preferredHeight: root.panelHeight
            radius: root.panelRadius
            color: Qt.alpha(Config.colors.bg, root.panelOpacity)
            border.width: 0
            border.color: Config.colors.bgDark

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 12

                ColumnLayout {
                    id: contentSlot

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 20
                    color: "transparent"
                }

            }

        }

        DropShadow {
            anchors.fill: panelFrame
            source: panelFrame
            horizontalOffset: 0
            verticalOffset: Config.panel.shadowVerticalOffset
            radius: Config.panel.shadowRadius
            samples: Config.panel.shadowSamples
            spread: Config.panel.shadowSpread
            color: Qt.alpha(Config.panel.shadowColor, 0.65)
            transparentBorder: true
            cached: true
            visible: Config.panel.shadowEnabled
            z: panelFrame.z - 1
        }

    }

}
