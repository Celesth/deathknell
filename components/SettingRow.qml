import QtQuick
import QtQuick.Layouts
import qs.services

RowLayout {
    id: root

    property string label: ""
    property string description: ""

    default property alias contentData: holder.data

    spacing: 14

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2

        Text {
            text: root.label
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: 13
            font.weight: Font.Medium
            Layout.fillWidth: true
            elide: Text.ElideRight
        }

        Text {
            visible: root.description.length > 0
            text: root.description
            color: Theme.muted
            font.family: Theme.fontFamily
            font.pixelSize: 11
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
        }
    }

    Row {
        id: holder
        Layout.alignment: Qt.AlignVCenter
        spacing: 8
    }
}
