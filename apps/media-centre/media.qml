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
        onExited: { updateAfterAction.restart(); if (window.pendingAction !== "search") favoritesAfterAction.restart() }
    }
    Timer { interval: 2500; repeat: true; running: window.visible; onTriggered: window.refresh() }
    Timer { id: updateAfterAction; interval: 600; onTriggered: window.refresh() }
    Timer { id: favoritesAfterAction; interval: 900; onTriggered: window.loadFavorites() }
    Component.onCompleted: { refresh(); loadFavorites() }

    Item {
        anchors.fill: parent
        focus: true
        Rectangle { anchors.fill: parent; color: "#19151f" }
        Keys.onEscapePressed: { if (window.keyboardOpen) window.keyboardOpen = false; else Qt.quit() }
        Image {
            anchors.fill: parent
            source: window.safeCover(window.playback.cover)
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(96, 96)
            smooth: true
            asynchronous: true
            opacity: 0.72
            cache: true
        }
        Rectangle { anchors.fill: parent; color: "#7019151f" }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: "#3019151f" }
                GradientStop { position: 1; color: "#b019151f" }
            }
        }
        Rectangle {
            id: rail
            width: 164
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 20 }
            color: "#d9231e2b"
            radius: 26
            border.color: "#514257"
            Column {
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 14 }
                spacing: 14
                Text { text: "OUVIR"; color: "#d4edaa"; font.pixelSize: 21; font.bold: true; height: 70; verticalAlignment: Text.AlignVCenter; anchors.horizontalCenter: parent.horizontalCenter }
                MediaButton { width: parent.width; height: 82; label: "Rádio"; selected: window.source === "radio"; enabled: !window.busy; onClicked: window.selectSource("radio") }
                MediaButton { width: parent.width; height: 82; label: "Spotify"; selected: window.source === "spotify"; enabled: !window.busy; onClicked: window.selectSource("spotify") }
            }
            Column {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 14 }
                spacing: 12
                MediaButton { width: parent.width; height: 68; label: "Alto-falante"; textSize: 13; enabled: !window.busy; onClicked: window.dispatch("speaker") }
                MediaButton { width: parent.width; label: "Fechar"; onClicked: Qt.quit() }
            }
        }
        Item {
            id: content
            anchors { left: rail.right; right: parent.right; top: parent.top; bottom: parent.bottom; leftMargin: 28; rightMargin: 28; topMargin: 32; bottomMargin: 24 }
            Row {
                id: header
                width: parent.width
                height: 78
                Column {
                    width: parent.width - 190
                    spacing: 7
                    Text { text: "CENTRAL DE MÍDIA"; font.pixelSize: 13; font.letterSpacing: 3; color: "#c2b3ca" }
                    Text { text: window.source === "radio" ? "O mundo na sua frequência." : "Sua trilha, seu momento."; color: "#fff5ff"; font.pixelSize: 27; font.weight: Font.Medium }
                }
                MediaButton {
                    width: 184
                    height: 56
                    label: window.busy ? "Aguarde…" : window.powered ? "Desligar" : "Ligar " + (window.source === "radio" ? "rádio" : "Spotify")
                    primary: !window.powered
                    enabled: !window.busy
                    onClicked: window.dispatch(window.powered ? "power-off" : "start")
                }
            }
            Rectangle {
                id: playerCard
                anchors { top: header.bottom; left: parent.left; bottom: statusBar.top; bottomMargin: 18 }
                width: Math.min(400, parent.width * 0.40)
                radius: 26
                color: "#c82a2331"
                border.color: "#695575"
                Column {
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 22 }
                    spacing: 10
                    Rectangle {
                        width: Math.min(parent.width, 230)
                        height: width
                        anchors.horizontalCenter: parent.horizontalCenter
                        radius: 24
                        color: "#403147"
                        Image {
                            id: album
                            anchors.fill: parent
                            anchors.margins: 7
                            source: window.safeCover(window.playback.cover)
                            sourceSize: Qt.size(340,340)
                            asynchronous: true
                            fillMode: Image.PreserveAspectCrop
                            cache: true
                        }
                        Text { anchors.centerIn: parent; text: window.source === "radio" ? "FM" : "♪"; font.pixelSize: 76; color: "#d4edaa"; visible: !album.source.toString() || album.status === Image.Error }
                        Rectangle { width: 72; height: 28; radius: 14; anchors { bottom: parent.bottom; right: parent.right; margins: 15 } color: "#d4edaa"; visible: window.playing && window.source === "radio"; Text { anchors.centerIn: parent; text: "AO VIVO"; font.pixelSize: 10; color: "#1b2814"; font.bold: true } }
                    }
                    Text { text: window.playback.title || "Escolha o que ouvir"; width: parent.width; height: 56; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; color: "#fff5ff"; font.pixelSize: 24; font.weight: Font.Medium }
                    Text { text: window.playback.artist || (window.source === "radio" ? "Cliamp · rádios online" : "Spotify Connect"); width: parent.width; elide: Text.ElideRight; color: "#c8b9d0"; font.pixelSize: 15 }
                    Text { text: window.playing ? "REPRODUZINDO" : window.playback.state === "paused" ? "PAUSADO" : "PRONTO PARA OUVIR"; color: window.playing ? "#d4edaa" : "#b7a6bf"; font.pixelSize: 11; font.letterSpacing: 1.5; height: 18 }
                    Row {
                        spacing: 10
                        anchors.horizontalCenter: parent.horizontalCenter
                        MediaButton { width: 70; height: 65; label: "|‹"; textSize: 30; enabled: window.powered && !window.busy; onClicked: window.dispatch("prev") }
                        MediaButton { width: 104; height: 65; label: window.playing ? "Ⅱ" : "▶"; textSize: 30; primary: true; enabled: window.powered && !window.busy; onClicked: window.dispatch("toggle") }
                        MediaButton { width: 70; height: 65; label: "›|"; textSize: 30; enabled: window.powered && !window.busy; onClicked: window.dispatch("next") }
                    }
                    Text { text: window.source === "radio" ? "Anterior e próxima percorrem seus favoritos." : "Conecte pelo Spotify ou abra um link ao lado."; width: parent.width; color: "#a998b3"; font.pixelSize: 12; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter }
                }
            }
            Item {
                id: browse
                anchors { left: playerCard.right; top: header.bottom; right: parent.right; bottom: statusBar.top; leftMargin: 24; bottomMargin: 18 }
                Row {
                    id: searchRow
                    width: parent.width
                    height: 58
                    spacing: 10
                    Rectangle {
                        width: parent.width - 112
                        height: parent.height
                        radius: 17
                        color: "#da312a3b"
                        border.color: search.activeFocus ? "#d4edaa" : "#695575"
                        TextInput {
                            id: search
                            anchors { fill: parent; margins: 15 }
                            color: "#fff5ff"
                            font.pixelSize: 16
                            verticalAlignment: TextInput.AlignVCenter
                            clip: true
                            selectByMouse: true
                            maximumLength: 200
                            onAccepted: window.submitSearch()
                            onActiveFocusChanged: if (activeFocus) window.keyboardOpen = true
                        }
                        Text { anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 15 } text: window.source === "radio" ? "Buscar nome, estilo ou país…" : "Link ou URI do Spotify…"; color: "#a998b3"; visible: !search.text && !search.activeFocus; font.pixelSize: 15 }
                        MouseArea { anchors.fill: parent; visible: !search.activeFocus; onClicked: { search.forceActiveFocus(); window.keyboardOpen = true } }
                    }
                    MediaButton { width: 102; height: parent.height; label: window.source === "radio" ? "Buscar" : "Tocar"; primary: true; enabled: !window.busy && search.text.trim().length >= 2; onClicked: window.submitSearch() }
                }
                Row {
                    id: sections
                    anchors { top: searchRow.bottom; topMargin: 18; left: parent.left }
                    height: 42
                    spacing: 10
                    MediaButton { width: 138; height: 42; label: "Favoritas"; visible: window.source === "radio"; selected: !window.searching; enabled: !window.busy; onClicked: { window.searching = false; window.loadFavorites() } }
                    Text { text: window.source === "radio" ? (window.searching ? "RESULTADOS" : window.favoriteItems.length + " ESTAÇÕES SALVAS") : "SPOTIFY CONNECT"; color: "#c2b3ca"; font.pixelSize: 12; font.letterSpacing: 1; height: parent.height; verticalAlignment: Text.AlignVCenter }
                }
                ListView {
                    id: stations
                    anchors { top: sections.bottom; topMargin: 12; bottom: parent.bottom; left: parent.left; right: parent.right }
                    visible: window.source === "radio"
                    clip: true
                    spacing: 10
                    model: window.shownItems
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        width: stations.width
                        height: 84
                        radius: 18
                        property bool current: modelData.path === window.playback.path
                        color: current ? "#c54b4053" : "#b82e2736"
                        border.color: current ? "#d4edaa" : "#57475f"
                        Text { anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 18 } text: (index + 1).toString().padStart(2, "0"); color: "#c7dca6"; font.pixelSize: 16 }
                        Column {
                            anchors { left: parent.left; right: star.left; verticalCenter: parent.verticalCenter; leftMargin: 62; rightMargin: 12 }
                            spacing: 5
                            Text { text: modelData.title || "Rádio"; color: "#fff5ff"; width: parent.width; font.pixelSize: 16; maximumLineCount: 2; wrapMode: Text.Wrap; elide: Text.ElideRight }
                            Text { text: current ? "TOCANDO AGORA" : modelData.genre || (window.searching ? "Toque para ouvir · estrela para salvar" : "Toque para ouvir"); color: current ? "#d4edaa" : "#b9a7c2"; width: parent.width; elide: Text.ElideRight; font.pixelSize: 11 }
                        }
                        MouseArea { anchors { left: parent.left; right: star.left; top: parent.top; bottom: parent.bottom } enabled: !window.busy; onClicked: { window.keyboardOpen = false; window.dispatch("station", {item: modelData}) } }
                        MediaButton { id: star; anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 12 } width: 56; height: 56; label: modelData.favorite ? "★" : "☆"; textSize: 26; selected: modelData.favorite; enabled: !window.busy; onClicked: window.dispatch("favorite", {item: modelData, query: search.text}) }
                    }
                    Text { anchors.centerIn: parent; width: parent.width - 32; visible: stations.count === 0; text: window.searching ? "Nenhuma estação encontrada." : "Suas favoritas do Cliamp aparecem aqui.\nBusque uma rádio e toque na estrela para salvar."; color: "#c2b3ca"; font.pixelSize: 18; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; lineHeight: 1.5 }
                }
                Rectangle {
                    anchors { top: sections.bottom; topMargin: 12; left: parent.left; right: parent.right; bottom: parent.bottom }
                    visible: window.source === "spotify"
                    radius: 24
                    color: "#b82e2736"
                    border.color: "#57475f"
                    Column {
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 26 }
                        spacing: 24
                        Text { text: "Deixe a música tomar conta."; color: "#d4edaa"; font.pixelSize: 26; wrapMode: Text.Wrap; width: parent.width }
                        Text { text: "1   Ligue o Spotify pelo botão acima.\n\n2   No celular ou computador, escolha\n     Tablet Spotify em Conectar a um dispositivo.\n\n3   Controle a reprodução por aqui."; color: "#eee2f3"; width: parent.width; wrapMode: Text.Wrap; font.pixelSize: 18; lineHeight: 1.25 }
                        Text { text: "Você também pode colar um link de faixa, álbum ou playlist no campo acima e tocar em Tocar. A capa aparece ao fundo quando o Spotify envia os metadados."; width: parent.width; wrapMode: Text.Wrap; color: "#b9a7c2"; font.pixelSize: 14; lineHeight: 1.4 }
                    }
                }
            }
            Rectangle {
                id: statusBar
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: 54
                radius: 15
                color: window.errorMessage ? "#773e4355" : "#802d2635"
                Text { anchors { fill: parent; margins: 13 } text: window.message; color: window.errorMessage ? "#ffcecb" : "#d0bfd9"; font.pixelSize: 14; wrapMode: Text.Wrap; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; maximumLineCount: 2 }
            }
        }
        Rectangle {
            anchors { left: rail.right; right: parent.right; bottom: parent.bottom; leftMargin: 24; rightMargin: 24; bottomMargin: 12 }
            height: 286
            radius: 24
            color: "#fa29212f"
            border.color: "#9b80ac"
            visible: window.keyboardOpen
            z: 10
            VirtualKeyboard { anchors { fill: parent; margins: 20; topMargin: 24 } target: search; onSubmit: window.submitSearch() }
            MediaButton { anchors { top: parent.top; right: parent.right; margins: 7 } width: 78; height: 32; label: "Ocultar"; textSize: 12; onClicked: window.keyboardOpen = false }
        }
    }
}
