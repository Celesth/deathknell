import QtQuick
import qs.services

// Caelestia-style focused window island: an app category glyph above a title
// rotated 90° clockwise along the vertical bar. The rotated title is elided to
// whatever vertical space the column can spare.
Item {
    id: root

    property string title: ""
    property string appClass: ""
    property real maxHeight: 300

    readonly property string shownTitle: root.title.length > 0 ? root.title : "Desktop"
    readonly property real maxTitleLength: Math.max(48, root.maxHeight - 38)
    readonly property real titleLength: Math.min(root.maxTitleLength,
        Math.max(30, titleMetrics.width))

    function glyphFor(cls) {
        const c = String(cls || "").toLowerCase();
        if (/kitty|alacritty|foot|wezterm|terminal|konsole|kgx|ptyxis/.test(c))
            return "";
        if (/firefox|chrom|helium|brave|vivaldi|zen|epiphany|webkit/.test(c))
            return "";
        if (/code|vscodium|zed|nvim|neovide|idea|pycharm|webstorm|sublime/.test(c))
            return "";
        if (/dolphin|nautilus|thunar|nemo|files|pcmanfm/.test(c))
            return "";
        if (/spotify|mpv|vlc|music|player|audacious|rhythmbox/.test(c))
            return "󰎇";
        if (/steam|game|retroarch|prism|lutris|heroic/.test(c))
            return "";
        if (/discord|telegram|slack|whatsapp|element|signal/.test(c))
            return "";
        if (/gimp|krita|inkscape|blender/.test(c))
            return "";
        if (/settings|systemsettings|control/.test(c))
            return "󰒓";
        return "󰍹";
    }

    width: 42
    height: icon.implicitHeight + 8 + titleBox.height

    TextMetrics {
        id: titleMetrics
        font: titleText.font
        text: root.shownTitle
    }

    Text {
        id: icon

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        text: root.glyphFor(root.appClass)
        color: Theme.accent
        font.family: Theme.iconFont
        font.pixelSize: 18
        font.weight: Font.Medium
    }

    Item {
        id: titleBox

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: icon.bottom
        anchors.topMargin: 8
        width: 20
        height: root.titleLength
        clip: true

        Text {
            id: titleText

            text: root.shownTitle
            color: root.title.length > 0 ? Theme.accent : Theme.muted
            font.family: Theme.fontFamily
            font.pixelSize: 11
            font.weight: Font.DemiBold
            font.letterSpacing: 0.7
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignLeft
            verticalAlignment: Text.AlignVCenter
            width: titleBox.height
            height: titleBox.width
            anchors.centerIn: parent
            rotation: 90
            transformOrigin: Item.Center
        }
    }
}
