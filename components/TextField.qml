import QtQuick
import qs.services

Rectangle {
    id: root

    property alias text: input.text
    property string placeholderText: ""
    property int horizontalPadding: 10

    signal accepted()

    implicitHeight: 34
    height: implicitHeight
    radius: 9
    color: Theme.alpha(Theme.surfaceHigh, 0.75)
    border.width: 1
    border.color: input.activeFocus
        ? Theme.alpha(Theme.accent, 0.8)
        : Theme.alpha(Theme.border, 0.65)
    clip: true

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: root.horizontalPadding
        anchors.rightMargin: root.horizontalPadding
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.text
        selectionColor: Theme.accent
        selectedTextColor: Theme.onAccent
        font.family: Theme.fontFamily
        font.pixelSize: 12
        clip: true
        onAccepted: root.accepted()
    }

    Text {
        visible: input.text.length === 0
        text: root.placeholderText
        color: Theme.muted
        font.family: Theme.fontFamily
        font.pixelSize: 12
        anchors.left: parent.left
        anchors.leftMargin: root.horizontalPadding
        anchors.verticalCenter: parent.verticalCenter
    }
}
