import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Window

// An Omarchy-inspired X11 bar for the SM-T560's software framebuffer.
// The launcher shares this shell and reloads with its configuration.
// DWM remains the window manager; the launcher pins this window to all tags.
FloatingWindow {
    id: panel
    title: "gtelwifi-qs-panel"
    readonly property int displayWidth: screen ? screen.width : 800
    implicitWidth: displayWidth
    implicitHeight: 40
    minimumSize: Qt.size(displayWidth, 40)
    maximumSize: Qt.size(displayWidth, 40)
    color: "transparent"

    readonly property color accent: "#b59790"
    readonly property color foreground: "#FAFCFB"
    readonly property color muted: "#584e51"
    readonly property string monoFont: "DejaVuSansM Nerd Font"
    FontLoader { id: materialIcons; source: "file:///home/user/.local/share/fonts/MaterialIconsOutlined-Regular.otf" }
    property string menuKind: ""
    property bool audioOpen: false
    property bool calendarOpen: false
    property int calendarYear: 2026
    property int calendarMonth: 0

    function openConnections(kind) {
        energyOpen = false
        borderRefresh.restart()
        calendarOpen = false
        audioOpen = false
        if (menuKind === kind) {
            menuKind = ""
            return
        }
        menuKind = kind
        if (kind === "wifi") wifiScan.startDetached()
        else {
            bluetoothStatusClear.startDetached()
            if (bluetoothState.text().trim() === "on") bluetoothAutoScan.startDetached()
        }
    }

    function parsedRows(contents) {
        const value = contents.trim()
        return value ? value.split("\n").map(line => line.split("\t")) : []
    }

    function audioLabel() {
        const selected = audioRoute.text().trim()
        for (const row of parsedRows(audioDevices.text())) {
            if (row[0] === selected) return row[1]
        }
        return selected.startsWith("bt:") ? "Bluetooth desconectado" : "Alto-falante do tablet"
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    FileView {
        id: battery
        path: "/sys/class/power_supply/battery/capacity"
    }
    FileView {
        id: batteryStatus
        path: "/sys/class/power_supply/battery/status"
        printErrors: false
    }

    FileView {
        id: wifi
        path: "/sys/class/net/wlan0/operstate"
    }

    FileView {
        id: bluetoothState
        path: "/home/user/.cache/gtelwifi/bluetooth-state"
    }

    FileView {
        id: wifiNetworks
        path: "/home/user/.cache/gtelwifi/wifi-networks"
    }

    FileView {
        id: bluetoothDevices
        path: "/home/user/.cache/gtelwifi/bluetooth-devices"
    }
    FileView {
        id: bluetoothScanStatus
        path: "/home/user/.cache/gtelwifi/bluetooth-scan-status"
    }
    FileView { id: bluetoothActionStatus; path: "/home/user/.cache/gtelwifi/bluetooth-action-status"; printErrors: false }

    FileView { id: audioRoute; path: "/home/user/.cache/gtelwifi/audio-route" }
    FileView { id: audioVolume; path: "/home/user/.cache/gtelwifi/audio-volume" }
    FileView { id: audioDevices; path: "/home/user/.cache/gtelwifi/audio-devices" }
    FileView { id: audioError; path: "/home/user/.cache/gtelwifi/audio-error" }

    FileView {
        id: wallpaperChoice
        path: "/home/user/.cache/gtelwifi/wallpaper"
    }

    Timer {
        interval: 15000
        running: true
        repeat: true
        onTriggered: {
            energyState.reload()
            battery.reload()
            batteryStatus.reload()
            wifi.reload()
        }
    }

    Process { id: bluetoothRefresh; command: ["/home/user/.local/bin/gtelwifi-bluetooth-toggle.sh", "status"] }
    Process { id: bluetoothToggle; command: ["/home/user/.local/bin/gtelwifi-bluetooth-toggle.sh", "toggle"] }
    Process { id: wifiScan; command: ["/home/user/.local/bin/gtelwifi-connection-menu.sh", "wifi-scan"] }
    Process { id: bluetoothScan; command: ["/home/user/.local/bin/gtelwifi-connection-menu.sh", "bt-scan"] }
    Process { id: bluetoothAutoScan; command: ["/home/user/.local/bin/gtelwifi-connection-menu.sh", "bt-scan-auto"] }
    Process { id: bluetoothStatusClear; command: ["/home/user/.local/bin/gtelwifi-connection-menu.sh", "bt-status-clear"] }
    Process { id: connectionAction }
    Process { id: audioStatus; command: ["/home/user/.local/bin/gtelwifi-audio-control.sh", "status"] }
    Process { id: audioAction }
    Process { id: clearPanelBorder; command: ["/usr/bin/python3", "/home/user/.local/bin/gtelwifi-panel-border.py"] }
    Timer { id: borderRefresh; interval: 300; onTriggered: clearPanelBorder.startDetached() }
    Connections {
        target: panel.contentItem.Window.window
        function onActiveChanged() { borderRefresh.restart() }
    }
    Component.onCompleted: {
        borderRefresh.restart()
        bluetoothRefresh.startDetached()
        audioStatus.startDetached()
    }

    Timer {
        interval: 15000
        running: true
        repeat: true
        onTriggered: {
            bluetoothRefresh.startDetached()
            bluetoothState.reload()
        }
    }

    Timer {
        id: bluetoothClickRefresh
        interval: 1600
        repeat: false
        onTriggered: bluetoothState.reload()
    }

    Timer {
        interval: 1000
        running: panel.menuKind !== ""
        repeat: true
        onTriggered: {
            wifiNetworks.reload()
            bluetoothDevices.reload()
            bluetoothScanStatus.reload()
            bluetoothActionStatus.reload()
            bluetoothState.reload()
        }
    }

    Timer {
        interval: 3000
        running: panel.audioOpen
        repeat: true
        onTriggered: {
            audioStatus.startDetached()
            audioRoute.reload()
            audioVolume.reload()
            audioDevices.reload()
            audioError.reload()
        }
    }

    Process { id: terminal; command: ["/usr/sbin/st", "-f", "monospace:pixelsize=11"] }
    Process { id: keyboard; command: ["/usr/sbin/sxmo_keyboard.sh", "toggle"] }

    TabletLauncher {
        id: launcher
        panelWindow: panel
        onLockRequested: tabletLock.locked = true
        onWallpaperChanged: wallpaperRefresh.restart()
        onConnectionsRequested: kind => panel.openConnections(kind)
    }
    TabletLock { id: tabletLock; panelWindow: panel }
    Timer { id: wallpaperRefresh; interval: 500; onTriggered: wallpaperChoice.reload() }

    Rectangle { x: 3; y: 3; width: 226; height: 34; radius: 17; color: "#ee181719"; border.color: "#80645659" }
    Rectangle { x: (panel.width - 164) / 2; y: 3; width: 164; height: 34; radius: 17; color: "#ee181719"; border.color: "#80645659" }
    Rectangle { x: panel.width - 279; y: 3; width: 276; height: 34; radius: 17; color: "#ee181719"; border.color: "#80645659" }

    Rectangle {
        x: 6; y: 5; width: 44; height: 30
        color: "transparent"
        Text {
            anchors.centerIn: parent
            text: "\ue88a"; font.family: materialIcons.name; font.pixelSize: 23; color: panel.foreground
        }
        MouseArea {
            x: -6; y: -5; width: 54; height: 40
            onClicked: {
                borderRefresh.restart()
                panel.energyOpen = false
                panel.menuKind = ""
                launcher.opened = !launcher.opened
            }
        }
    }

    Repeater {
        model: 5
        delegate: Rectangle {
            x: 57 + index * 34
            y: 5
            width: 28
            height: 30
            radius: 6
            color: "#55161416"
            border.color: "#80332e31"
            border.width: 1

            Process {
                id: switchTag
                command: ["/usr/sbin/xdotool", "key", "--clearmodifiers", "Super+" + (index + 1)]
            }

            Text {
                anchors.centerIn: parent
                text: String(index + 1)
                color: panel.foreground
                font.family: panel.monoFont
                font.pixelSize: 11
            }

            MouseArea { x: -3; y: -5; width: 34; height: 40; onClicked: { borderRefresh.restart(); switchTag.startDetached() } }
        }
    }

    Text {
        x: (panel.width - width) / 2; width: 150
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignHCenter
        text: ["dom", "seg", "ter", "qua", "qui", "sex", "sáb"][clock.date.getDay()] + " " + Qt.formatTime(clock.date, "HH:mm")
        color: panel.foreground
        font.family: panel.monoFont
        font.pixelSize: 13
        MouseArea {
            anchors.fill: parent
            anchors.margins: -8
            onClicked: {
                borderRefresh.restart()
                panel.audioOpen = false
                panel.energyOpen = false
                panel.menuKind = ""
                if (!panel.calendarOpen) {
                    const today = new Date()
                    panel.calendarYear = today.getFullYear()
                    panel.calendarMonth = today.getMonth()
                }
                panel.calendarOpen = !panel.calendarOpen
            }
        }
    }

    PopupWindow {
        id: calendarPopup
        anchor.window: panel
        anchor.rect.x: Math.max(0, (panel.width - 350) / 2)
        anchor.rect.y: 40
        implicitWidth: 350
        implicitHeight: 340
        color: "#0c0b0c"
        visible: panel.calendarOpen

        Rectangle { anchors.fill: parent; radius: 12; color: "#181719"; border.color: panel.muted }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 18
            text: ["janeiro", "fevereiro", "março", "abril", "maio", "junho", "julho", "agosto", "setembro", "outubro", "novembro", "dezembro"][panel.calendarMonth] + " " + panel.calendarYear
            color: panel.foreground; font.pixelSize: 19; font.bold: true
        }
        Repeater {
            model: 2
            delegate: Rectangle {
                required property int index
                x: index === 0 ? 12 : 294; y: 8; width: 44; height: 42; radius: 9
                color: "#302a2c"
                Text { anchors.centerIn: parent; text: index === 0 ? "‹" : "›"; color: panel.foreground; font.pixelSize: 28 }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        const d = new Date(panel.calendarYear, panel.calendarMonth + (index === 0 ? -1 : 1), 1)
                        panel.calendarYear = d.getFullYear()
                        panel.calendarMonth = d.getMonth()
                    }
                }
            }
        }
        Grid {
            x: 14; y: 58; columns: 7; rowSpacing: 3; columnSpacing: 2
            Repeater {
                model: ["D", "S", "T", "Q", "Q", "S", "S"]
                Text { required property string modelData; width: 44; height: 25; horizontalAlignment: Text.AlignHCenter; text: modelData; color: "#a5a0b6"; font.pixelSize: 14 }
            }
            Repeater {
                model: 42
                delegate: Rectangle {
                    required property int index
                    readonly property int day: index - new Date(panel.calendarYear, panel.calendarMonth, 1).getDay() + 1
                    readonly property int daysInMonth: new Date(panel.calendarYear, panel.calendarMonth + 1, 0).getDate()
                    readonly property bool validDay: day > 0 && day <= daysInMonth
                    readonly property bool isToday: validDay && day === clock.date.getDate() && panel.calendarMonth === clock.date.getMonth() && panel.calendarYear === clock.date.getFullYear()
                    width: 44; height: 38; radius: 19; color: isToday ? "#806b6a" : "transparent"
                    Text { anchors.centerIn: parent; text: parent.validDay ? parent.day : ""; color: panel.foreground; font.pixelSize: 16 }
                }
            }
        }
    }

    Rectangle {
        x: panel.width - 274; y: 5; width: 38; height: 30
        radius: 6
        color: panel.audioOpen ? "#66584e51" : "#55161416"
        Text {
            anchors.centerIn: parent
            text: "\ue050"
            color: panel.foreground
            font.family: materialIcons.name
            font.pixelSize: 20
        }
        MouseArea {
            x: -3; y: -5; width: 44; height: 40
            onClicked: {
                borderRefresh.restart()
                panel.calendarOpen = false
                panel.energyOpen = false
                panel.menuKind = ""
                panel.audioOpen = !panel.audioOpen
                if (panel.audioOpen) audioStatus.startDetached()
            }
        }
    }

    PopupWindow {
        id: audioPopup
        anchor.window: panel
        anchor.rect.x: panel.width - 386
        anchor.rect.y: 40
        implicitWidth: 380
        implicitHeight: 320
        color: "#0c0b0c"
        grabFocus: false
        visible: panel.audioOpen
        onVisibleChanged: if (!visible) panel.audioOpen = false

        Rectangle {
            anchors.fill: parent
            color: "#0c0b0c"
            border.color: panel.muted
            border.width: 1
            radius: 10
        }
        Text {
            x: 20; y: 17
            text: "Som"
            color: panel.foreground
            font.family: panel.monoFont
            font.bold: true
            font.pixelSize: 18
        }
        Text {
            x: 20; y: 47; width: 340
            text: "SAÍDA: " + panel.audioLabel().toUpperCase()
            elide: Text.ElideRight
            color: "#a5a0b6"
            font.family: panel.monoFont
            font.pixelSize: 11
        }
        Rectangle { x: 18; y: 78; width: 344; height: 1; color: panel.muted }
        Text {
            x: 20; y: 97
            text: "VOLUME"
            color: "#cfd3cd"
            font.family: panel.monoFont
            font.pixelSize: 11
        }
        Text {
            x: 314; y: 95; width: 48
            horizontalAlignment: Text.AlignRight
            text: volumeSlider.dragPercent >= 0 ? volumeSlider.dragPercent + "%" : (audioVolume.text().trim() || "0") + "%"
            color: panel.foreground
            font.family: panel.monoFont
            font.pixelSize: 13
        }
        Item {
            id: volumeSlider
            x: 20; y: 122; width: 340; height: 34
            property int dragPercent: -1
            Rectangle {
                x: 0; y: 13; width: parent.width; height: 8
                radius: 4; color: panel.muted
            }
            Rectangle {
                x: 0; y: 13
                width: parent.width * Math.max(0, Math.min(100, volumeSlider.dragPercent >= 0 ? volumeSlider.dragPercent : Number(audioVolume.text().trim() || "0"))) / 100
                height: 8; radius: 4; color: "#87a9b0"
            }
            MouseArea {
                anchors.fill: parent
                onPressed: mouse => volumeSlider.dragPercent = Math.max(0, Math.min(100, Math.round(mouse.x * 100 / width)))
                onPositionChanged: mouse => {
                    if (pressed) volumeSlider.dragPercent = Math.max(0, Math.min(100, Math.round(mouse.x * 100 / width)))
                }
                onReleased: {
                    audioAction.command = ["/home/user/.local/bin/gtelwifi-audio-control.sh", "volume", String(volumeSlider.dragPercent)]
                    audioAction.startDetached()
                    volumeSlider.dragPercent = -1
                }
            }
        }
        Text {
            x: 20; y: 168
            text: "ESCOLHER SAÍDA"
            color: "#cfd3cd"
            font.family: panel.monoFont
            font.pixelSize: 11
        }
        Flickable {
            x: 14; y: 190; width: 352; height: 116
            contentWidth: width
            contentHeight: outputRows.height
            clip: true
            Column {
                id: outputRows
                width: parent.width
                spacing: 6
                Repeater {
                    model: panel.parsedRows(audioDevices.text())
                    delegate: Rectangle {
                        required property var modelData
                        width: outputRows.width; height: 50; radius: 7
                        color: audioRoute.text().trim() === modelData[0] ? "#2e3335" : "#1b191b"
                        border.color: audioRoute.text().trim() === modelData[0] ? "#87a9b0" : "#40383b"
                        border.width: 1
                        Text {
                            x: 12; anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 46; elide: Text.ElideRight
                            text: modelData[1]
                            color: panel.foreground
                            font.family: panel.monoFont
                            font.pixelSize: 13
                        }
                        Text {
                            x: parent.width - 30; anchors.verticalCenter: parent.verticalCenter
                            text: audioRoute.text().trim() === modelData[0] ? "✓" : "›"
                            color: "#87a9b0"
                            font.pixelSize: 18
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                audioAction.command = ["/home/user/.local/bin/gtelwifi-audio-control.sh", "select", modelData[0]]
                                audioAction.startDetached()
                            }
                        }
                    }
                }
            }
        }
        Text {
            x: 20; y: 304; width: 340
            text: audioError.text().trim()
            visible: text !== ""
            color: "#c38b7b"
            font.pixelSize: 10
            elide: Text.ElideRight
        }
    }

    Rectangle {
        x: panel.width - 230; y: 5; width: 38; height: 30
        radius: 6
        color: "#55161416"
        readonly property bool radioOn: bluetoothState.text().trim() === "on"
        Text {
            anchors.centerIn: parent
            text: parent.radioOn ? "\ue1a7" : "\ue1a9"
            color: parent.radioOn ? "#87a9b0" : "#c38b7b"
            font.family: materialIcons.name; font.pixelSize: 23
        }
        MouseArea {
            x: -3; y: -5; width: 44; height: 40
            onClicked: panel.openConnections("bluetooth")
        }
    }

    Rectangle {
        x: panel.width - 186; y: 5; width: 38; height: 30
        radius: 6
        color: "#55161416"
        Text {
            anchors.centerIn: parent
            text: wifi.text().trim() === "up" ? "\ue63e" : "\ue648"
            color: wifi.text().trim() === "up" ? "#87a9b0" : "#c38b7b"
            font.family: materialIcons.name; font.pixelSize: 23
        }
        MouseArea { x: -3; y: -5; width: 44; height: 40; onClicked: panel.openConnections("wifi") }
    }

    PopupWindow {
        id: connectionsPopup
        anchor.window: panel
        anchor.rect.x: panel.width - 346
        anchor.rect.y: 40
        implicitWidth: 340
        implicitHeight: 380
        color: "#0c0b0c"
        // Keep the top bar receiving finger taps while this popup is open.
        grabFocus: false
        visible: panel.menuKind !== ""
        onVisibleChanged: if (!visible) panel.menuKind = ""

        Rectangle {
            anchors.fill: parent
            color: "#0c0b0c"
            border.color: "#584e51"
            border.width: 1
            radius: 10
        }

        Text {
            x: 18; y: 24; width: 35
            text: panel.menuKind === "wifi" ? "󰖩" : "󰂯"
            color: panel.foreground
            font.family: panel.monoFont
            font.pixelSize: 28
        }

        Text {
            x: 58; y: 18; width: 210
            text: panel.menuKind === "wifi" ? "Wi-Fi" : "Bluetooth"
            color: panel.foreground
            font.family: panel.monoFont
            font.bold: true
            font.pixelSize: 17
        }

        Text {
            x: 58; y: 43; width: 220
            text: panel.menuKind === "wifi"
                  ? (wifi.text().trim() === "up" ? "CONECTADO" : "SEM CONEXÃO")
                  : (bluetoothState.text().trim() === "on" ? "LIGADO"
                     : bluetoothState.text().trim() === "off" ? "DESLIGADO" : "INDISPONÍVEL")
            color: "#a5a0b6"
            font.family: panel.monoFont
            font.bold: true
            font.letterSpacing: 1.1
            font.pixelSize: 10
        }

        Rectangle {
            x: 282; y: 22; width: 42; height: 28
            radius: 14
            visible: panel.menuKind === "bluetooth"
            color: bluetoothState.text().trim() === "on" ? "#87a9b0" : "#584e51"
            Rectangle {
                x: bluetoothState.text().trim() === "on" ? 19 : 3
                y: 3; width: 22; height: 22; radius: 11
                color: panel.foreground
            }
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    bluetoothToggle.startDetached()
                    bluetoothClickRefresh.restart()
                    if (bluetoothState.text().trim() !== "on") bluetoothDelayedScan.restart()
                }
            }
        }

        Rectangle { x: 16; y: 76; width: 308; height: 1; color: "#584e51" }

        Text {
            x: 18; y: 96; width: 205
            text: panel.menuKind === "wifi" ? "REDES WI-FI" : "DISPOSITIVOS"
            color: "#cfd3cd"
            font.family: panel.monoFont
            font.bold: true
            font.letterSpacing: 1.1
            font.pixelSize: 11
        }

        Rectangle {
            x: 233; y: 87; width: 91; height: 34
            radius: 6
            color: "#15FAFCFB"
            border.color: "#66584e51"
            border.width: 1
            Text {
                anchors.centerIn: parent
                text: "󰑐  Buscar"
                color: panel.foreground
                font.family: panel.monoFont
                font.pixelSize: 12
            }
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    if (panel.menuKind === "wifi") wifiScan.startDetached()
                    else if (bluetoothState.text().trim() === "on") bluetoothScan.startDetached()
                }
            }
        }

        Timer {
            id: bluetoothDelayedScan
            interval: 2200
            repeat: false
            onTriggered: if (panel.menuKind === "bluetooth") bluetoothScan.startDetached()
        }

        Text {
            x: 18; y: 145; width: 300
            visible: connectionsList.contentHeight === 0
            text: panel.menuKind === "bluetooth" && bluetoothState.text().trim() === "unavailable"
                  ? "Controlador indisponível. Toque no botão para tentar recuperar."
                  : panel.menuKind === "bluetooth" && bluetoothState.text().trim() !== "on"
                  ? "Ligue o Bluetooth para buscar aparelhos."
                  : panel.menuKind === "bluetooth" && bluetoothScanStatus.text().trim() === "scanning"
                    ? "Buscando aparelhos próximos..."
                    : "Nenhum item encontrado. Toque em Buscar."
            color: "#cfd3cd"
            font.pixelSize: 12
            wrapMode: Text.WordWrap
        }

        Flickable {
            id: connectionsList
            x: 12; y: 136
            width: 316; height: panel.menuKind === "bluetooth" && bluetoothActionStatus.text().trim() ? 202 : 230
            contentWidth: width
            contentHeight: connectionRows.height
            clip: true

            Column {
                id: connectionRows
                width: connectionsList.width
                spacing: 7
                Repeater {
                    model: panel.menuKind === "wifi"
                           ? panel.parsedRows(wifiNetworks.text())
                           : panel.parsedRows(bluetoothDevices.text())
                    delegate: Rectangle {
                        required property var modelData
                        width: connectionRows.width
                        height: 55
                        radius: 8
                        color: panel.menuKind === "wifi" && modelData[0] === "yes"
                               ? "#2e3335" : "#1b191b"
                        border.color: panel.menuKind === "wifi" && modelData[0] === "yes"
                                      ? "#87a9b0" : "#40383b"
                        border.width: 1
                        Text {
                            x: 14; y: 8; width: parent.width - 45
                            elide: Text.ElideRight
                            text: panel.menuKind === "wifi" ? modelData[3] : (modelData[1] || modelData[0])
                            color: panel.foreground
                            font.family: panel.monoFont
                            font.pixelSize: 14
                        }
                        Text {
                            x: 14; y: 34; width: parent.width - 45
                            elide: Text.ElideRight
                            text: panel.menuKind === "wifi"
                                  ? ((modelData[0] === "yes" ? "Conectado · " : "") + modelData[1] + "% · " + (modelData[2] || "Aberta"))
                                  : modelData[0]
                            color: "#cfd3cd"
                            font.pixelSize: 11
                        }
                        Text {
                            x: parent.width - 29; y: 15
                            text: "›"
                            color: "#b59790"
                            font.pixelSize: 22
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (panel.menuKind === "wifi" && modelData[0] === "yes") {
                                    panel.menuKind = ""
                                    return
                                }
                                connectionAction.command = panel.menuKind === "wifi"
                                    ? ["/home/user/.local/bin/gtelwifi-connection-menu.sh", "wifi-connect", modelData[3]]
                                    : ["/home/user/.local/bin/gtelwifi-connection-menu.sh", "bt-connect", modelData[0]]
                                connectionAction.startDetached()
                                if (panel.menuKind === "wifi") panel.menuKind = ""
                            }
                        }
                    }
                }
            }
        }
        Text {
            x: 18; y: 348; width: 304
            visible: panel.menuKind === "bluetooth" && bluetoothActionStatus.text().trim() !== ""
            text: bluetoothActionStatus.text().trim()
            color: "#cfd3cd"; font.pixelSize: 11; elide: Text.ElideRight
        }
    }

    Rectangle {
        x: panel.width - 142; y: 5; width: 38; height: 30
        radius: 6
        color: "#66201c1e"
        Text {
            anchors.centerIn: parent
            text: ">_"
            color: panel.foreground
            font.family: panel.monoFont
            font.pixelSize: 12
        }
        MouseArea { x: -3; y: -5; width: 44; height: 40; onClicked: { borderRefresh.restart(); terminal.startDetached() } }
    }

    Rectangle {
        x: panel.width - 98; y: 5; width: 38; height: 30
        radius: 6
        color: "#66201c1e"
        Text {
            anchors.centerIn: parent
            text: "\ue312"; color: panel.foreground
            font.family: materialIcons.name; font.pixelSize: 23
        }
        MouseArea { x: -3; y: -5; width: 44; height: 40; onClicked: { borderRefresh.restart(); keyboard.startDetached() } }
    }

    FileView {
        id: energyState
        path: "/home/user/.cache/gtelwifi/power-state"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
    }
    readonly property var powerFlags: energyState.text().trim().split(" ")
    readonly property bool ecoActive: powerFlags[0] === "1" && Number(powerFlags[3]) <= 1000000
    property bool energyOpen: false
    Process { id: energyAction }
    Timer {
        interval: 600; repeat: true; running: panel.energyOpen
        onTriggered: energyState.reload()
    }
    PopupWindow {
        anchor.window: panel
        anchor.rect.x: panel.width - 346
        anchor.rect.y: 40
        implicitWidth: 340
        implicitHeight: 290
        color: "#0c0b0c"
        grabFocus: false
        visible: panel.energyOpen
        onVisibleChanged: if (!visible) panel.energyOpen = false
        Rectangle {
            anchors.fill: parent
            color: "#0c0b0c"; radius: 10
            border.color: panel.muted
        }
        Text {
            x: 18; y: 20
            text: "\ue1a4"; font.family: materialIcons.name
            font.pixelSize: 30; color: panel.foreground
        }
        Text {
            x: 58; y: 16
            text: "Bateria · " + batteryButton.charge + "%"
            color: panel.foreground; font.family: panel.monoFont
            font.bold: true; font.pixelSize: 17
        }
        Text {
            x: 58; y: 42
            text: batteryButton.charging ? "CARREGANDO" : batteryStatus.text().trim() === "Full" ? "CARGA COMPLETA" : "EM USO"
            color: "#a5a0b6"; font.family: panel.monoFont
            font.bold: true; font.pixelSize: 10; font.letterSpacing: 1.1
        }
        Repeater {
            model: 3
            delegate: Item {
                required property int index
                readonly property bool activeFlag: panel.powerFlags[index] === "1"
                x: 1; y: 69 + index * 71; width: 338; height: 71
                Rectangle { x: 16; width: 306; height: 1; color: "#302b30" }
                Text {
                    x: 17; y: 14
                    text: ["Economia de energia", "Apagar tela", "Suspensão automática"][index]
                    color: panel.foreground; font.family: panel.monoFont
                    font.pixelSize: 15; font.bold: true
                }
                Text {
                    x: 17; y: 39
                    text: panel.powerFlags.length < 4 ? "Aguardando estado…" :
                          !activeFlag ? "Desligado" :
                          index === 0 ? (panel.ecoActive ? "Ligado · CPU até 1 GHz" : "Aplicando limite da CPU…") :
                          index === 1 ? (panel.powerFlags[0] === "1" ? "Ligado · após 1 min" : "Ligado · após 3 min") :
                          "Ligado · após 5 min na bateria"
                    color: activeFlag ? "#a6cdd3" : "#b4aebd"
                    font.family: panel.monoFont; font.pixelSize: 12
                }
                Rectangle {
                    x: 281; y: 21; width: 42; height: 28; radius: 14
                    color: activeFlag ? "#87a9b0" : panel.muted
                    Rectangle {
                        x: activeFlag ? 19 : 3; y: 3
                        width: 22; height: 22; radius: 11; color: panel.foreground
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: panel.powerFlags.length === 4
                    onClicked: {
                        const action = activeFlag ? ["normal", "screen-off", "auto-off"][index]
                                                  : ["eco", "screen-on", "auto-on"][index]
                        energyAction.command = ["/home/user/.local/bin/gtelwifi-power", action]
                        energyAction.startDetached()
                    }
                }
            }
        }
    }

    Rectangle {
        id: batteryButton
        x: panel.width - 54; y: 5; width: 48; height: 30
        radius: 6
        color: panel.energyOpen ? "#66584e51" : "#55161416"
        readonly property int charge: Math.max(0, Math.min(100, Number(battery.text().trim()) || 0))
        readonly property bool charging: batteryStatus.text().trim() === "Charging"
        readonly property color indicator: charging ? "#8cdbb6" : charge <= 20 ? "#ff978d"
                                                   : panel.ecoActive ? "#a4d693" : "#f5f2f4"
        Rectangle {
            x: 43; y: 11; width: 3; height: 8; radius: 1.5
            color: batteryButton.indicator
        }
        Rectangle {
            x: 2; y: 5; width: 39; height: 20; radius: 5
            color: "#939099"
            Item {
                width: Math.round(parent.width * batteryButton.charge / 100)
                height: parent.height
                clip: true
                Rectangle {
                    width: 39; height: 20; radius: 5
                    color: batteryButton.indicator
                }
            }
            Row {
                anchors.centerIn: parent
                Text {
                    text: String(batteryButton.charge) + (batteryButton.charging ? "" : "%")
                    font.family: "DejaVu Sans"; font.bold: true
                    font.pixelSize: batteryButton.charge === 100 ? 11 : 12
                    color: "#151419"
                    height: 20; verticalAlignment: Text.AlignVCenter
                }
                Text {
                    visible: batteryButton.charging
                    text: ""
                    font.family: materialIcons.name; font.pixelSize: 14
                    color: "#151419"
                    height: 20; verticalAlignment: Text.AlignVCenter
                }
            }
        }
        MouseArea {
            x: -3; y: -5; width: 57; height: 40
            onClicked: {
                borderRefresh.restart()
                panel.menuKind = ""
                panel.calendarOpen = false
                panel.audioOpen = false
                launcher.opened = false
                energyState.reload()
                battery.reload()
                batteryStatus.reload()
                panel.energyOpen = !panel.energyOpen
            }
        }
    }
}
