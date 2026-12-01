import QtQuick
Rectangle {
    id: button
    property string label: ""
    property url iconSource: ""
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
        text: button.label
        font.pixelSize: button.textSize
        font.family: "DejaVu Sans"
        font.weight: Font.Medium
        color: button.primary ? "#20271b" : "#f5edf7"
    }
    Image { anchors.centerIn: parent; width: 24; height: 24; source: button.iconSource; visible: button.iconSource.toString() !== ""; sourceSize.width: 48; sourceSize.height: 48 }
    MouseArea { id: hit; anchors.fill: parent; onClicked: button.clicked() }
}
