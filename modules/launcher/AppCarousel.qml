import QtQuick
import qs.services
import qs.components

// Lightweight cover-flow carousel: five fixed cards, no timers, no physics and
// no canvas repaints. Only the visible window around the selection exists, so
// opening the launcher costs a handful of simple Rectangles and Images.
// revealProgress (0..1) drives the Caelestia-style fan-out morph.
Item {
    id: root

    property var results: []
    property int selectedIndex: 0
    property real centerX: width / 2
    property real centerY: height / 2
    property real uiScale: Theme.scale
    property real revealProgress: 1

    readonly property real cardW: 104 * root.uiScale
    readonly property real cardH: 118 * root.uiScale
    readonly property real spacing: 102 * root.uiScale
    readonly property real p: Math.max(0, Math.min(1, root.revealProgress))
    readonly property real emptyT: {
        const t = Math.max(0, Math.min(1, (root.p - 0.25) / 0.75));
        return t * t * (3 - 2 * t);
    }

    signal appClicked(var app)
    signal stepped(int delta)

    // Empty-results placeholder.
    Rectangle {
        visible: root.results.length === 0
        x: root.centerX - width / 2
        y: root.centerY - height / 2 + (1 - root.emptyT) * 18 * root.uiScale
        width: 240 * root.uiScale
        height: 106 * root.uiScale
        radius: Theme.ios ? 20 * root.uiScale : 24 * root.uiScale
        color: Theme.ios
            ? Theme.grouped
            : Theme.alpha(Theme.surface, 0.97)
        border.width: Theme.ios ? 0 : 1
        border.color: Theme.alpha(Theme.border, 0.6)
        opacity: root.emptyT
        scale: 0.82 + 0.18 * root.emptyT
        transformOrigin: Item.Center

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

    Repeater {
        model: 5

        delegate: Item {
            id: slot

            required property int index
            readonly property int offset: slot.index - 2
            readonly property int resultCount: root.results.length

            readonly property int resultIndex: {
                if (slot.resultCount === 0)
                    return -1;
                if (slot.resultCount >= 5) {
                    const i = root.selectedIndex + slot.offset;
                    return ((i % slot.resultCount) + slot.resultCount) % slot.resultCount;
                }
                const i = slot.index;
                return i < slot.resultCount ? i : -1;
            }

            readonly property real positionOffset: {
                if (slot.resultCount === 0)
                    return 0;
                if (slot.resultCount >= 5)
                    return slot.offset;
                return slot.index - (slot.resultCount - 1) / 2;
            }

            readonly property var entry: slot.resultIndex >= 0
                ? root.results[slot.resultIndex] : null
            readonly property var app: slot.entry ? slot.entry.app : null
            readonly property bool selected: slot.resultIndex >= 0
                && slot.resultIndex === root.selectedIndex
            readonly property real distance: Math.abs(slot.positionOffset)
            readonly property real baseScale: slot.selected
                ? 1.0 : (slot.distance <= 1.01 ? 0.84 : 0.66)

            // Staggered fan-out morph: centre card first, neighbours follow.
            readonly property real morphT: {
                const delay = Math.min(0.30, slot.distance * 0.09);
                const t = Math.max(0, Math.min(1,
                    (root.p - delay) / Math.max(0.01, 1 - delay)));
                return t * t * (3 - 2 * t);
            }

            property bool hovered: false

            width: root.cardW
            height: root.cardH
            visible: slot.entry !== null
            x: root.centerX + slot.positionOffset * root.spacing - width / 2
            y: root.centerY - height / 2 + slot.distance * 16 * root.uiScale
            scale: slot.baseScale + (slot.hovered && !slot.selected ? 0.02 : 0)
            opacity: slot.entry === null ? 0
                : (slot.selected ? 1 : (slot.distance <= 1.01 ? 0.9 : 0.74))
            z: slot.selected ? 10 : Math.round(10 - slot.distance * 3)

            transformOrigin: Item.Center

            Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

            Item {
                id: morphCard
                anchors.fill: parent
                scale: 0.58 + 0.42 * slot.morphT
                opacity: slot.morphT
                y: -(1 - slot.morphT) * 26 * root.uiScale
                transformOrigin: Item.Center

                // Selected halo: static rounded fill, no blur/shader cost.
                Rectangle {
                    visible: slot.selected
                    anchors.centerIn: parent
                    width: parent.width + 16 * root.uiScale
                    height: parent.height + 16 * root.uiScale
                    radius: Theme.ios ? 27 * root.uiScale : 29 * root.uiScale
                    color: Theme.alpha(Theme.accent, Theme.ios ? 0.08 : 0.12)
                }

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.ios ? 22 * root.uiScale : 24 * root.uiScale
                    color: Theme.ios
                        ? Theme.grouped
                        : Theme.alpha(Theme.surface, 0.98)
                    border.width: slot.selected ? (Theme.ios ? 1.5 : 1.5) : 1
                    border.color: slot.selected
                        ? Theme.accent
                        : (slot.hovered
                            ? Theme.alpha(Theme.accent, Theme.ios ? 0.45 : 0.55)
                            : (Theme.ios
                                ? Theme.alpha(Theme.outline, 0.12)
                                : Theme.alpha(Theme.border, 0.5)))
                    Behavior on border.color { ColorAnimation { duration: 120 } }

                    Rectangle {
                        visible: !Theme.ios
                        anchors.fill: parent
                        anchors.margins: 1.5
                        radius: Math.max(0, parent.radius - 1.5)
                        color: "transparent"
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.035)
                    }
                }

                Image {
                    id: appIcon
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 20 * root.uiScale
                    width: 46 * root.uiScale
                    height: 46 * root.uiScale
                    source: slot.app ? Util.iconSource(slot.app.icon) : ""
                    sourceSize.width: Math.round(50 * root.uiScale)
                    sourceSize.height: Math.round(50 * root.uiScale)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    smooth: true
                    visible: status === Image.Ready
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 20 * root.uiScale
                    width: 46 * root.uiScale
                    height: 46 * root.uiScale
                    radius: Theme.ios ? 14 * root.uiScale : 15 * root.uiScale
                    visible: appIcon.status !== Image.Ready
                    color: Theme.ios
                        ? Theme.iosFill
                        : Theme.alpha(Theme.accentContainer, 0.7)

                    Text {
                        anchors.centerIn: parent
                        text: slot.app && slot.app.name.length > 0
                            ? slot.app.name.charAt(0).toUpperCase() : "?"
                        color: Theme.ios ? Theme.text : Theme.accentContainerText
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(19 * root.uiScale)
                        font.weight: Font.DemiBold
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 78 * root.uiScale
                    width: parent.width - 14 * root.uiScale
                    text: slot.app ? slot.app.name : ""
                    color: slot.selected ? Theme.text : Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.max(9, Math.round(11 * root.uiScale))
                    font.weight: slot.selected ? Font.DemiBold : Font.Medium
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: slot.hovered = true
                    onExited: slot.hovered = false
                    onClicked: {
                        if (slot.app)
                            root.appClicked(slot.app);
                    }
                    onWheel: wheel => {
                        root.stepped(wheel.angleDelta.y > 0 ? -1 : 1);
                        wheel.accepted = true;
                    }
                }
            }
        }
    }
}
