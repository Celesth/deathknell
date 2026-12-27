import QtQuick
import qs.services

// iOS segmented control (PillSegmentedControl in IosComponents.kt): a squircle
// grey track with a sliding squircle pill for the selected segment.
Item {
    id: root

    property var options: []
    property int selectedIndex: 0
    property int inset: 3
    property int segmentHeight: 30

    signal selected(int index)

    readonly property int optionCount: Math.max(1, root.options.length)
    readonly property real segmentWidth:
        Math.max(0, (root.width - root.inset * 2) / root.optionCount)

    implicitWidth: 168
    implicitHeight: 36
    width: implicitWidth
    height: implicitHeight

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.iosSegmentTrack
    }

    Rectangle {
        id: pill
        width: root.segmentWidth
        height: root.segmentHeight
        y: root.inset
        x: root.inset + root.segmentWidth
            * Math.max(0, Math.min(root.optionCount - 1, root.selectedIndex))
        radius: height / 2
        color: Theme.iosSegmentPill

        Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    }

    Row {
        anchors.fill: parent
        anchors.margins: root.inset
        spacing: 0

        Repeater {
            model: root.options

            delegate: Item {
                id: seg
                required property int index
                required property string modelData

                width: root.segmentWidth
                height: root.segmentHeight

                Text {
                    anchors.centerIn: parent
                    text: seg.modelData
                    color: Theme.iosSegmentLabel
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.weight: seg.index === root.selectedIndex
                        ? Font.DemiBold : Font.Medium
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (seg.index !== root.selectedIndex)
                            root.selected(seg.index);
                    }
                }
            }
        }
    }
}
