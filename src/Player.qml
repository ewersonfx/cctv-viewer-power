import QtQml 2.12
import QtQuick 2.12
import QtMultimedia 5.12
import CCTV_Viewer.Multimedia 1.0

FocusScope {
    id: root

    property string color: "black"

    property var avOptions: ({})
    
    // Split stream properties
    property int cropSourceWidth: 0
    property int cropSourceHeight: 0
    property var cropRect: ({"x": 0, "y": 0, "width": 0, "height": 0})

    property alias loops: qmlAvPlayer.loops
    property alias source: qmlAvPlayer.source
    property alias muted: qmlAvPlayer.muted
    property alias volume: qmlAvPlayer.volume
    readonly property alias hasAudio: qmlAvPlayer.hasAudio

    onVisibleChanged: {
        if (visible) {
            if (!timer.running) {
                timer.start();
            }
        } else {
            timer.stop();
            qmlAvPlayer.autoPlay = false;
            qmlAvPlayer.stop();
        }
    }
    Component.onCompleted: {
        if (visible) {
            timer.start();
        }
    }

    Timer {
        id: timer

        interval: 50

        onTriggered: {
            if (root.visible) {
                qmlAvPlayer.autoPlay = true;
            }
        }
    }

    Rectangle {
        color: root.color
        border.color: "#101010"
        anchors.fill: parent

        // Crop container - clips the video output based on cropRect
        Rectangle {
            id: cropContainer
            
            clip: (cropRect.width > 0 && cropRect.height > 0)
            anchors.fill: parent
            color: root.color
            
            // Use actual video resolution from QmlAVPlayer, fallback to provided cropSourceWidth/Height
            readonly property real sourceWidth: (cropSourceWidth > 0) ? cropSourceWidth : qmlAvPlayer.videoWidth
            readonly property real sourceHeight: (cropSourceHeight > 0) ? cropSourceHeight : qmlAvPlayer.videoHeight
            
            // Scale factor from source media to display
            readonly property real scaleX: (sourceWidth > 0) ? parent.width / sourceWidth : 1.0
            readonly property real scaleY: (sourceHeight > 0) ? parent.height / sourceHeight : 1.0

            VideoOutput {
                id: videoOutput

                source: qmlAvPlayer
                
                // Position and size based on crop rectangle
                x: (cropRect.width > 0) ? -cropRect.x * sourceWidth * cropContainer.scaleX : 0
                y: (cropRect.height > 0) ? -cropRect.y * sourceHeight * cropContainer.scaleY : 0
                width: (cropRect.width > 0) ? sourceWidth * cropContainer.scaleX : parent.width
                height: (cropRect.height > 0) ? sourceHeight * cropContainer.scaleY : parent.height
            }
        }

//        Rectangle {
//            id: shutter

//            color: root.color
//            visible: qmlAvPlayer.status !== MediaPlayer.Buffering && qmlAvPlayer.status !== MediaPlayer.Buffered
//            anchors.fill: parent
//        }

        Text {
            id: message

            color: "white"
            visible: qmlAvPlayer.status !== MediaPlayer.Buffered
            anchors.centerIn: parent
        }

        QmlAVPlayer {
            id: qmlAvPlayer

            autoLoad: false

            avOptions: {
                var avOptions = root.avOptions;

                // BUG: Без этого кода значения по умолчанию не устанавливаются. Это не должно происходить в коде плеера!
                Object.assignDefault(avOptions, layoutsCollectionSettings.toJSValue("defaultAVFormatOptions"));

                return avOptions;
            }

            onStatusChanged: {
                switch (status) {
                case MediaPlayer.NoMedia:
                    message.text = qsTr("No media");
                    break;
                case MediaPlayer.Loading:
                    message.text = qsTr("Loading...");
                    break;
                case MediaPlayer.Loaded:
                    message.text = qsTr("Loaded");
                    break;
                case MediaPlayer.Buffering:
                    break;
                case MediaPlayer.Stalled:
                    message.text = qsTr("Stalled");
                    break;
                case MediaPlayer.Buffered:
                    break;
                case MediaPlayer.EndOfMedia:
                    message.text = qsTr("End of media");
                    break;
                case MediaPlayer.InvalidMedia:
                    message.text = qsTr("Error!");
                    break;
                case MediaPlayer.UnknownStatus:
                    break;
                }
            }

            onBufferProgressChanged: {
                message.text = qsTr("Buffering %1\%").arg(Math.round(bufferProgress * 100));
            }
        }
    }

    function play() { qmlAvPlayer.play(); }
//    function pause() { mediaPlayer.pause(); }
//    function seek(position) { mediaPlayer.seek(position); }
    function stop() { qmlAvPlayer.stop(); }
}
