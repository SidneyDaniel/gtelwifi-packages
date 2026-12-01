import QtQuick
Rectangle {
    id: button
    property string label: ""
    property bool bluetoothIcon: false
    property bool primary: false
    property bool selected: false
    property int textSize: 17
    signal clicked()
    implicitWidth: 140
    implicitHeight: 54
    radius: Math.min(22, height / 2)
    opacity: enabled ? 1 : 0.4
    color: hit.pressed ? "#685376" : primary ? "#dcc5f5" : selected ? "#594569" : "#393040"
    border.color: selected ? "#dcc5f5" : "#54445f"
    Text {
        anchors.centerIn: parent
        visible: !button.bluetoothIcon
        text: button.label
        font.pixelSize: button.textSize
        font.family: "DejaVu Sans"
        font.weight: Font.Medium
        color: button.primary ? "#20271b" : "#f5edf7"
    }
    Canvas {
        anchors.centerIn: parent
        width: 24; height: 24; visible: button.bluetoothIcon
        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            ctx.strokeStyle = "#ead6f6"
            ctx.lineWidth = 2
            ctx.lineCap = "round"
            ctx.lineJoin = "round"
            ctx.beginPath()
            ctx.moveTo(7, 7)
            ctx.lineTo(17, 17)
            ctx.lineTo(12, 22)
            ctx.lineTo(12, 2)
            ctx.lineTo(17, 7)
            ctx.lineTo(7, 17)
            ctx.stroke()
        }
    }
    MouseArea { id: hit; anchors.fill: parent; onClicked: button.clicked() }
}
