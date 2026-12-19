import QtQuick
import QtQuick.Layouts
import qs.services

// Material 3 tonal card: a rounded surface with an icon-chip header that
// holds a group of settings rows.
Rectangle {
    id: root

    property string title: ""
    property string subtitle: ""
    property string icon: ""

    default property alias contentData: column.data

    implicitHeight: column.implicitHeight + 28
    radius: 20
    color: Theme.alpha(Theme.surface, 0.94)
    border.width: 1
    border.color: Theme.alpha(Theme.border, 0.35)

    Rectangle {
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
        anchors.margins: 14
        spacing: 2

        RowLayout {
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
                    color: Theme.onAccentContainer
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
