import Quickshell
import Quickshell.Io
import QtQuick

FloatingWindow {
    id: window
    title: "Central de mídia"
    fullscreen: true
    implicitWidth: 1280
    implicitHeight: 800
    color: "#19151f"
    property string source: "radio"
    property var playback: ({state: "stopped", title: "Escolha o que ouvir", artist: "", cover: "", radioRunning: false, spotifyRunning: false})
    property var favoriteItems: []
    property var searchItems: []
    property bool searching: false
    property bool keyboardOpen: false
    property string radioQuery: ""
    property string spotifyLink: ""
    property string message: "Suas músicas, em um só lugar."
    property bool errorMessage: false
    property string pendingAction: ""
    property bool bluetoothOpen: false
    property var bluetooth: ({power: "unavailable", visible: false, devices: [], message: ""})
    property var queueItems: []
    property string queueError: ""
    property var environment: ({temperature: null, humidity: null, battery: null, charging: false})
    property var audio: ({volume: 0, output: "tablet", outputs: []})
    property bool audioOpen: false
    property int asciiFrame: 0
    readonly property var asciiFrames: ["..:|:..:||:..", ".:|||:..:|:..", ":||:.:|||:...", "||:..:|:.:||:", ":|:.:|||:..:|", ".:||:..:|||:."]
    property bool firstSnapshot: true
    readonly property bool busy: action.running
    readonly property bool powered: source === "radio" ? playback.radioRunning : playback.spotifyRunning
    readonly property bool playing: playback.state === "playing"
    readonly property var shownItems: searching ? searchItems : favoriteItems
    readonly property string helper: "/home/user/.local/bin/gtelwifi-media"

    function refresh() {
        if (!stateProcess.running && !busy) {
            stateProcess.command = [helper, "status", JSON.stringify({source: source})]
            stateProcess.running = true
        }
    }
    function dispatch(name, args) {
        if (busy) return
        const payload = args || {}
        payload.source = source
        pendingAction = name
        message = name === "search" ? "Buscando estações…" : "Só um instante…"
        errorMessage = false
        action.command = [helper, name, JSON.stringify(payload)]
        action.running = true
    }
    function loadFavorites() {
        if (!libraryProcess.running && !busy) libraryProcess.running = true
    }
    function selectSource(value) {
        if (source === "radio") radioQuery = search.text; else spotifyLink = search.text
        search.focus = false
        source = value
        search.text = value === "radio" ? radioQuery : spotifyLink
        searching = false
        keyboardOpen = false
        refresh()
        if (value === "spotify") refreshQueue()
        if (value === "radio") loadFavorites()
    }
    function submitSearch() {
        keyboardOpen = false
        if (source === "radio") dispatch("search", {query: search.text})
        else dispatch("play-link", {uri: search.text})
    }
    function safeCover(url) {
        return /^https?:\/\//.test(url || "") || /^file:\/\//.test(url || "") ? url : ""
    }

    function refreshBluetooth() {
        if (!bluetoothProcess.running && !busy) bluetoothProcess.running = true
    }
    Process {
        id: bluetoothProcess
        command: [window.helper, "bt-status"]
        stdout: StdioCollector {
            onStreamFinished: { try { const data = JSON.parse(text); if (data.ok) window.bluetooth = data.bluetooth } catch (e) { } }
        }
    }
    Timer { interval: 8000; running: window.visible && window.bluetoothOpen; repeat: true; onTriggered: window.refreshBluetooth() }
    function refreshQueue() {
        if (source === "spotify" && !queueProcess.running && !busy) queueProcess.running = true
    }
    Process {
        id: queueProcess
        command: [window.helper, "queue"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text)
                    window.queueError = data.ok ? "" : "Não foi possível atualizar a fila."
                    if (data.ok) window.queueItems = data.queue || []
                } catch (e) { window.queueError = "Não foi possível atualizar a fila." }
            }
        }
    }
    Process {
        id: environmentProcess
        command: [window.helper, "environment"]
        stdout: StdioCollector {
            onStreamFinished: { try { const data = JSON.parse(text); if (data.ok) window.environment = data } catch (e) { } }
        }
    }
    Timer { interval: 10000; running: window.visible && window.source === "spotify"; repeat: true; onTriggered: window.refreshQueue() }
    Timer { interval: 30000; running: window.visible; repeat: true; onTriggered: if (!environmentProcess.running) environmentProcess.running = true }
    function refreshAudio() {
        if (!audioProcess.running && !busy) audioProcess.running = true
    }
    Process {
        id: audioProcess
        command: [window.helper, "audio-status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { const data = JSON.parse(text); if (data.ok) window.audio = data } catch (e) { }
            }
        }
    }
    Timer { interval: 12000; running: window.visible; repeat: true; onTriggered: window.refreshAudio() }
    Timer { interval: 160; running: window.visible && window.playing; repeat: true; onTriggered: window.asciiFrame = (window.asciiFrame + 1) % window.asciiFrames.length }
    Process {
        id: stateProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text)
                    if (data.ok) {
                        window.playback = data
                        if (window.firstSnapshot) {
                            window.firstSnapshot = false
                            if (data.spotifyRunning && !data.radioRunning) {
                                window.selectSource("spotify")
                                updateAfterAction.restart()
                            }
                        }
                    }
                }
                catch (e) { }
            }
        }
    }
    Process {
        id: libraryProcess
        command: [window.helper, "favorites"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { const data = JSON.parse(text); if (data.ok) window.favoriteItems = data.items || [] }
                catch (e) { }
            }
        }
    }
    Process {
        id: action
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text)
                    if (data.ok && data.bluetooth) window.bluetooth = data.bluetooth
                    if (data.ok && data.queue) window.queueItems = data.queue
                    if (data.ok && data.outputs) window.audio = data
                    window.errorMessage = !data.ok
                    window.message = data.ok ? (data.message || "Pronto") : data.error
                    if (data.ok && window.pendingAction === "search") {
                        window.searchItems = data.items || []
                        window.searching = true
                        window.message = window.searchItems.length ? window.searchItems.length + " estações encontradas" : "Nenhuma estação encontrada. Tente outro nome."
                    }
                    if (data.ok && window.pendingAction === "favorite") {
                        window.favoriteItems = data.items || []
                        // Update search stars without changing station identity or order.
                        window.searchItems = window.searchItems.map(function(item) {
                            const copy = Object.assign({}, item)
                            copy.favorite = window.favoriteItems.some(function(f) { return f.path === item.path })
                            return copy
                        })
                    }
                } catch (e) {
                    window.errorMessage = true
                    window.message = "Não foi possível completar a operação. Tente novamente."
                }
            }
        }
        onExited: { bluetoothAfterAction.restart(); queueAfterAction.restart(); updateAfterAction.restart(); if (window.pendingAction !== "search") favoritesAfterAction.restart() }
    }
    Timer { interval: 2500; repeat: true; running: window.visible; onTriggered: window.refresh() }
    Timer { id: bluetoothAfterAction; interval: 600; onTriggered: { if (window.bluetoothOpen) window.refreshBluetooth(); window.refreshAudio() } }
    Timer { id: queueAfterAction; interval: 1200; onTriggered: window.refreshQueue() }
    Timer { id: updateAfterAction; interval: 600; onTriggered: window.refresh() }
    Timer { id: favoritesAfterAction; interval: 900; onTriggered: window.loadFavorites() }
    Component.onCompleted: { refresh(); loadFavorites(); refreshAudio(); environmentProcess.running = true; refreshBluetooth() }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: { if (window.keyboardOpen) window.keyboardOpen = false; else if (window.bluetoothOpen) window.bluetoothOpen = false; else if (window.audioOpen) window.audioOpen = false; else Qt.quit() }
        Rectangle { anchors.fill: parent; color: "#17151c" }
        CoverImage {
            anchors.fill: parent
            coverUrl: window.playback.cover || ""
            fillMode: Image.PreserveAspectCrop
            opacity: 0.36
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: "#d917151c" }
                GradientStop { position: 0.55; color: "#c917151c" }
                GradientStop { position: 1; color: "#f217151c" }
            }
        }
        // Static outlines add depth without a continuously rendering visualizer.
        Rectangle { x: -210; y: 160; width: 770; height: width; radius: width / 2; color: "transparent"; border.color: "#166e617e"; border.width: 1 }
        Rectangle { x: -140; y: 230; width: 630; height: width; radius: width / 2; color: "transparent"; border.color: "#166e617e"; border.width: 1 }

        Item {
            id: header
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 30 }
            height: 66
            Row {
                spacing: 13
                Rectangle {
                    width: 52; height: 52; radius: 19; color: "#dcc5f5"
                    Text { anchors.centerIn: parent; text: "♪"; color: "#30213f"; font.pixelSize: 32 }
                }
                Column {
                    spacing: 3
                    Text { text: "ESCUTA"; color: "#faf1ff"; font.pixelSize: 26; font.bold: true; font.letterSpacing: 5 }
                    Text { text: "SUA CENTRAL DE MÍDIA"; color: "#b6a7c3"; font.pixelSize: 10; font.letterSpacing: 2 }
                }
            }
            Rectangle {
                anchors.centerIn: parent
                width: 282; height: 58; radius: 29; color: "#d72d2736"
                Row {
                    anchors.centerIn: parent; spacing: 6
                    MediaButton { width: 132; height: 46; label: "◉  Rádio"; selected: window.source === "radio"; enabled: !window.busy; onClicked: window.selectSource("radio") }
                    MediaButton { width: 132; height: 46; label: "♫  Spotify"; selected: window.source === "spotify"; enabled: !window.busy; onClicked: window.selectSource("spotify") }
                }
            }
            Row {
                anchors.right: parent.right; spacing: 10
                MediaButton { width: 154; height: 52; label: window.busy ? "Aguarde…" : window.powered ? "Desligar" : "Ligar"; primary: !window.powered; enabled: !window.busy; onClicked: window.dispatch(window.powered ? "power-off" : "start") }
                MediaButton { width: 52; height: 52; label: "×"; textSize: 28; onClicked: Qt.quit() }
            }
        }
        Item {
            id: playerCard
            anchors { left: parent.left; right: browse.left; top: header.bottom; bottom: footer.top; leftMargin: 30; rightMargin: 30; topMargin: 8; bottomMargin: 14 }
            Rectangle {
                id: coverFrame
                anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 8 }
                width: 322; height: 322; radius: 30; color: "#5e4b65"
                rotation: -3
            }
            Rectangle {
                anchors.centerIn: coverFrame
                width: 322; height: 322; radius: 28; color: "#342c3e"
                CoverImage {
                    id: album
                    anchors { fill: parent; margins: 8 }
                    coverUrl: window.playback.cover || ""
                    fillMode: Image.PreserveAspectCrop
                }
                Text { anchors.centerIn: parent; visible: !album.source.toString() || album.status === Image.Error; text: window.source === "radio" ? "FM" : "♪"; font.pixelSize: 90; font.bold: true; color: "#dcc5f5" }
                Rectangle {
                    anchors { bottom: parent.bottom; right: parent.right; margins: 18 }
                    width: 94; height: 32; radius: 16; color: "#dcc5f5"
                    Text { anchors.centerIn: parent; text: window.source === "radio" ? "RÁDIO / LIVE" : "SPOTIFY"; color: "#30213f"; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1 }
                }
            }
            Column {
                anchors { top: coverFrame.bottom; topMargin: 25; left: parent.left; right: parent.right }
                spacing: 9
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
                    Rectangle { width: 6; height: 6; radius: 3; color: window.playing ? "#dcc5f5" : "#83758d"; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: window.playing ? "TOCANDO AGORA" : window.playback.state === "paused" ? "EM PAUSA" : "PRONTO PARA OUVIR"; color: "#dcc5f5"; font.pixelSize: 10; font.letterSpacing: 2 }
                }
                Text { text: window.playback.title || "Escolha o que ouvir"; width: parent.width; height: 47; font.pixelSize: 32; font.weight: Font.DemiBold; color: "#faf1ff"; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                Text { text: window.playback.artist || (window.source === "radio" ? "Cliamp · rádios online" : "Spotify Connect"); width: parent.width; color: "#bfb0ca"; font.pixelSize: 17; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter; spacing: 14; height: 82
                    MediaButton { anchors.verticalCenter: parent.verticalCenter; width: 66; height: 58; label: "|‹"; textSize: 29; enabled: window.powered && !window.busy; onClicked: window.dispatch("prev") }
                    MediaButton { anchors.verticalCenter: parent.verticalCenter; width: 120; height: 72; radius: 28; primary: true; label: window.playing ? "Ⅱ" : "▶"; textSize: 32; enabled: window.powered && !window.busy; onClicked: window.dispatch("toggle") }
                    MediaButton { anchors.verticalCenter: parent.verticalCenter; width: 66; height: 58; label: "›|"; textSize: 29; enabled: window.powered && !window.busy; onClicked: window.dispatch("next") }
                }
                Text { text: window.source === "radio" ? "Suas favoritas, uma frequência de cada vez." : "O som vem de lá. O controle fica aqui."; width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 12; color: "#9788a3" }
            }
        }
        Text {
            anchors { horizontalCenter: playerCard.horizontalCenter; bottom: playerCard.bottom; bottomMargin: 2 }
            text: window.playing ? window.asciiFrames[window.asciiFrame] : "..: PAUSA :.."
            font.family: "monospace"; font.pixelSize: 13; font.letterSpacing: 3
            color: "#b79acb"
        }
        Rectangle {
            id: browse
            anchors { top: header.bottom; right: parent.right; bottom: footer.top; topMargin: 8; rightMargin: 30; bottomMargin: 14 }
            width: 450; radius: 32; color: "#dd292330"; border.color: "#4b3e55"
            Item {
                anchors { fill: parent; margins: 24 }
                Text { id: browseTitle; text: window.source === "radio" ? "Encontre sua frequência." : "A seguir no Spotify"; color: "#faf1ff"; font.pixelSize: 23; font.weight: Font.DemiBold }
                Row {
                    id: searchRow
                    anchors { top: browseTitle.bottom; topMargin: 22 }
                    width: parent.width; height: 56; spacing: 8
                    Rectangle {
                        width: parent.width - 92; height: parent.height; radius: 20; color: "#211c28"
                        border.color: search.activeFocus ? "#dcc5f5" : "#51445d"
                        TextInput {
                            id: search
                            anchors { fill: parent; margins: 15 }
                            color: "#faf1ff"; font.pixelSize: 14
                            verticalAlignment: TextInput.AlignVCenter; clip: true; selectByMouse: true; maximumLength: 200
                            onAccepted: window.submitSearch()
                            onActiveFocusChanged: if (activeFocus) window.keyboardOpen = true
                        }
                        Text { anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 15 } text: window.source === "radio" ? "Nome, estilo ou país…" : "Link do Spotify…"; color: "#a395af"; visible: !search.text && !search.activeFocus; font.pixelSize: 14 }
                        MouseArea { anchors.fill: parent; visible: !search.activeFocus; onClicked: { search.forceActiveFocus(); window.keyboardOpen = true } }
                    }
                    MediaButton { width: 84; height: parent.height; label: window.source === "radio" ? "Buscar" : "Tocar"; textSize: 14; primary: true; enabled: !window.busy && search.text.trim().length >= 2; onClicked: window.submitSearch() }
                }
                Row {
                    id: sections
                    anchors { top: searchRow.bottom; topMargin: 22 }
                    height: 38; spacing: 12
                    MediaButton { width: 110; height: 38; label: "Favoritas"; textSize: 13; visible: window.source === "radio"; selected: !window.searching; enabled: !window.busy; onClicked: { window.searching = false; window.loadFavorites() } }
                    Text { text: window.source === "radio" ? (window.searching ? "RESULTADOS" : window.favoriteItems.length + " SALVAS") : "PRÓXIMAS  ·  " + window.queueItems.length; color: "#aa9ab7"; font.pixelSize: 10; font.letterSpacing: 2; height: parent.height; verticalAlignment: Text.AlignVCenter }
                }
                ListView {
                    id: stations
                    anchors { top: sections.bottom; topMargin: 16; bottom: parent.bottom; left: parent.left; right: parent.right }
                    visible: window.source === "radio"; clip: true; spacing: 10; model: window.shownItems
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        width: stations.width; height: 88; radius: 22
                        property bool current: modelData.path === window.playback.path
                        color: current ? "#554460" : "#352d3e"
                        border.color: current ? "#dcc5f5" : "transparent"
                        Text { anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 15 } text: (index + 1).toString().padStart(2, "0"); color: "#c4a8de"; font.pixelSize: 17 }
                        Column {
                            anchors { left: parent.left; right: star.left; verticalCenter: parent.verticalCenter; leftMargin: 50; rightMargin: 8 }
                            spacing: 6
                            Text { text: modelData.title || "Rádio"; color: "#faf1ff"; width: parent.width; font.pixelSize: 15; maximumLineCount: 2; wrapMode: Text.Wrap; elide: Text.ElideRight }
                            Text { text: current ? "TOCANDO AGORA" : modelData.genre || "Toque para ouvir"; color: current ? "#dcc5f5" : "#a99ab6"; width: parent.width; elide: Text.ElideRight; font.pixelSize: 10 }
                        }
                        MouseArea { anchors { left: parent.left; right: star.left; top: parent.top; bottom: parent.bottom } enabled: !window.busy; onClicked: { window.keyboardOpen = false; window.dispatch("station", {item: modelData}) } }
                        MediaButton { id: star; anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 10 } width: 48; height: 48; label: modelData.favorite ? "★" : "☆"; textSize: 23; selected: modelData.favorite; enabled: !window.busy; onClicked: window.dispatch("favorite", {item: modelData, query: search.text}) }
                    }
                    Text { anchors.centerIn: parent; width: parent.width - 24; visible: stations.count === 0; text: window.searching ? "Nenhuma estação encontrada." : "Seu próximo som está por aí.\nBusque uma rádio e salve na estrela."; color: "#bfb0ca"; font.pixelSize: 17; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; lineHeight: 1.5 }
                }
                ListView {
                    id: queueList
                    anchors { top: sections.bottom; topMargin: 16; left: parent.left; right: parent.right; bottom: parent.bottom }
                    visible: window.source === "spotify"; clip: true; spacing: 8; model: window.queueItems
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        width: queueList.width; height: 78; radius: 20
                        color: queueHit.pressed ? "#574365" : "#352d3e"
                        Text { anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 14 } text: (index + 1).toString().padStart(2, "0"); font.pixelSize: 15; color: "#c4a8de" }
                        Column {
                            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 48; rightMargin: 30 }
                            spacing: 5
                            Text { text: modelData.title; width: parent.width; font.pixelSize: 15; color: "#faf1ff"; elide: Text.ElideRight }
                            Text { text: modelData.artist; width: parent.width; font.pixelSize: 11; color: "#b6a4c4"; elide: Text.ElideRight }
                        }
                        Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 12 } text: "›"; font.pixelSize: 24; color: "#c4a8de" }
                        MouseArea { id: queueHit; anchors.fill: parent; enabled: !window.busy; onClicked: window.dispatch("queue-select", {uid: modelData.uid}) }
                    }
                    Text {
                        anchors.centerIn: parent; width: parent.width - 24
                        visible: queueList.count === 0
                        text: window.queueError || (queueProcess.running ? "Atualizando a fila…" : window.playback.spotifyRunning ? "A fila está vazia.\nEscolha uma playlist pelo Spotify." : "Ligue o Spotify e escolha\nTablet Spotify no celular.")
                        color: "#bfb0ca"; font.pixelSize: 17; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; lineHeight: 1.4
                    }
                }
                MediaButton {
                    anchors { right: parent.right; verticalCenter: sections.verticalCenter }
                    width: 88; height: 34; label: "Atualizar"; textSize: 11; visible: window.source === "spotify"; enabled: !queueProcess.running && !window.busy; onClicked: window.refreshQueue()
                }
            }
        }
        Item {
            id: footer
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 30; rightMargin: 30; bottomMargin: 22 }
            height: 48
            MediaButton { id: speaker; width: 188; height: 48; label: "Som  ·  " + window.audio.volume + "%  ▴"; selected: window.audioOpen; textSize: 14; onClicked: { window.audioOpen = !window.audioOpen; window.bluetoothOpen = false; if (window.audioOpen) window.refreshAudio() } }
            Text { anchors { left: speaker.right; right: telemetry.left; verticalCenter: parent.verticalCenter; leftMargin: 20; rightMargin: 18 } text: window.message; color: window.errorMessage ? "#ffb5b8" : "#aa9ab7"; font.pixelSize: 12; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
            Row {
                id: telemetry
                anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 9
                MediaButton {
                    width: 112; height: 48; label: "Bluetooth"; textSize: 12; selected: window.bluetoothOpen
                    onClicked: { window.bluetoothOpen = !window.bluetoothOpen; window.audioOpen = false; if (window.bluetoothOpen) window.refreshBluetooth() }
                }
                Repeater {
                    model: [
                        {label: "CLIMA", value: window.environment.temperature === null ? "—" : window.environment.temperature + "°C"},
                        {label: "UMIDADE", value: window.environment.humidity === null ? "—" : window.environment.humidity + "%"},
                        {label: window.environment.charging ? "CARREGANDO" : "BATERIA", value: window.environment.battery === null ? "—" : window.environment.battery + "%"}
                    ]
                    Rectangle {
                        required property var modelData
                        width: 112; height: 48; radius: 17; color: "#bf302637"
                        Column {
                            anchors.centerIn: parent; spacing: 3
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.label; color: "#ae9abc"; font.pixelSize: 8; font.letterSpacing: 1 }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.value; color: "#ead6f6"; font.pixelSize: 16; font.bold: true }
                        }
                    }
                }
            }
        }
        Rectangle {
            anchors { right: footer.right; bottom: footer.top; bottomMargin: 12 }
            width: 464; height: 494; radius: 28; color: "#fc292330"; border.color: "#80668f"; z: 9
            visible: window.bluetoothOpen
            Column {
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 22 }
                spacing: 14
                Row {
                    width: parent.width; spacing: 8
                    Column {
                        width: parent.width - 80; spacing: 4
                        Text { text: "Bluetooth"; color: "#faf1ff"; font.pixelSize: 24; font.bold: true }
                        Text { text: window.bluetooth.power === "on" ? "LIGADO" : window.bluetooth.power === "off" ? "DESLIGADO" : "INDISPONÍVEL"; color: "#bea3d0"; font.pixelSize: 10; font.letterSpacing: 2 }
                    }
                    MediaButton { width: 72; height: 36; label: "Fechar"; textSize: 12; onClicked: window.bluetoothOpen = false }
                }
                Row {
                    spacing: 8
                    MediaButton { width: 132; height: 46; label: window.bluetooth.power === "on" ? "Desligar" : "Ligar"; primary: window.bluetooth.power !== "on"; textSize: 14; enabled: !window.busy; onClicked: window.dispatch("bt-power", {enabled: window.bluetooth.power !== "on"}) }
                    MediaButton { width: 132; height: 46; label: window.busy && window.pendingAction === "bt-scan" ? "Buscando…" : "Buscar"; textSize: 14; enabled: !window.busy && window.bluetooth.power === "on"; onClicked: window.dispatch("bt-scan") }
                    MediaButton { width: 132; height: 46; label: window.bluetooth.visible ? "Visível · 2 min" : "Ficar visível"; selected: window.bluetooth.visible; textSize: 12; enabled: !window.busy && window.bluetooth.power === "on"; onClicked: window.dispatch("bt-visible", {enabled: !window.bluetooth.visible}) }
                }
                Text { text: "DISPOSITIVOS  ·  " + window.bluetooth.devices.length; color: "#b7a2c7"; font.pixelSize: 10; font.letterSpacing: 1 }
                ListView {
                    id: bluetoothList
                    width: parent.width; height: 244; clip: true; spacing: 8; model: window.bluetooth.devices
                    delegate: Rectangle {
                        required property var modelData
                        width: bluetoothList.width; height: 76; radius: 19; color: "#3a2e43"
                        Column {
                            anchors { left: parent.left; right: deviceAction.left; verticalCenter: parent.verticalCenter; leftMargin: 14; rightMargin: 9 }
                            spacing: 5
                            Text { text: modelData.name; width: parent.width; elide: Text.ElideRight; color: "#faf1ff"; font.pixelSize: 15 }
                            Text { text: modelData.connected ? "Conectado" : modelData.paired ? "Pareado" : "Disponível para parear"; color: "#b9a2cc"; font.pixelSize: 11 }
                        }
                        MediaButton {
                            id: deviceAction
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 9 }
                            width: 114; height: 44; textSize: 12; selected: modelData.connected
                            label: modelData.connected ? "Desconectar" : modelData.paired ? "Conectar" : "Parear"
                            enabled: !window.busy && window.bluetooth.power === "on"
                            onClicked: window.dispatch(modelData.connected ? "bt-disconnect" : "bt-connect", {address: modelData.address})
                        }
                    }
                    Text {
                        anchors.centerIn: parent; width: parent.width - 24; visible: bluetoothList.count === 0
                        text: window.bluetooth.power !== "on" ? "Ligue o Bluetooth para começar." : "Coloque o aparelho em modo de\npareamento e toque em Buscar."
                        horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; color: "#bdacc8"; font.pixelSize: 15; lineHeight: 1.4
                    }
                }
                Text {
                    width: parent.width; height: 44; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight; color: window.errorMessage ? "#ffb5b8" : "#b7a2c7"; font.pixelSize: 11
                    text: window.busy && window.pendingAction.startsWith("bt-") ? (window.pendingAction === "bt-scan" ? "Buscando aparelhos próximos…" : "Aguarde a operação Bluetooth…") : window.pendingAction.startsWith("bt-") ? window.message : "Para ouvir na caixa conectada, selecione-a no menu Som. Um novo pareamento pode abrir o terminal para confirmação."
                }
            }
        }
        Rectangle {
            anchors { left: footer.left; bottom: footer.top; bottomMargin: 12 }
            width: 440; height: 200 + outputsColumn.height; radius: 28; z: 9
            color: "#fc292330"; border.color: "#80668f"; visible: window.audioOpen
            Column {
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 22 } spacing: 15
                Row {
                    spacing: 12
                    Text { text: "Seu som"; width: 280; font.pixelSize: 23; font.bold: true; color: "#faf1ff" }
                    MediaButton { width: 66; height: 32; label: "Fechar"; textSize: 11; onClicked: window.audioOpen = false }
                }
                Row {
                    spacing: 12
                    MediaButton { width: 60; height: 48; label: "−"; textSize: 25; enabled: !window.busy; onClicked: window.dispatch("volume", {value: Math.max(0, window.audio.volume - 5)}) }
                    Rectangle {
                        width: 240; height: 48; color: "transparent"
                        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 7; radius: 4; color: "#51405e" }
                        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width * window.audio.volume / 100; height: 7; radius: 4; color: "#dcc5f5" }
                        Rectangle { x: (parent.width - width) * window.audio.volume / 100; anchors.verticalCenter: parent.verticalCenter; width: 19; height: 24; radius: 8; color: "#f5e6ff" }
                        MouseArea {
                            anchors.fill: parent; enabled: !window.busy
                            onReleased: function(mouse) { window.dispatch("volume", {value: Math.round(Math.max(0, Math.min(100, mouse.x / width * 100)))}) }
                        }
                    }
                    MediaButton { width: 60; height: 48; label: "+"; textSize: 25; enabled: !window.busy; onClicked: window.dispatch("volume", {value: Math.min(100, window.audio.volume + 5)}) }
                }
                Text { text: "SAÍDA DE ÁUDIO  ·  " + window.audio.volume + "%"; color: "#b7a2c7"; font.pixelSize: 11; font.letterSpacing: 1 }
                Column {
                    id: outputsColumn; width: parent.width; spacing: 8
                    Repeater {
                        model: window.audio.outputs
                        MediaButton {
                            required property var modelData
                            width: outputsColumn.width; height: 48; textSize: 14
                            label: (window.audio.output === modelData.id ? "●  " : "○  ") + modelData.label
                            selected: window.audio.output === modelData.id; enabled: !window.busy
                            onClicked: window.dispatch("output", {output: modelData.id})
                        }
                    }
                }
                Text { text: window.busy ? "Ajustando o áudio…" : "Caixas Bluetooth conectadas aparecem aqui."; font.pixelSize: 11; color: "#a395af" }
            }
        }
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 20 }
            height: 286; radius: 28; color: "#fc292330"; border.color: "#b79acb"; visible: window.keyboardOpen; z: 10
            VirtualKeyboard { anchors { fill: parent; margins: 20; topMargin: 24 } target: search; onSubmit: window.submitSearch() }
            MediaButton { anchors { top: parent.top; right: parent.right; margins: 7 } width: 78; height: 32; label: "Ocultar"; textSize: 12; onClicked: window.keyboardOpen = false }
        }
    }
}
