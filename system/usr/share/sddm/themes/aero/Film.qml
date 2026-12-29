import QtQuick
import QtMultimedia
VideoOutput {
    id: out
    Look { id: look }
    fillMode: VideoOutput.PreserveAspectCrop
    MediaPlayer { source: Qt.resolvedUrl(String(look.still).replace(/\.jpg$/, ".mp4")); loops: MediaPlayer.Infinite; videoOutput: out; onErrorOccurred: (e, s) => { console.warn("aero video:", s); out.visible = false } Component.onCompleted: play() }
}
