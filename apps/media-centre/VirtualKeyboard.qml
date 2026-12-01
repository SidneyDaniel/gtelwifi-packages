import QtQuick

Item {
    id: keyboard
    property var target
    property bool shifted: false
    property bool symbols: false
    property color foreground: "#FAFCFB"
    property color keyColor: "#342e36"
    property color borderColor: "#65565f"
    signal submit()

    readonly property var rows: symbols
        ? ["1234567890", "!@#$%^&*()", "-_=+[]{};:", "'\",.<>/?\\|"]
        : ["1234567890", "qwertyuiop", "asdfghjkl", "zxcvbnm"]

    function insertKey(key) {
        if (!target) return
        target.insert(target.cursorPosition, shifted && !symbols ? key.toUpperCase() : key)
        target.forceActiveFocus()
    }

    Column {
        anchors.centerIn: parent
        spacing: 5
        Repeater {
            model: keyboard.rows
            delegate: Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 4
                required property string modelData
                Repeater {
                    model: parent.modelData.split("")
                    delegate: Rectangle {
                        required property string modelData
                        width: Math.min(46, (keyboard.width - 42) / 10)
                        height: 40
                        radius: 9
                        color: keyboard.keyColor
                        border.color: keyboard.borderColor
                        Text {
                            anchors.centerIn: parent
                            text: keyboard.shifted && !keyboard.symbols ? modelData.toUpperCase() : modelData
                            color: keyboard.foreground
                            font.pixelSize: 16
                        }
                        MouseArea { anchors.fill: parent; onClicked: keyboard.insertKey(modelData) }
                    }
                }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 5
            Repeater {
                model: ["⇧", "?123", "Espaço", "⌫", "OK"]
                delegate: Rectangle {
                    required property string modelData
                    width: modelData === "Espaço" ? 140 : 73
                    height: 42
                    radius: 9
                    color: modelData === "OK" ? "#31515a" : ((modelData === "⇧" && keyboard.shifted) || (modelData === "?123" && keyboard.symbols)) ? "#66504d" : keyboard.keyColor
                    border.color: keyboard.borderColor
                    Text {
                        anchors.centerIn: parent
                        text: modelData === "?123" && keyboard.symbols ? "ABC" : modelData === "OK" ? "Abrir" : modelData
                        color: keyboard.foreground
                        font.pixelSize: 14
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (modelData === "⇧") keyboard.shifted = !keyboard.shifted
                            else if (modelData === "?123") keyboard.symbols = !keyboard.symbols
                            else if (modelData === "Espaço") keyboard.insertKey(" ")
                            else if (modelData === "⌫" && keyboard.target && keyboard.target.cursorPosition > 0)
                                keyboard.target.remove(keyboard.target.cursorPosition - 1, keyboard.target.cursorPosition)
                            else if (modelData === "OK") keyboard.submit()
                        }
                    }
                }
            }
        }
    }
}
