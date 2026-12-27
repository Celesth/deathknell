import QtQuick
import qs.services
import qs.components

Rectangle {
    id: root

    property string title: ""
    property int maxWidth: 420

    width: Math.min(root.maxWidth, Math.max(110, label.implicitWidth + 38))
    height: Config.bar.height
    radius: height / 2
    color: Theme.barSurface
    border.width: 1
    border.color: Theme.barBorder
    clip: true

    GlassOverlay {}

    // Morph smoothly when the title grows/shrinks (longer app names).
    Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

    Row {
        anchors.centerIn: parent
        spacing: 8

        Rectangle {
            width: 5
            height: 5
            radius: 2.5
            anchors.verticalCenter: parent.verticalCenter
            color: root.title.length > 0 ? Theme.accent : Theme.muted
            opacity: root.title.length > 0 ? 1 : 0.5
        }

        Text {
            id: label
            text: root.title.length > 0 ? root.title : "Desktop"
            color: root.title.length > 0 ? Theme.text : Theme.muted
            font.family: Theme.fontFamily
            font.pixelSize: 12
            font.weight: Font.Medium
            elide: Text.ElideRight
            // Track the animated capsule width so the text elides in step with
            // the morph instead of jumping to its final size.
            width: Math.min(implicitWidth, Math.max(40, root.width - 38))
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
