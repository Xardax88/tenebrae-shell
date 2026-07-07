import "../config.js" as Config
import Qt5Compat.GraphicalEffects
import QtQuick
import Quickshell.Io

Item {
    id: cardRoot

    property string displayTitle: ""
    property string sourcePath: ""
    property string sourceType: ""
    property string sourceThumbPath: ""
    property int thumbRefreshToken: 0
    property int wallpaperEngineThumbRefreshToken: 0
    property bool matchesSearchQuery: true
    property bool isSelected: false
    property bool isApplied: false
    property var aspectLabelResolver: null
    readonly property real imageAspectRatio: (imagePreview.sourceSize.width > 0 && imagePreview.sourceSize.height > 0) ? (imagePreview.sourceSize.width / imagePreview.sourceSize.height) : 0
    readonly property real videoAspectRatio: (videoPreview.sourceSize.width > 0 && videoPreview.sourceSize.height > 0) ? (videoPreview.sourceSize.width / videoPreview.sourceSize.height) : 0
    readonly property real currentAspectRatio: sourceType === "image" ? imageAspectRatio : (sourceType === "video" ? videoAspectRatio : 0)
    readonly property string aspectLabel: {
        if (sourceType !== "image" && sourceType !== "video")
            return "";

        if (currentAspectRatio <= 0)
            return "";

        if (aspectLabelResolver)
            return aspectLabelResolver(currentAspectRatio);

        return "";
    }
    property real viewportHeight: 0
    property real cardHeight: viewportHeight * 0.92
    property real cardWidth: cardHeight * (16 / 9)
    property real cardGap: 12

    signal cardClicked()

    width: matchesSearchQuery ? cardWidth + cardGap : 0
    height: viewportHeight

    FileView {
        id: wallpaperEngineThumbFile

        path: sourceType === "wallpaperengine" ? sourceThumbPath : ""
        preload: true
        printErrors: false
    }

    Rectangle {
        id: cardFrame

        anchors.verticalCenter: parent.verticalCenter
        x: 0
        width: cardWidth
        height: parent.cardHeight
        radius: 12
        color: Qt.alpha(Config.colors.bgDark, 0.8)
        border.width: isSelected ? 2 : 0
        border.color: Config.colors.purple

        Image {
            id: imagePreview

            anchors.fill: parent
            anchors.margins: 1
            source: sourceType === "image" ? "file://" + sourcePath : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            visible: sourceType === "image"
            layer.enabled: visible

            layer.effect: OpacityMask {

                maskSource: Rectangle {
                    width: imagePreview.width
                    height: imagePreview.height
                    radius: cardFrame.radius - 1
                }

            }

        }

        Image {
            id: videoPreview

            anchors.fill: parent
            anchors.margins: 1
            source: sourceType === "video" ? "file://" + sourceThumbPath + "?v=" + thumbRefreshToken : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            visible: sourceType === "video"
            layer.enabled: visible

            layer.effect: OpacityMask {

                maskSource: Rectangle {
                    width: videoPreview.width
                    height: videoPreview.height
                    radius: cardFrame.radius - 1
                }

            }

        }

        Image {
            id: wallpaperEnginePreview

            anchors.fill: parent
            anchors.margins: 1
            source: sourceType === "wallpaperengine" ? (wallpaperEngineThumbFile.loaded ? "file://" + sourceThumbPath + "?v=" + wallpaperEngineThumbRefreshToken : "") : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            visible: sourceType === "wallpaperengine"
            layer.enabled: visible

            layer.effect: OpacityMask {

                maskSource: Rectangle {
                    width: wallpaperEnginePreview.width
                    height: wallpaperEnginePreview.height
                    radius: cardFrame.radius - 1
                }

            }

        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: cardFrame.radius - 1
            color: Qt.alpha(Config.colors.bgDark, 0.92)
            visible: (sourceType === "wallpaperengine" && (wallpaperEnginePreview.status !== Image.Ready)) || (sourceType === "video" && videoPreview.status !== Image.Ready)

            Text {
                anchors.centerIn: parent
                text: sourceType === "video" ? "Generando miniatura..." : "Sin preview"
                color: Config.colors.fg
                font.family: Config.general.fontFamily
                font.pixelSize: Config.general.fontSize - 1
            }

        }

        Text {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 8
            text: displayTitle
            color: Config.colors.fg
            elide: Text.ElideRight
            font.family: Config.general.fontFamily
            font.pixelSize: Config.general.fontSize - 2
        }

        Rectangle {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 8
            width: 32
            height: 32
            radius: 16
            color: Qt.alpha(Config.colors.bgDark, 0.85)

            Image {
                anchors.centerIn: parent
                width: 20
                height: 20
                source: sourceType === "video" ? "../Resources/video.svg" : sourceType === "wallpaperengine" ? "../Resources/wallpaperengine.png" : "../Resources/image.svg"
            }

        }

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.margins: 8
            visible: aspectLabel.length > 0
            height: 24
            radius: 12
            color: Qt.alpha(Config.colors.bgDark, 0.88)
            border.width: 1
            border.color: Qt.alpha(Config.colors.fg, 0.25)
            implicitWidth: aspectText.implicitWidth + 14

            Text {
                anchors.centerIn: parent
                text: aspectLabel
                color: Config.colors.fg
                font.family: Config.general.fontFamily
                font.pixelSize: Config.general.fontSize - 3
                font.bold: true
            }

            Text {
                id: aspectText

                visible: false
                text: aspectLabel
                font.family: Config.general.fontFamily
                font.pixelSize: Config.general.fontSize - 3
                font.bold: true
            }

        }

        Rectangle {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 8
            visible: isApplied
            width: 34
            height: 34
            radius: 17
            color: Qt.alpha(Config.colors.purple, 0.92)
            border.width: 1
            border.color: Qt.alpha(Config.colors.fg, 0.45)
            z: 21

            Text {
                anchors.centerIn: parent
                text: "✓"
                color: Config.colors.fg
                font.family: Config.general.fontFamily
                font.pixelSize: 18
                font.bold: true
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

    MouseArea {
        anchors.fill: parent
        onClicked: cardRoot.cardClicked()
    }

}
