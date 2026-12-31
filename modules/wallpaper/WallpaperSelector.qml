import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.components

PanelWindow {
    id: win

    required property var modelData
    screen: modelData

    readonly property string screenName: win.modelData ? win.modelData.name : ""
    readonly property bool open: UiState.wallpaperOpen
        && UiState.overlayScreen === win.screenName
    readonly property real uiScale: Theme.scale
    readonly property int columns: 4
    readonly property real cellWidth: Math.floor((win.panelWidth - 44) / win.columns)
    readonly property real cellHeight: Math.round(win.cellWidth * 0.60) + 34
    readonly property int rows: Math.max(1, Math.ceil(win.shown.length / win.columns))
    readonly property int panelWidth: Math.min(980, (win.width - 80) / win.uiScale)
    readonly property int panelHeight: Math.min((win.height - 80) / win.uiScale,
        Math.max(340, 194 + win.rows * win.cellHeight))

    property real progress: 0
    property bool closing: false
    readonly property bool panelShown: win.open || win.closing || win.progress > 0
    readonly property real p: Math.max(0, Math.min(1, win.progress))

    readonly property real screenAspect: (win.screen && win.screen.height > 0)
        ? win.screen.width / win.screen.height
        : 16 / 9
    readonly property real cropPreviewWidth: Math.max(300, Math.min(win.panelWidth - 44,
        Math.max(300, (win.height / win.uiScale - 260) * win.screenAspect)))

    property string query: ""
    readonly property var shown: {
        const q = win.query.trim().toLowerCase();
        const list = WallpaperService.files;
        if (q.length === 0)
            return list;
        return list.filter(p => Util.basename(p).toLowerCase().indexOf(q) !== -1);
    }

    property string cropPath: ""
    property real cropX: 0
    property real cropY: 0
    property real cropDragOriginX: 0
    property real cropDragOriginY: 0

    function grabFocus() {
        if (!win.open)
            return;
        if (win.cropPath.length > 0) {
            scope.forceActiveFocus();
        } else {
            scope.forceActiveFocus();
            search.forceActiveFocus();
        }
    }

    function openCrop(path) {
        const c = WallpaperService.cropFor(path);
        win.cropPath = path;
        win.cropX = c.x;
        win.cropY = c.y;
        Qt.callLater(function() {
            search.focus = false;
            scope.forceActiveFocus();
        });
    }

    function closeCrop() {
        win.cropPath = "";
        Qt.callLater(win.grabFocus);
    }

    function resetCrop() {
        win.cropX = 0;
        win.cropY = 0;
    }

    function applyCrop(closeAfter) {
        if (win.cropPath.length === 0)
            return;
        const ox = cropImage.width > cropViewport.width + 1 ? win.cropX : 0;
        const oy = cropImage.height > cropViewport.height + 1 ? win.cropY : 0;
        WallpaperService.setCrop(win.cropPath, ox, oy);
        WallpaperService.setWallpaper(win.cropPath);
        if (closeAfter)
            win.closeCrop();
    }

    onOpenChanged: {
        if (win.open) {
            win.closing = false;
            win.query = "";
            win.cropPath = "";
            WallpaperService.refresh();
            progressAnim.stop();
            progressAnim.duration = Theme.ios ? 360 : 300;
            progressAnim.easing.type = Easing.OutCubic;
            progressAnim.from = win.progress;
            progressAnim.to = 1;
            progressAnim.start();
            Qt.callLater(win.grabFocus);
        } else if (win.visible || win.closing) {
            win.closing = true;
            progressAnim.stop();
            progressAnim.duration = 210;
            progressAnim.easing.type = Easing.InCubic;
            progressAnim.from = win.progress;
            progressAnim.to = 0;
            progressAnim.start();
        }
    }
    onVisibleChanged: if (win.visible && win.open) Qt.callLater(win.grabFocus)

    NumberAnimation {
        id: progressAnim
        target: win
        property: "progress"
        onFinished: {
            if (!win.open) {
                win.closing = false;
                win.progress = 0;
            }
        }
    }

    Connections {
        target: UiState
        function onCropRequestChanged() {
            if (!win.open || UiState.cropRequest.length === 0)
                return;
            const path = UiState.cropRequest;
            UiState.cropRequest = "";
            win.openCrop(path);
        }
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    visible: win.panelShown
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "deathknell-wallpaper"
    WlrLayershell.keyboardFocus: win.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    FocusScope {
        id: scope
        anchors.fill: parent
        focus: win.open

        Keys.onEscapePressed: {
            if (win.cropPath.length > 0)
                win.closeCrop();
            else
                UiState.closeWallpaper();
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.alpha("#000000", 0.46)
            opacity: win.p

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    if (win.cropPath.length > 0)
                        win.closeCrop();
                    else
                        UiState.closeWallpaper();
                }
            }
        }

        Rectangle {
            id: panel
            width: win.panelWidth
            height: win.panelHeight
            anchors.centerIn: parent
            transformOrigin: Item.Center
            scale: win.uiScale * (0.94 + 0.06 * win.p)
            opacity: Math.min(1, win.p * 1.18)
            transform: Translate {
                y: (1 - win.p) * 22 * win.uiScale
            }
            radius: Theme.ios ? 30 : 24
            color: Theme.ios
                ? Theme.alpha(Theme.canvas, 0.97)
                : Theme.alpha(Theme.surface, 0.97)
            border.width: 1
            border.color: Theme.ios
                ? Theme.alpha(Theme.outline, 0.25)
                : Theme.alpha(Theme.border, 0.85)

            MouseArea { anchors.fill: parent }

            Item {
                anchors.fill: parent
                anchors.margins: 22

                Row {
                    id: header
                    width: parent.width
                    spacing: 12

                    Column {
                        width: header.width - closeBtn.width - 12
                        spacing: 3

                        Text {
                            text: "Wallpapers"
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.ios ? 28 : 20
                            font.weight: Theme.ios ? Font.Bold : Font.DemiBold
                        }

                        Text {
                            width: parent.width
                            text: WallpaperService.directory + "  ·  "
                                + WallpaperService.files.length + " files"
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.ios ? 12 : 11
                            elide: Text.ElideRight
                        }
                    }

                    IconButton {
                        id: closeBtn
                        icon: "󰅖"
                        iconSize: 16
                        buttonSize: 32
                        bordered: true
                        onClicked: UiState.closeWallpaper()
                    }
                }

                Row {
                    id: toolbar
                    anchors.top: header.bottom
                    anchors.topMargin: 16
                    width: parent.width
                    spacing: 10

                    TextField {
                        id: search
                        width: parent.width - randomBtn.width - matugenBox.width - 20
                        height: 34
                        placeholderText: "Search wallpapers…"
                        onTextChanged: win.query = text
                        onAccepted: if (win.shown.length > 0) WallpaperService.setWallpaper(win.shown[0])
                    }

                    CapsuleButton {
                        id: randomBtn
                        label: "Random"
                        icon: "󰒝"
                        buttonHeight: 34
                        onClicked: WallpaperService.random()
                    }

                    Rectangle {
                        id: matugenBox
                        width: matugenRow.width + 20
                        height: 34
                        radius: 17
                        color: Theme.ios
                            ? Theme.iosFill
                            : Theme.alpha(Theme.surfaceHigh, 0.75)
                        border.width: Theme.ios ? 0 : 1
                        border.color: Theme.alpha(Theme.border, 0.65)

                        Row {
                            id: matugenRow
                            anchors.centerIn: parent
                            spacing: 8

                            Text {
                                text: "Matugen"
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            ToggleSwitch {
                                checked: Config.wallpaper.matugen
                                anchors.verticalCenter: parent.verticalCenter
                                onToggled: checked => WallpaperService.setMatugen(checked)
                            }
                        }
                    }
                }

                Item {
                    id: footer
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 20

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: win.shown.length + " of " + WallpaperService.files.length
                            + " wallpapers  ·  right-click to reframe · double-click to apply and close"
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: "engine: " + WallpaperService.effectiveTool
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                    }
                }

                GridView {
                    id: grid
                    anchors.top: toolbar.bottom
                    anchors.topMargin: 16
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: footer.top
                    anchors.bottomMargin: 14
                    clip: true
                    cellWidth: win.cellWidth
                    cellHeight: win.cellHeight
                    model: win.shown
                    boundsBehavior: Flickable.StopAtBounds
                    cacheBuffer: 900

                    delegate: Item {
                        id: gridItem
                        required property var modelData
                        width: grid.cellWidth
                        height: grid.cellHeight

                        Rectangle {
                            id: card
                            anchors.fill: parent
                            anchors.rightMargin: 10
                            anchors.bottomMargin: 10
                            radius: Theme.ios ? 16 : 14
                            color: Theme.ios
                                ? Theme.grouped
                                : Theme.alpha(Theme.surfaceLow, 0.9)
                            border.width: WallpaperService.currentPath === gridItem.modelData ? 2 : (Theme.ios ? 0 : 1)
                            border.color: WallpaperService.currentPath === gridItem.modelData
                                ? Theme.accent
                                : (mouse.containsMouse
                                    ? Theme.alpha(Theme.accent, 0.7)
                                    : Theme.alpha(Theme.border, 0.7))
                            clip: true

                            Image {
                                anchors.fill: parent
                                source: Util.fileUrl(gridItem.modelData)
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                sourceSize.width: 480
                                sourceSize.height: 300
                            }

                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                height: 40
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: "transparent" }
                                    GradientStop { position: 1.0; color: Theme.alpha("#000000", 0.72) }
                                }
                            }

                            Text {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                anchors.bottomMargin: 8
                                text: Util.basename(gridItem.modelData)
                                color: "#f8fafc"
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                elide: Text.ElideRight
                            }

                            Rectangle {
                                visible: WallpaperService.currentPath === gridItem.modelData
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.margins: 8
                                width: 22
                                height: 22
                                radius: 11
                                color: Theme.accent

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰄬"
                                    color: Theme.accentText
                                    font.family: Theme.iconFont
                                    font.pixelSize: 12
                                }
                            }

                            Rectangle {
                                visible: WallpaperService.hasCrop(gridItem.modelData)
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.margins: 8
                                width: cropBadge.width + 14
                                height: 20
                                radius: 10
                                color: Theme.alpha("#000000", 0.6)

                                Text {
                                    id: cropBadge
                                    anchors.centerIn: parent
                                    text: "framed"
                                    color: "#f8fafc"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 9
                                }
                            }

                            MouseArea {
                                id: mouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: mouse => {
                                    if (mouse.button === Qt.RightButton)
                                        win.openCrop(gridItem.modelData);
                                    else
                                        WallpaperService.setWallpaper(gridItem.modelData);
                                }
                                onDoubleClicked: mouse => {
                                    if (mouse.button !== Qt.LeftButton)
                                        return;
                                    WallpaperService.setWallpaper(gridItem.modelData);
                                    UiState.closeWallpaper();
                                }
                            }
                        }
                    }
                }

                Text {
                    visible: win.shown.length === 0
                    anchors.centerIn: grid
                    width: grid.width - 40
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: WallpaperService.files.length === 0
                        ? "No wallpapers in " + WallpaperService.directory
                        : "Nothing matches “" + win.query + "”"
                    color: Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            z: 15
            visible: win.cropPath.length > 0
            color: Theme.alpha("#000000", 0.62)

            MouseArea {
                anchors.fill: parent
                onClicked: win.closeCrop()
            }
        }

        Rectangle {
            id: cropPanel
            visible: win.cropPath.length > 0
            width: win.cropPreviewWidth + 44
            height: cropColumn.implicitHeight + 44
            anchors.centerIn: parent
            scale: win.uiScale
            radius: Theme.ios ? 30 : 24
            color: Theme.ios
                ? Theme.alpha(Theme.canvas, 0.98)
                : Theme.alpha(Theme.surface, 0.98)
            border.width: 1
            border.color: Theme.ios
                ? Theme.alpha(Theme.outline, 0.25)
                : Theme.alpha(Theme.border, 0.9)
            z: 20

            MouseArea { anchors.fill: parent }

            Column {
                id: cropColumn
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 22
                spacing: 14

                Row {
                    id: cropHeader
                    width: parent.width
                    spacing: 12

                    Column {
                        width: cropHeader.width - cropClose.width - 12
                        spacing: 3

                        Text {
                            text: "Adjust framing"
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.ios ? 22 : 18
                            font.weight: Theme.ios ? Font.Bold : Font.DemiBold
                        }

                        Text {
                            width: parent.width
                            text: Util.basename(win.cropPath)
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            elide: Text.ElideMiddle
                        }
                    }

                    IconButton {
                        id: cropClose
                        icon: "󰅖"
                        iconSize: 16
                        buttonSize: 32
                        bordered: true
                        onClicked: win.closeCrop()
                    }
                }

                Rectangle {
                    id: cropViewport
                    width: parent.width
                    height: width / win.screenAspect
                    radius: Theme.ios ? 16 : 14
                    color: Theme.alpha("#000000", 0.72)
                    border.width: Theme.ios ? 0 : 1
                    border.color: Theme.alpha(Theme.border, 0.8)
                    clip: true

                    Image {
                        id: cropImage
                        source: win.cropPath.length > 0 ? Util.fileUrl(win.cropPath) : ""
                        asynchronous: true
                        cache: false
                        smooth: true
                        fillMode: Image.PreserveAspectFit

                        readonly property real coverScale: Math.max(
                            cropViewport.width / Math.max(1, implicitWidth),
                            cropViewport.height / Math.max(1, implicitHeight))
                        width: Math.max(1, implicitWidth * coverScale)
                        height: Math.max(1, implicitHeight * coverScale)
                        x: -(width - cropViewport.width) * (1 + win.cropX) / 2
                        y: -(height - cropViewport.height) * (1 + win.cropY) / 2
                    }

                    // Rule-of-thirds guides.
                    Rectangle {
                        x: Math.round(cropViewport.width / 3)
                        width: 1
                        height: parent.height
                        color: Theme.alpha("#ffffff", 0.4)
                    }
                    Rectangle {
                        x: Math.round(cropViewport.width * 2 / 3)
                        width: 1
                        height: parent.height
                        color: Theme.alpha("#ffffff", 0.4)
                    }
                    Rectangle {
                        y: Math.round(cropViewport.height / 3)
                        width: parent.width
                        height: 1
                        color: Theme.alpha("#ffffff", 0.4)
                    }
                    Rectangle {
                        y: Math.round(cropViewport.height * 2 / 3)
                        width: parent.width
                        height: 1
                        color: Theme.alpha("#ffffff", 0.4)
                    }

                    Rectangle {
                        width: 18
                        height: 18
                        radius: 9
                        anchors.centerIn: parent
                        color: "transparent"
                        border.width: 1
                        border.color: Theme.alpha("#ffffff", 0.55)
                    }

                    MouseArea {
                        id: cropDrag
                        anchors.fill: parent
                        cursorShape: Qt.SizeAllCursor
                        property real startX: 0
                        property real startY: 0

                        onPressed: mouse => {
                            cropDrag.startX = mouse.x;
                            cropDrag.startY = mouse.y;
                            win.cropDragOriginX = win.cropX;
                            win.cropDragOriginY = win.cropY;
                        }
                        onPositionChanged: mouse => {
                            if (!pressed)
                                return;
                            const overflowX = cropImage.width - cropViewport.width;
                            const overflowY = cropImage.height - cropViewport.height;
                            if (overflowX > 1) {
                                win.cropX = Math.max(-1, Math.min(1,
                                    win.cropDragOriginX - (mouse.x - cropDrag.startX) * 2 / overflowX));
                            }
                            if (overflowY > 1) {
                                win.cropY = Math.max(-1, Math.min(1,
                                    win.cropDragOriginY - (mouse.y - cropDrag.startY) * 2 / overflowY));
                            }
                        }
                        onDoubleClicked: win.resetCrop()
                    }
                }

                Row {
                    id: cropFooter
                    width: parent.width
                    spacing: 8

                    Text {
                        width: cropFooter.width - resetCropBtn.width - applyCropBtn.width
                            - applyCloseBtn.width - 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Drag the image to choose the visible area · double-click to re-centre"
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        elide: Text.ElideRight
                    }

                    CapsuleButton {
                        id: resetCropBtn
                        label: "Reset"
                        icon: "󰑓"
                        buttonHeight: 30
                        onClicked: win.resetCrop()
                    }

                    CapsuleButton {
                        id: applyCropBtn
                        label: "Apply"
                        buttonHeight: 30
                        onClicked: win.applyCrop(false)
                    }

                    CapsuleButton {
                        id: applyCloseBtn
                        label: "Apply & close"
                        buttonHeight: 30
                        primary: true
                        onClicked: win.applyCrop(true)
                    }
                }
            }
        }
    }
}
