import QtQuick
import qs.services

Rectangle {
    id: root

    property string icon: ""
    property int iconSize: 16
    property bool active: false
    property bool bordered: false
    // Flat icon buttons sit inside a shared dock: no surface of their own,
    // just a hover fill or active accent pill.
    property bool flat: false
    // Override the pill radius for squircle HyperOS tiles (-1 = pill).
    property real cornerRadius: -1
    property int buttonSize: 30
    property color foreground: root.active ? Theme.accentText : Theme.text
    property int badge: 0

    readonly property bool iosMode: Theme.ios

    signal clicked()
    signal rightClicked()

    implicitWidth: buttonSize
    implicitHeight: buttonSize
    width: implicitWidth
    height: implicitHeight

    radius: root.cornerRadius >= 0 ? root.cornerRadius : height / 2
    color: root.active
        ? Theme.accent
        : (root.iosMode && root.flat
            ? (hover.containsMouse ? Theme.iosFill : "transparent")
            : (root.iosMode && root.bordered
                ? Theme.iosGlass
                : (hover.containsMouse ? Theme.alpha(Theme.surfaceHigh, 0.9) : "transparent")))
    border.width: root.bordered && !root.flat && !root.active ? 1 : 0
    border.color: root.iosMode && root.bordered
        ? Theme.iosGlassBorder
        : Theme.alpha(Theme.border, 0.6)
    opacity: root.enabled ? 1 : 0.4

    Behavior on color { ColorAnimation { duration: 120 } }

    // Fluid hover lift / press squish.
    transform: Scale {
        xScale: root.enabled
            ? (hover.pressed ? 0.92 : (hover.containsMouse ? 1.07 : 1.0))
            : 1.0
        yScale: xScale
        origin.x: root.width / 2
        origin.y: root.height / 2
        Behavior on xScale {
            NumberAnimation { duration: 160; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
        }
    }

    GlassOverlay {
        visible: Theme.ios && root.bordered && !root.flat && !root.active
    }

    Text {
        anchors.centerIn: parent
        text: root.icon
        color: root.foreground
        font.family: Theme.iconFont
        font.pixelSize: root.iconSize
    }

    Rectangle {
        id: badgePill
        visible: root.badge > 0
        width: Math.max(16, badgeLabel.implicitWidth + 7)
        height: 16
        radius: height / 2
        color: Theme.danger
        border.width: 1
        border.color: Theme.alpha(Theme.surface, 0.9)
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: -3
        anchors.topMargin: -2

        Text {
            id: badgeLabel
            anchors.centerIn: parent
            text: root.badge > 99 ? "99+" : String(root.badge)
            color: Theme.dangerText
            font.family: Theme.fontFamily
            font.pixelSize: 9
            font.weight: Font.DemiBold
        }
    }

    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        enabled: root.enabled
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                root.rightClicked();
            else
                root.clicked();
        }
    }
}
