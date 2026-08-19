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

    // External player reference for secondary (Parent Cell) viewports
    property var externalPlayer: null
    readonly property alias playerObject: qmlAvPlayer

    readonly property var activePlayer: externalPlayer ? externalPlayer : qmlAvPlayer

    property alias loops: qmlAvPlayer.loops
    property alias source: qmlAvPlayer.source
    property alias muted: qmlAvPlayer.muted
    property alias volume: qmlAvPlayer.volume
    readonly property bool hasAudio: activePlayer ? activePlayer.hasAudio : false

    // Track the previous external player so we can unregister our surface from it
    property var _previousExternalPlayer: null

    // When switching away from an external player (Parent Cell -> Url),
    // unregister our video surface from the old player so it stops receiving frames.
    onExternalPlayerChanged: {
        // Remove our surface from the previous external player
        if (_previousExternalPlayer && _previousExternalPlayer !== externalPlayer) {
            var surface = videoOutput.videoSurface;
            if (surface) {
                _previousExternalPlayer.removeVideoSurface(surface);
            }
        }
        _previousExternalPlayer = externalPlayer;

        // If switching to local player with no source, ensure it's cleanly stopped
        if (!externalPlayer) {
            if (qmlAvPlayer.source.toString() === "") {
                qmlAvPlayer.autoPlay = false;
                qmlAvPlayer.stop();
            }
        }
    }

    onVisibleChanged: {
        if (visible) {
            if (!externalPlayer && !timer.running) {
                timer.start();
            }
        } else {
            timer.stop();
            qmlAvPlayer.autoPlay = false;
            qmlAvPlayer.stop();
        }
    }
    Component.onCompleted: {
        if (visible && !externalPlayer) {
            timer.start();
        }
    }

    Timer {
        id: timer

        interval: 50

        onTriggered: {
            if (root.visible && !root.externalPlayer) {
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
            
            readonly property bool hasCrop: cropRect.width > 0 && cropRect.height > 0

            VideoOutput {
                id: videoOutput

                source: root.externalPlayer ? root.externalPlayer : qmlAvPlayer

                // Hide when no active media (prevents stale frames from showing)
                visible: root.activePlayer ? (root.activePlayer.status === MediaPlayer.Buffering || root.activePlayer.status === MediaPlayer.Buffered) : false
                
                // Position and size based on crop rectangle
                x: cropContainer.hasCrop ? -(cropRect.x / cropRect.width) * parent.width : 0
                y: cropContainer.hasCrop ? -(cropRect.y / cropRect.height) * parent.height : 0
                width: cropContainer.hasCrop ? parent.width / cropRect.width : parent.width
                height: cropContainer.hasCrop ? parent.height / cropRect.height : parent.height
            }
        }

//        Rectangle {
//            id: shutter

//            color: root.color
//            visible: activePlayer.status !== MediaPlayer.Buffering && activePlayer.status !== MediaPlayer.Buffered
//            anchors.fill: parent
//        }

        Text {
            id: message

            color: "white"
            visible: root.activePlayer ? root.activePlayer.status !== MediaPlayer.Buffered : false
            anchors.centerIn: parent
            text: {
                if (!root.activePlayer) return "";
                switch (root.activePlayer.status) {
                case MediaPlayer.NoMedia: return qsTr("No media");
                case MediaPlayer.Loading: return qsTr("Loading...");
                case MediaPlayer.Loaded: return qsTr("Loaded");
                case MediaPlayer.Buffering: return qsTr("Buffering %1%").arg(Math.round(root.activePlayer.bufferProgress * 100));
                case MediaPlayer.Stalled: return qsTr("Stalled");
                case MediaPlayer.Buffered: return "";
                case MediaPlayer.EndOfMedia: return qsTr("End of media");
                case MediaPlayer.InvalidMedia: return qsTr("Error!");
                default: return "";
                }
            }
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
        }
    }

    function play() { qmlAvPlayer.play(); }
//    function pause() { mediaPlayer.pause(); }
//    function seek(position) { mediaPlayer.seek(position); }
    function stop() { qmlAvPlayer.stop(); }
}
