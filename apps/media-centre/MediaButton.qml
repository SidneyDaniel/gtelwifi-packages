import QtQuick
Rectangle {
    id: button
    property string label: ""
    property bool primary: false
    property bool selected: false
    property int textSize: 17
    signal clicked()
    implicitWidth: 140
    implicitHeight: 54
    radius: 16
    opacity: enabled ? 1 : 0.4
    color: hit.pressed ? "#625568" : primary ? "#d4edaa" : selected ? "#53445d" : "#302a38"
    border.color: selected ? "#c3a9d5" : "#514557"
    Text {
        anchors.centerIn: parent
        text: button.label
        font.pixelSize: button.textSize
        font.family: "DejaVu Sans"
        font.weight: Font.Medium
        color: button.primary ? "#20271b" : "#f5edf7"
    }
    MouseArea { id: hit; anchors.fill: parent; onClicked: button.clicked() }
}
