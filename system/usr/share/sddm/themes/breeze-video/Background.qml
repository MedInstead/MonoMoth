/*
    SPDX-FileCopyrightText: 2016 Boudhayan Gupta <bgupta@kde.org>

    SPDX-License-Identifier: LGPL-2.0-or-later
*/

import QtQuick
import QtMultimedia

FocusScope {
    id: sceneBackground

    property var sceneBackgroundType
    property alias sceneBackgroundColor: sceneColorBackground.color
    property alias sceneBackgroundImage: sceneImageBackground.source

    Rectangle {
        id: sceneColorBackground
        anchors.fill: parent
    }

    Image {
        id: sceneImageBackground
        anchors.fill: parent
        sourceSize.width: parent.width
        sourceSize.height: parent.height
        fillMode: Image.PreserveAspectCrop
        smooth: true
    }

    VideoOutput {
        id: sceneVideoOutput
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
        visible: sceneBackgroundType === "image"
    }

    MediaPlayer {
        id: sceneVideoPlayer
        source: config.backgroundVideo ? Qt.resolvedUrl(config.backgroundVideo) : Qt.resolvedUrl("background.mp4")
        loops: MediaPlayer.Infinite
        videoOutput: sceneVideoOutput
        onErrorOccurred: (error, errorString) => {
            console.warn("SDDM video background error:", errorString)
            sceneVideoOutput.visible = false
        }
        Component.onCompleted: {
            if (sceneBackgroundType === "image") {
                play()
            }
        }
    }

    states: [
        State {
            name: "imageBackground"
            when: sceneBackgroundType === "image"
            PropertyChanges {
                target: sceneColorBackground
                visible: false
            }
            PropertyChanges {
                target: sceneImageBackground
                visible: true
            }
        },
        State {
            name: "colorBackground"
            when: sceneBackgroundType !== "image"
            PropertyChanges {
                target: sceneColorBackground
                visible: true
            }
            PropertyChanges {
                target: sceneImageBackground
                visible: false
            }
            PropertyChanges {
                target: sceneVideoOutput
                visible: false
            }
        }
    ]
}
