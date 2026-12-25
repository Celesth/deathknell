import QtQuick
import QtQuick.Layouts
import qs.services

// Material-style list item used inside settings cards.
Rectangle {
    id: root

    property string label: ""
    property string description: ""
    property string keywords: ""
    property string section: ""
    property int verticalPadding: 12
    property int horizontalPadding: 12

    readonly property string searchText: (root.section + " " + root.label + " "
        + root.description + " " + root.keywords).toLowerCase()

    default property alias contentData: holder.data

    Layout.fillWidth: true
    implicitHeight: layout.implicitHeight + root.verticalPadding * 2
    radius: 14
    color: hover.hovered ? Theme.alpha(Theme.surfaceHigh, 0.55) : "transparent"

    Behavior on color { ColorAnimation { duration: 120 } }

    RowLayout {
        id: layout

        anchors.fill: parent
        anchors.leftMargin: root.horizontalPadding
        anchors.rightMargin: root.horizontalPadding
        anchors.topMargin: root.verticalPadding
        anchors.bottomMargin: root.verticalPadding
        spacing: 14

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 3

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

    HoverHandler {
        id: hover
    }
}
