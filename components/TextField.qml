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
    radius: Theme.ios ? height / 2 : 9
    color: Theme.ios ? Theme.iosFill : Theme.alpha(Theme.surfaceHigh, 0.75)
    border.width: Theme.ios ? (input.activeFocus ? 1 : 0) : 1
    border.color: input.activeFocus
        ? Theme.alpha(Theme.accent, Theme.ios ? 0.55 : 0.8)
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
        selectedTextColor: Theme.accentText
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
