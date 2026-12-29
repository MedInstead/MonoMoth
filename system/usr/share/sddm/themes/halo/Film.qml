import QtQuick
import QtMultimedia
VideoOutput {
    id: out
    fillMode: VideoOutput.PreserveAspectCrop
    MediaPlayer { source: Qt.resolvedUrl(config.video || "background.mp4"); loops: MediaPlayer.Infinite; videoOutput: out; onErrorOccurred: (e, s) => { console.warn("halo video:", s); out.visible = false } Component.onCompleted: play() }
}
