import QtQuick
import qs.services

// HyperOS-style app drawer grid: squircle icon tiles in a scrollable grid.
// Delegates are lightweight and only the visible rows are instantiated by
// GridView. `revealProgress` drives the staggered ease-in entrance.
GridView {
    id: root

    property var results: []
    property int selectedIndex: 0
    property real revealProgress: 1
    property real uiScale: Theme.scale
    property int columns: 6

    signal appClicked(var app)

    readonly property real p: Math.max(0, Math.min(1, root.revealProgress))

    cellWidth: Math.floor(width / Math.max(1, root.columns))
    cellHeight: Math.round(112 * root.uiScale)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    flow: GridView.FlowLeftToRight
    model: root.results.length

    function scrollToTop() {
        root.positionViewAtBeginning();
    }

    function ensureSelectedVisible() {
        if (root.selectedIndex >= 0 && root.selectedIndex < root.results.length)
            root.positionViewAtIndex(root.selectedIndex, GridView.Contain);
    }

    delegate: Item {
        id: cell

        required property int index

        readonly property var entry: cell.index >= 0 && cell.index < root.results.length
            ? root.results[cell.index] : null
        readonly property var app: cell.entry ? cell.entry.app : null
        readonly property bool selected: cell.index === root.selectedIndex
        readonly property real enter: {
            const delay = Math.min(0.24, cell.index * 0.012);
            const t = Math.max(0, Math.min(1,
                (root.p - delay) / Math.max(0.01, 1 - delay)));
            return t * t * (3 - 2 * t);
        }

        width: root.cellWidth
        height: root.cellHeight

        Item {
            id: content
            anchors.fill: parent
            opacity: cell.enter
            scale: (0.88 + 0.12 * cell.enter)
                * (area.pressed ? 0.94 : (area.containsMouse ? 1.045 : 1.0))
            transformOrigin: Item.Center

            // Squircle icon tile.
            Rectangle {
                id: tile
                anchors.horizontalCenter: parent.horizontalCenter
                y: 12 * root.uiScale
                width: Math.round(64 * root.uiScale)
                height: Math.round(64 * root.uiScale)
                radius: Math.round((Theme.ios ? 20 : 19) * root.uiScale)
                color: cell.selected
                    ? Theme.alpha(Theme.accent, Theme.ios ? 0.14 : 0.20)
                    : (area.containsMouse
                        ? (Theme.ios
                            ? Theme.alpha(Theme.text, 0.13)
                            : Theme.alpha(Theme.surfaceHigh, 0.88))
                        : (Theme.ios
                            ? Theme.alpha(Theme.text, 0.07)
                            : Theme.alpha(Theme.surfaceHigh, 0.46)))
                border.width: 1
                border.color: cell.selected
                    ? Theme.accent
                    : (Theme.ios
                        ? Theme.alpha(Theme.outline, 0.16)
                        : Theme.alpha(Theme.border, 0.42))
                Behavior on color { ColorAnimation { duration: 130 } }
                Behavior on border.color { ColorAnimation { duration: 130 } }

                Image {
                    id: appIcon
                    anchors.centerIn: parent
                    width: Math.round(44 * root.uiScale)
                    height: Math.round(44 * root.uiScale)
                    source: cell.app ? (cell.app.iconSource || Util.iconSource(cell.app.icon)) : ""
                    sourceSize.width: Math.round(48 * root.uiScale)
                    sourceSize.height: Math.round(48 * root.uiScale)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    smooth: true
                    visible: status === Image.Ready
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: Math.round(44 * root.uiScale)
                    height: Math.round(44 * root.uiScale)
                    radius: Math.round(13 * root.uiScale)
                    visible: appIcon.status !== Image.Ready
                    color: Theme.ios
                        ? Theme.iosFill
                        : Theme.alpha(Theme.accentContainer, 0.7)

                    Text {
                        anchors.centerIn: parent
                        text: cell.app && cell.app.name.length > 0
                            ? cell.app.name.charAt(0).toUpperCase() : "?"
                        color: Theme.ios ? Theme.text : Theme.accentContainerText
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(18 * root.uiScale)
                        font.weight: Font.DemiBold
                    }
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 82 * root.uiScale
                width: Math.min(parent.width - 14 * root.uiScale,
                    Math.round(104 * root.uiScale))
                text: cell.app ? cell.app.name : ""
                color: cell.selected ? Theme.text : Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: Math.max(9, Math.round(11 * root.uiScale))
                font.weight: cell.selected ? Font.DemiBold : Font.Medium
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideMiddle
                maximumLineCount: 1
            }

            // Subtle selected underline/dot.
            Rectangle {
                visible: cell.selected
                anchors.horizontalCenter: parent.horizontalCenter
                y: 101 * root.uiScale
                width: 12 * root.uiScale
                height: 3 * root.uiScale
                radius: height / 2
                color: Theme.accent
            }

            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (cell.app)
                        root.appClicked(cell.app);
                }
            }
        }
    }

    // Empty-results placeholder.
    Item {
        visible: root.results.length === 0
        anchors.centerIn: parent
        width: Math.min(280 * root.uiScale, parent.width - 32)
        height: 108 * root.uiScale
        opacity: root.p

        Column {
            anchors.centerIn: parent
            spacing: 6 * root.uiScale

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 9 * root.uiScale

                Text {
                    text: "󰍉"
                    color: Theme.muted
                    font.family: Theme.iconFont
                    font.pixelSize: Math.round(20 * root.uiScale)
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: "No matching apps"
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(14 * root.uiScale)
                    font.weight: Font.DemiBold
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Try another name or keyword"
                color: Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: Math.max(9, Math.round(11 * root.uiScale))
            }
        }
    }
}
