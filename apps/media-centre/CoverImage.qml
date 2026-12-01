import QtQuick

Image {
    id: cover
    property string coverUrl: ""
    property bool useOriginal: false
    // Spotify's album-cover variant is 640px; fall back if unavailable.
    readonly property string largeUrl: coverUrl.replace(/^(https:\/\/i\.scdn\.co\/image\/)ab67616d00001e02/, "$1ab67616d0000b273")
    onCoverUrlChanged: useOriginal = false
    source: /^(https?:\/\/|file:\/\/)/.test(coverUrl) ? (useOriginal ? coverUrl : largeUrl) : ""
    onStatusChanged: if (status === Image.Error && !useOriginal && largeUrl !== coverUrl) useOriginal = true
    sourceSize: Qt.size(640, 640)
    asynchronous: true
    smooth: true
    cache: true
}
