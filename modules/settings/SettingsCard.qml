import QtQuick
import QtQuick.Layouts
import qs.services

// Material 3 tonal card outside iOS mode. In iOS mode it becomes an inset
// grouped card: an uppercase section header above a flat 14dp rounded surface
// with plain (colourless) glyphs.
Rectangle {
    id: root

    property string title: ""
    property string subtitle: ""
    property string icon: ""

    readonly property bool iosMode: Theme.ios
    readonly property real iosHeaderH:
        root.iosMode && root.title.length > 0 ? 24 : 0
    readonly property real iosHeaderGap: root.iosHeaderH > 0 ? 6 : 0

    default property alias contentData: column.data

    implicitHeight: root.iosMode
        ? root.iosHeaderH + root.iosHeaderGap + column.implicitHeight
        : column.implicitHeight + 28
    radius: root.iosMode ? 0 : 20
    color: root.iosMode ? "transparent" : Theme.alpha(Theme.surface, 0.94)
    border.width: root.iosMode ? 0 : 1
    border.color: Theme.alpha(Theme.border, 0.35)

    Rectangle {
        id: grouped
        visible: root.iosMode
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: root.iosHeaderH + root.iosHeaderGap
        anchors.bottom: parent.bottom
        radius: 14
        color: Theme.grouped
        border.width: 1
        border.color: Theme.alpha(Theme.outline, 0.08)
    }

    Text {
        visible: root.iosMode && root.title.length > 0
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.leftMargin: 4
        height: root.iosHeaderH
        verticalAlignment: Text.AlignVCenter
        text: root.title.toUpperCase()
        color: Theme.muted
        font.family: Theme.fontFamily
        font.pixelSize: 11
        font.weight: Font.DemiBold
        font.letterSpacing: 0.6
    }

    Rectangle {
        visible: !root.iosMode
        anchors.fill: parent
        anchors.margins: 1
        radius: parent.radius - 1
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.035)
    }

    ColumnLayout {
        id: column

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: root.iosMode
            ? root.iosHeaderH + root.iosHeaderGap
            : 14
        anchors.bottomMargin: root.iosMode ? 0 : 14
        anchors.leftMargin: root.iosMode ? 0 : 14
        anchors.rightMargin: root.iosMode ? 0 : 14
        spacing: root.iosMode ? 0 : 2

        RowLayout {
            visible: !root.iosMode
            Layout.fillWidth: true
            Layout.bottomMargin: 6
            spacing: 11

            Rectangle {
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                radius: 11
                color: Theme.alpha(Theme.accentContainer, 0.75)

                Text {
                    anchors.centerIn: parent
                    text: root.icon
                    color: Theme.accentContainerText
                    font.family: Theme.iconFont
                    font.pixelSize: 17
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    text: root.title
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }

                Text {
                    visible: root.subtitle.length > 0
                    text: root.subtitle
                    color: Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
            }
        }
    }
}
