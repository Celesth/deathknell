import QtQuick
import qs.services

// Liquid-glass sheen + bright rim for iOS UI mode. Fill a rounded surface with
// this child as its first descendant; it stays invisible outside iOS mode.
Rectangle {
    id: root

    visible: Theme.ios
    anchors.fill: parent
    anchors.margins: 1
    radius: Math.max(0, (parent && parent.radius !== undefined ? parent.radius : height / 2) - 1)
    color: "transparent"
    border.width: 1
    border.color: Theme.alpha("#ffffff", Theme.lightTheme ? 0.55 : 0.09)

    gradient: Gradient {
        GradientStop { position: 0.0; color: Theme.iosSheenTop }
        GradientStop { position: 0.42; color: "transparent" }
        GradientStop { position: 1.0; color: Theme.iosSheenBottom }
    }
}
