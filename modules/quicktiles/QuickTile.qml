import QtQuick
import qs.services

// Rounded quick-action tile used by the Quick Tiles panel. Handles both the
// wide cards (recording, screenshot) and the compact square toggles.
Rectangle {
    id: root

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property bool compact: false
    property bool interactive: true
    property int iconSize: 22
    property real tileHeight: 88
    property real tileRadius: 24
    property color activeColor: Theme.accent
    property color activeTextColor: Theme.accentText

    signal clicked()
    signal rightClicked()

    readonly property bool hovered: area.containsMouse
    readonly property bool pressed: area.pressed

    radius: Theme.ios ? Math.min(root.tileRadius, 22) : root.tileRadius
    color: root.active
        ? root.activeColor
        : (root.hovered
            ? (Theme.ios
                ? Theme.alpha(Theme.text, 0.14)
                : Theme.alpha(Theme.surfaceHighest, 0.82))
            : (Theme.ios
                ? Theme.alpha(Theme.text, 0.08)
                : Theme.alpha(Theme.surfaceHigh, 0.58)))
    border.width: 1
    border.color: root.active
        ? Qt.rgba(1, 1, 1, 0.16)
        : (Theme.ios
            ? Theme.alpha(Theme.outline, 0.14)
            : Theme.alpha(Theme.border, 0.5))
    opacity: root.interactive ? 1 : 0.55

    scale: root.pressed ? 0.955 : (root.hovered ? 1.025 : 1.0)
    transformOrigin: Item.Center

    Behavior on color { ColorAnimation { duration: 140 } }
    Behavior on scale {
        NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
    }

    // Soft inner highlight for the frosted tile surface.
    Rectangle {
        visible: !root.active && !Theme.ios
        anchors.fill: parent
        anchors.margins: 1
        radius: Math.max(0, parent.radius - 1)
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, Theme.lightTheme ? 0.32 : 0.055)
    }

    // Wide / medium card layout.
    Item {
        visible: !root.compact
        anchors.fill: parent
        anchors.margins: 14

        Rectangle {
            id: iconBox
            width: 36
            height: 36
            radius: 12
            color: root.active
                ? Qt.rgba(1, 1, 1, 0.18)
                : (Theme.ios
                    ? Theme.alpha(Theme.text, 0.08)
                    : Theme.alpha(Theme.accent, 0.16))

            Text {
                anchors.centerIn: parent
                text: root.icon
                color: root.active ? root.activeTextColor : (Theme.ios ? Theme.text : Theme.accent)
                font.family: Theme.iconFont
                font.pixelSize: root.iconSize
            }
        }

        Column {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            spacing: 1

            Text {
                width: parent.width
                text: root.title
                color: root.active ? root.activeTextColor : Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: 13
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                visible: text.length > 0
                text: root.subtitle
                color: root.active
                    ? Qt.rgba(root.activeTextColor.r, root.activeTextColor.g,
                        root.activeTextColor.b, 0.76)
                    : Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: 10
                elide: Text.ElideRight
            }
        }
    }

    // Compact square toggle layout.
    Item {
        visible: root.compact
        anchors.fill: parent

        Rectangle {
            id: compactIcon
            width: 36
            height: 36
            radius: 12
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.max(8, (parent.height - 36 - 18) / 2)
            color: root.active
                ? Qt.rgba(1, 1, 1, 0.18)
                : (Theme.ios
                    ? Theme.alpha(Theme.text, 0.08)
                    : Theme.alpha(Theme.accent, 0.16))

            Text {
                anchors.centerIn: parent
                text: root.icon
                color: root.active ? root.activeTextColor : (Theme.ios ? Theme.text : Theme.accent)
                font.family: Theme.iconFont
                font.pixelSize: root.iconSize
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 9
            width: parent.width - 10
            text: root.title
            color: root.active
                ? root.activeTextColor
                : Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: 10
            font.weight: Font.DemiBold
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.interactive
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                root.rightClicked();
            else
                root.clicked();
        }
    }
}
