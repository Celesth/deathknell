import QtQuick
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import qs.services

// Caelestia-style status island: a rounded surface capsule stacking live
// audio, network, bluetooth and battery glyphs in the secondary colour.
Rectangle {
    id: root

    readonly property var netDevices: Networking.devices ? Networking.devices.values : []
    readonly property bool wired: root.netDevices.some(d =>
        d && d.connected && d.type === DeviceType.Wired)
    readonly property bool wifiConnected: root.netDevices.some(d =>
        d && d.connected && d.type === DeviceType.Wifi)
    readonly property string netIcon: root.wired
        ? "󰈀"
        : (root.wifiConnected
            ? "󰖩"
            : (Networking.wifiEnabled ? "󰖩" : "󰖪"))

    readonly property var btAdapter: Bluetooth.defaultAdapter
    readonly property bool btConnected: Bluetooth.devices
        && Bluetooth.devices.values.some(d => d && d.connected)
    readonly property string btIcon: !root.btAdapter || !root.btAdapter.enabled
        ? "󰂲"
        : (root.btConnected ? "󰂱" : "󰂯")

    readonly property var battery: UPower.displayDevice
    readonly property bool showBattery: root.battery
        && root.battery.isPresent
        && root.battery.isLaptopBattery
    readonly property bool charging: root.battery
        && [UPowerDeviceState.Charging, UPowerDeviceState.FullyCharged,
            UPowerDeviceState.PendingCharge].includes(root.battery.state)
    readonly property string batteryIcon: {
        if (!root.battery)
            return "󰁹";
        if (root.charging)
            return "󰂄";
        const pct = Math.round(root.battery.percentage);
        if (pct <= 15)
            return "󰁺";
        if (pct <= 35)
            return "󰁻";
        if (pct <= 55)
            return "󰁽";
        if (pct <= 75)
            return "󰁿";
        if (pct <= 90)
            return "󰂁";
        return "󰁹";
    }
    readonly property bool batteryLow: root.showBattery
        && !root.charging && root.battery.percentage <= 20

    width: 42
    height: statusColumn.implicitHeight + 12

    radius: width / 2
    color: Theme.alpha(Theme.surface, 0.90)
    border.width: 1
    border.color: Theme.alpha(Theme.border, 0.45)

    Column {
        id: statusColumn
        anchors.centerIn: parent
        spacing: 4

        StatusIcon {
            glyph: AudioService.icon
            onClicked: AudioService.toggleMute()
            onWheeled: delta => AudioService.adjust(delta > 0 ? 5 : -5)
        }

        StatusIcon {
            glyph: root.netIcon
            onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
        }

        StatusIcon {
            glyph: root.btIcon
            onClicked: {
                if (root.btAdapter)
                    root.btAdapter.enabled = !root.btAdapter.enabled;
            }
        }

        StatusIcon {
            visible: root.showBattery
            glyph: root.batteryIcon
            colour: root.batteryLow ? Theme.danger : Theme.secondary
        }
    }

    component StatusIcon: Item {
        id: iconRoot

        property string glyph: ""
        property color colour: Theme.secondary
        signal clicked()
        signal wheeled(int delta)

        width: 26
        height: 24

        Rectangle {
            anchors.fill: parent
            radius: 9
            color: hover.containsMouse
                ? Theme.alpha(Theme.surfaceHigh, 0.85)
                : "transparent"
            Behavior on color { ColorAnimation { duration: 110 } }
        }

        Text {
            anchors.centerIn: parent
            text: iconRoot.glyph
            color: iconRoot.colour
            font.family: Theme.iconFont
            font.pixelSize: 16
        }

        MouseArea {
            id: hover
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: iconRoot.clicked()
            onWheel: wheel => {
                if (wheel.angleDelta.y)
                    iconRoot.wheeled(wheel.angleDelta.y);
            }
        }
    }
}
