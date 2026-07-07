import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

RowLayout {
    id: root

    property var screensModel: []
    property alias currentMonitorIndex: monitorSelector.currentIndex
    property alias currentMethodIndex: methodSelector.currentIndex
    property alias currentMonitorText: monitorSelector.currentText
    property alias currentMethodText: methodSelector.currentText
    property alias searchText: searchField.text

    signal monitorActivated(int index)
    signal methodActivated()
    signal searchQueryUpdated(string text)

    function focusSearchField() {
        searchField.forceActiveFocus();
    }

    spacing: 10

    ComboBox {
        id: monitorSelector

        Layout.preferredWidth: 220
        model: root.screensModel
        textRole: "name"
        onActivated: function(index) {
            root.monitorActivated(index);
        }
    }

    ComboBox {
        id: methodSelector

        Layout.preferredWidth: 220
        model: ["Todos", "Imagen", "Video", "WallpaperEngine"]
        onActivated: {
            root.methodActivated();
        }
    }

    TextField {
        id: searchField

        Layout.fillWidth: true
        placeholderText: "Buscar wallpapers..."
        selectByMouse: true
        onTextChanged: {
            root.searchQueryUpdated(text);
        }
    }

}
