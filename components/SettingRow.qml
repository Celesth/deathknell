import QtQuick
import QtQuick.Layouts
import qs.services

// List item used inside settings cards. Material-style outside iOS mode;
// inside iOS mode it becomes a flat grouped row with a hairline divider.
Rectangle {
    id: root

    property string label: ""
    property string description: ""
    property string keywords: ""
    property string section: ""
    property bool showDivider: true
    property int verticalPadding: Theme.ios ? 11 : 12
    property int horizontalPadding: Theme.ios ? 16 : 12

    readonly property bool iosMode: Theme.ios
    readonly property string searchText: (root.section + " " + root.label + " "
        + root.description + " " + root.keywords).toLowerCase()

    default property alias contentData: holder.data

    Layout.fillWidth: true
    implicitHeight: root.iosMode
        ? Math.max(52, layout.implicitHeight + root.verticalPadding * 2)
        : layout.implicitHeight + root.verticalPadding * 2
    radius: root.iosMode ? 0 : 14
    color: !root.iosMode && hover.hovered
        ? Theme.alpha(Theme.surfaceHigh, 0.55)
        : "transparent"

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
            spacing: root.iosMode ? 2 : 3

            Text {
                text: root.label
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: root.iosMode ? 14 : 13
                font.weight: Font.Medium
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Text {
                visible: root.description.length > 0
                text: root.description
                color: Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: root.iosMode ? 12 : 11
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

    Rectangle {
        visible: root.iosMode && root.showDivider
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: root.horizontalPadding
        height: 1
        color: Theme.iosSeparator
    }

    HoverHandler {
        id: hover
    }
}
