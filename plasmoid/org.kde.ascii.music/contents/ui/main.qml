import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import Qt5Compat.GraphicalEffects

PlasmoidItem {
    id: plasmoid

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    component NeoSlider: Item {
        id: sl
        property real value: 0
        property bool enabled: true
        property color accentColor: "#ffb347"
        property color trackColor: "#3a2c1a"
        property color knobColor: "#ffe8c8"
        property color glowColor: "#22ffb347"
        property bool dragging: false
        property real dragValue: 0
        readonly property real shown: dragging ? dragValue : Math.max(0, Math.min(1, value))

        signal moved(real v)
        signal released(real v)

        implicitHeight: 22
        implicitWidth: 140
        opacity: enabled ? 1.0 : 0.35

        function ratioFromX(x) {
            var m = 8;
            return Math.max(0, Math.min(1, (x - m) / Math.max(1, width - 2 * m)));
        }
        function pixelFor(v) {
            return 8 + Math.max(0, Math.min(1, v)) * Math.max(1, width - 16);
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: sl.pixelFor(sl.shown) - width / 2
            width: 22; height: 22; radius: 11
            color: sl.glowColor
            visible: sl.enabled && (sl.dragging || mouse.containsMouse)
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: 8
            width: Math.max(1, parent.width - 16)
            height: 4.5; radius: 2.25
            color: sl.trackColor
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: 8
            width: Math.max(0, sl.pixelFor(sl.shown) - 8)
            height: 4.5; radius: 2.25
            color: sl.accentColor
            visible: width > 0.4
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: sl.pixelFor(sl.shown) - width / 2
            width: 10; height: 10; radius: 5
            color: sl.knobColor
            border.width: 1.5
            border.color: sl.accentColor
            visible: sl.enabled
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            anchors.topMargin: -6
            anchors.bottomMargin: -6
            enabled: sl.enabled
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: function(mouse) {
                sl.dragging = true;
                sl.dragValue = sl.ratioFromX(mouse.x);
                sl.moved(sl.dragValue);
            }
            onPositionChanged: function(mouse) {
                if (sl.dragging) {
                    sl.dragValue = sl.ratioFromX(mouse.x);
                    sl.moved(sl.dragValue);
                }
            }
            onReleased: function(mouse) {
                var v = sl.ratioFromX(mouse.x);
                sl.dragValue = v;
                sl.dragging = false;
                sl.released(v);
            }
            onCanceled: sl.dragging = false
        }
    }

    component IconButton: Item {
        id: btn
        property string iconSource: ""
        property bool active: false
        property bool big: false
        property bool enabled: true
        property int diameter: big ? 54 : 38
        property int iconSize: big ? 24 : 18
        property color accentColor: "#ffb347"
        property color iconColor: "#ffe8c8"
        property color bigIconColor: "#140d05"
        property color hoverBgColor: "#503214"
        property color borderIdleColor: "#5e4b33"
        property color borderActiveColor: "#ffb347"

        signal clicked()

        implicitWidth: diameter
        implicitHeight: diameter
        opacity: enabled ? 1.0 : 0.36

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: btn.big ? btn.accentColor : ((btn.active || mouse.containsMouse) ? btn.hoverBgColor : "transparent")
            border.width: 1
            border.color: btn.big ? btn.accentColor : ((btn.active || mouse.containsMouse) ? btn.borderActiveColor : btn.borderIdleColor)
            Behavior on color { ColorAnimation { duration: 120 } }
            Behavior on border.color { ColorAnimation { duration: 120 } }
        }
        Image {
            id: iconImg
            anchors.centerIn: parent
            width: btn.iconSize
            height: btn.iconSize
            source: btn.iconSource
            sourceSize: Qt.size(width * 2, height * 2)
            smooth: true
            visible: false
        }
        ColorOverlay {
            anchors.fill: iconImg
            source: iconImg
            color: btn.big ? btn.bigIconColor : (btn.active ? btn.accentColor : btn.iconColor)
            Behavior on color { ColorAnimation { duration: 160 } }
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            enabled: btn.enabled
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }

    fullRepresentation: Item {
        id: root

        implicitWidth: 560
        implicitHeight: 244
        Layout.minimumWidth: 480
        Layout.minimumHeight: 214
        Layout.preferredWidth: 560
        Layout.preferredHeight: 244

        // ----- state -----
        property var theme: ({
            "key": "amber", "bg": "#0f0b06", "dark": "#0c0905", "darker": "#080603",
            "light": "#14100a", "fg": "#ebd7b9", "bright": "#ffe8c8", "muted": "#967d5f",
            "accent": "#ffb347", "yellow": "#ffc864", "orange": "#ff9e64",
            "green": "#b4dc78", "red": "#ff645a", "selection": "#503214"
        })
        property bool connected: false
        property bool hasTrack: false
        property bool playing: false
        property string title: "ASCII Music"
        property string artist: "плеер не запущен"
        property string sourceName: ""
        property string coverUrl: ""
        property real duration: 0
        property real basePos: 0
        property real localPos: 0
        property double baseTs: 0
        property int volume: 80
        property bool shuffle: false
        property int repeat: 0
        property string lyricsKind: "empty"
        property string lyricCur: "Запусти ASCII Music — виджет подключится сам"
        property string lyricPrev: ""
        property string lyricNext: ""
        property string lyricPlain: ""
        property bool seekDragging: false
        property real seekDragVal: 0
        property bool volDragging: false
        property double lastPollOk: 0

        // animation values
        property real pulse: 0
        property real lyricFlash: 0
        property real metaOpacity: 1
        property real metaOffset: 0

        readonly property real progress: duration > 0 ? Math.max(0, Math.min(1, localPos / duration)) : 0
        readonly property bool coverReady: coverImg.status === Image.Ready && coverUrl.length > 0

        ParallelAnimation {
            id: metaIntro
            NumberAnimation { target: root; property: "metaOpacity"; from: 0; to: 1; duration: 280; easing.type: Easing.OutCubic }
            NumberAnimation { target: root; property: "metaOffset"; from: 7; to: 0; duration: 280; easing.type: Easing.OutCubic }
        }
        NumberAnimation {
            id: lyricFlashAnim
            target: root
            property: "lyricFlash"
            from: 1; to: 0; duration: 520; easing.type: Easing.OutCubic
        }
        SequentialAnimation {
            id: pulseAnim
            loops: Animation.Infinite
            running: root.playing
            NumberAnimation { target: root; property: "pulse"; from: 0; to: 1; duration: 900; easing.type: Easing.InOutSine }
            NumberAnimation { target: root; property: "pulse"; from: 1; to: 0; duration: 900; easing.type: Easing.InOutSine }
        }

        function col(hex, a) {
            if (!hex) return Qt.rgba(1, 1, 1, a === undefined ? 1 : a);
            var h = String(hex).replace("#", "");
            var r = parseInt(h.substring(0, 2), 16) / 255.0;
            var g = parseInt(h.substring(2, 4), 16) / 255.0;
            var b = parseInt(h.substring(4, 6), 16) / 255.0;
            return Qt.rgba(r, g, b, a === undefined ? 1 : a);
        }
        function fmt(sec) {
            sec = Math.max(0, Math.floor(Number(sec) || 0));
            if (sec >= 3600) {
                var h = Math.floor(sec / 3600);
                var m = Math.floor((sec % 3600) / 60);
                var s = sec % 60;
                return h + ":" + (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s;
            }
            var mm = Math.floor(sec / 60);
            var ss = sec % 60;
            return mm + ":" + (ss < 10 ? "0" : "") + ss;
        }
        function updatePollInterval() {
            pollTimer.interval = (connected && playing) ? 450 : 900;
        }

        function setDisconnected() {
            var wasConnected = connected;
            connected = false;
            hasTrack = false;
            playing = false;
            title = "ASCII Music";
            artist = "плеер не запущен";
            sourceName = "";
            coverUrl = "";
            duration = 0;
            basePos = 0;
            localPos = 0;
            lyricsKind = "empty";
            lyricCur = "Запусти ASCII Music — виджет подключится сам";
            lyricPrev = "";
            lyricNext = "";
            lyricPlain = "";
            seekDragging = false;
            volDragging = false;
            pulse = 0;
            updatePollInterval();
            if (wasConnected) metaIntro.restart();
        }

        function applyState(st) {
            if (!st || typeof st !== "object") return;
            var oldTitle = title;
            var oldCur = lyricCur;
            if (st.theme) theme = st.theme;
            connected = true;
            lastPollOk = Date.now() / 1000;
            hasTrack = !!st.has_track;
            playing = !!st.playing;
            if (hasTrack) {
                title = st.title || "—";
                artist = st.artist || "—";
            } else {
                title = "Ничего не играет";
                artist = "Выбери трек в ASCII Music";
            }
            var src = st.source || "";
            sourceName = src === "yandex" ? "ЯНДЕКС МУЗЫКА"
                       : src === "soundcloud" ? "SOUNDCLOUD"
                       : src === "local" ? "ЛОКАЛЬНЫЙ ФАЙЛ" : "";
            coverUrl = st.cover || "";
            duration = Number(st.duration || 0);
            if (!seekDragging) {
                basePos = Number(st.position || 0);
                localPos = basePos;
            }
            baseTs = Date.now() / 1000;
            if (!volDragging) {
                volume = Math.max(0, Math.min(100, parseInt(st.volume, 10) || 0));
            }
            shuffle = !!st.shuffle;
            repeat = Number(st.repeat || 0) % 3;
            lyricsKind = st.lyrics_kind || "empty";
            lyricCur = st.lyric_cur || "";
            lyricPrev = st.lyric_prev || "";
            lyricNext = st.lyric_next || "";
            lyricPlain = st.lyric_plain || "";
            if (lyricsKind === "empty" && !lyricCur) lyricCur = "Текст песни недоступен";
            if (lyricsKind === "plain" && !lyricCur) lyricCur = lyricPlain;
            if (title !== oldTitle) metaIntro.restart();
            if (lyricCur !== oldCur) lyricFlashAnim.restart();
            updatePollInterval();
        }

        function fetchState() {
            var xhr = new XMLHttpRequest();
            xhr.open("GET", "http://127.0.0.1:8765/state?t=" + Date.now(), true);
            xhr.onreadystatechange = function() {
                if (xhr.readyState === 4) {
                    if (xhr.status === 200) {
                        try {
                            applyState(JSON.parse(xhr.responseText));
                        } catch (e) {
                            setDisconnected();
                        }
                    } else {
                        setDisconnected();
                    }
                }
            };
            try { xhr.send(); } catch (e) { setDisconnected(); }
        }

        function send(path) {
            var xhr = new XMLHttpRequest();
            xhr.open("GET", "http://127.0.0.1:8765/" + path, true);
            xhr.onreadystatechange = function() {
                if (xhr.readyState === 4) pollSoon.restart();
            };
            try { xhr.send(); } catch (e) {}
        }

        Timer {
            id: pollTimer
            interval: 800
            repeat: true
            running: true
            triggeredOnStart: true
            onTriggered: root.fetchState()
        }
        Timer {
            id: pollSoon
            interval: 140
            repeat: false
            onTriggered: root.fetchState()
        }
        Timer {
            id: tickTimer
            interval: 33
            repeat: true
            running: true
            onTriggered: {
                if (root.connected && root.playing && root.duration > 0 && !root.seekDragging) {
                    var elapsed = Date.now() / 1000 - root.baseTs;
                    root.localPos = Math.min(root.duration, root.basePos + elapsed);
                } else if (!root.seekDragging) {
                    root.localPos = root.basePos;
                }
                if (root.connected && (Date.now() / 1000 - root.lastPollOk) > 3.2) {
                    root.setDisconnected();
                }
            }
        }

        // ----- card background -----
        Rectangle {
            id: card
            anchors.fill: parent
            anchors.margins: 4
            radius: 22
            border.width: 1.2
            border.color: root.col(root.theme.accent, root.connected ? 0.42 + 0.2 * root.pulse : 0.24)
            gradient: Gradient {
                GradientStop { position: 0.0; color: root.col(root.theme.dark, 0.97) }
                GradientStop { position: 0.55; color: root.col(root.theme.bg, 0.97) }
                GradientStop { position: 1.0; color: root.col(root.theme.darker, 0.99) }
            }
            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: 21
                color: "transparent"
                border.width: 1
                border.color: root.col(root.theme.bright, 0.05)
            }
        }

        // ----- horizontal content -----
        Item {
            id: content
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            anchors.topMargin: 14
            anchors.bottomMargin: 14

            // left: cover
            Item {
                id: coverBox
                width: 148
                height: 148
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                scale: root.playing ? 1.0 + 0.012 * root.pulse : 1.0

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width + 8
                    height: parent.height + 8
                    radius: 20
                    color: "transparent"
                    border.width: 5
                    border.color: root.col(root.theme.accent, 0.06 + (root.playing ? 0.14 + 0.10 * root.pulse : 0))
                }
                Rectangle {
                    anchors.fill: parent
                    radius: 16
                    border.width: 1.1
                    border.color: root.col(root.theme.accent, root.playing ? 0.7 : 0.35)
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: root.col(root.theme.selection, 0.9) }
                        GradientStop { position: 1.0; color: root.col(root.theme.darker, 1.0) }
                    }
                    Text {
                        anchors.centerIn: parent
                        text: "♫"
                        color: root.col(root.theme.accent, root.playing ? 0.92 : 0.55)
                        font.family: "JetBrains Mono"
                        font.pixelSize: 50
                        font.bold: true
                    }
                }
                Image {
                    id: coverImg
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                    smooth: true
                    source: root.coverUrl
                    sourceSize.width: 400
                    sourceSize.height: 400
                    visible: false
                }
                Rectangle {
                    id: coverMask
                    anchors.fill: parent
                    radius: 16
                    visible: false
                }
                OpacityMask {
                    anchors.fill: parent
                    source: coverImg
                    maskSource: coverMask
                    opacity: root.coverReady ? 1.0 : 0.0
                    visible: root.coverReady
                    Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                }
                Rectangle {
                    anchors.fill: parent
                    radius: 16
                    color: "transparent"
                    border.width: 1.3
                    border.color: root.col(root.theme.accent, root.playing ? 0.85 : 0.45)
                }
            }

            // right column
            Item {
                id: rightCol
                anchors.left: coverBox.right
                anchors.leftMargin: 16
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom

                // header: title/artist + source pill
                Item {
                    id: header
                    width: parent.width
                    height: 36
                    anchors.top: parent.top

                    Item {
                        id: metaBox
                        anchors.left: parent.left
                        anchors.right: pill.visible ? pill.left : parent.right
                        anchors.rightMargin: pill.visible ? 10 : 0
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        opacity: root.metaOpacity
                        transform: Translate { x: root.metaOffset }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            spacing: 0
                            Text {
                                width: parent.width
                                text: root.title
                                color: root.col(root.theme.bright, 1)
                                font.family: "JetBrains Mono"
                                font.pixelSize: 16
                                font.bold: true
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                wrapMode: Text.NoWrap
                            }
                            Text {
                                width: parent.width
                                text: root.artist
                                color: root.col(root.theme.muted, 1)
                                font.family: "JetBrains Mono"
                                font.pixelSize: 10
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                wrapMode: Text.NoWrap
                            }
                        }
                    }
                    Rectangle {
                        id: pill
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: pillText.width + 16
                        height: 20
                        radius: 9
                        visible: root.connected && root.hasTrack && root.sourceName.length > 0
                        color: root.col(root.theme.selection, 0.9)
                        border.width: 1
                        border.color: root.col(root.theme.accent, 0.5 + (root.playing ? 0.2 * root.pulse : 0))
                        Text {
                            id: pillText
                            anchors.centerIn: parent
                            text: root.sourceName
                            color: root.col(root.theme.accent, 1)
                            font.family: "JetBrains Mono"
                            font.pixelSize: 8
                            font.bold: true
                            font.letterSpacing: 0.5
                        }
                    }
                }

                // lyrics panel
                Rectangle {
                    id: lyricsPanel
                    anchors.top: header.bottom
                    anchors.topMargin: 5
                    width: parent.width
                    height: 78
                    radius: 13
                    color: root.col(root.theme.darker, 0.78)
                    border.width: 1
                    border.color: root.col(root.theme.accent, root.playing ? 0.30 + 0.20 * root.lyricFlash : 0.16)

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top
                        anchors.topMargin: 6
                        width: 5; height: 5; radius: 2.5
                        color: root.col(root.theme.accent, root.playing ? 0.45 + 0.55 * root.pulse : 0.35)
                    }
                    Text {
                        anchors.top: parent.top
                        anchors.topMargin: 12
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width - 24
                        horizontalAlignment: Text.AlignHCenter
                        text: root.lyricPrev
                        visible: root.lyricsKind === "synced" && text.length > 0
                        color: root.col(root.theme.muted, 0.95)
                        font.family: "JetBrains Mono"
                        font.pixelSize: 9
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: root.lyricsKind === "synced" ? 3 : 0
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width - 24
                        horizontalAlignment: root.lyricsKind === "plain" ? Text.AlignLeft : Text.AlignHCenter
                        text: root.lyricsKind === "plain" ? (root.lyricPlain.length > 0 ? root.lyricPlain : root.lyricCur) : root.lyricCur
                        color: root.col(root.theme.bright, 0.86 + 0.14 * root.lyricFlash)
                        font.family: "JetBrains Mono"
                        font.pixelSize: root.lyricsKind === "plain" ? 10 : 13
                        font.bold: root.lyricsKind !== "plain"
                        wrapMode: Text.Wrap
                        maximumLineCount: root.lyricsKind === "plain" ? 4 : 2
                        elide: Text.ElideRight
                        lineHeight: 1.08
                    }
                    Text {
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 5
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width - 24
                        horizontalAlignment: Text.AlignHCenter
                        text: root.lyricNext
                        visible: root.lyricsKind === "synced" && text.length > 0
                        color: root.col(root.theme.fg, 0.82)
                        font.family: "JetBrains Mono"
                        font.pixelSize: 9
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                }

                // seek row
                Item {
                    id: seekRow
                    anchors.top: lyricsPanel.bottom
                    anchors.topMargin: 4
                    width: parent.width
                    height: 22
                    Text {
                        id: timeCur
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: 38
                        horizontalAlignment: Text.AlignRight
                        text: root.seekDragging ? root.fmt(root.duration * root.seekDragVal) : root.fmt(root.localPos)
                        color: root.col(root.theme.muted, 1)
                        font.family: "JetBrains Mono"
                        font.pixelSize: 9
                    }
                    NeoSlider {
                        anchors.left: timeCur.right
                        anchors.leftMargin: 6
                        anchors.right: timeDur.left
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        height: 22
                        value: root.progress
                        enabled: root.connected && root.hasTrack && root.duration > 0
                        accentColor: root.col(root.theme.accent, 1)
                        trackColor: root.col(root.theme.muted, 0.32)
                        knobColor: root.col(root.theme.bright, 1)
                        glowColor: root.col(root.theme.accent, 0.18)
                        onMoved: function(v) {
                            root.seekDragging = true;
                            root.seekDragVal = v;
                        }
                        onReleased: function(v) {
                            root.seekDragVal = v;
                            var target = v * root.duration;
                            root.localPos = target;
                            root.basePos = target;
                            root.baseTs = Date.now() / 1000;
                            root.seekDragging = false;
                            if (root.duration > 0) root.send("seek?ms=" + Math.round(target * 1000));
                        }
                    }
                    Text {
                        id: timeDur
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: 38
                        horizontalAlignment: Text.AlignLeft
                        text: root.fmt(root.duration)
                        color: root.col(root.theme.muted, 1)
                        font.family: "JetBrains Mono"
                        font.pixelSize: 9
                    }
                }

                // transport + volume row
                Item {
                    id: controlsRow
                    anchors.top: seekRow.bottom
                    anchors.topMargin: 5
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom

                    Row {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                        IconButton {
                            diameter: 30; iconSize: 15
                            iconSource: "../icons/shuffle.svg"
                            active: root.shuffle
                            enabled: root.connected && root.hasTrack
                            accentColor: root.col(root.theme.accent, 1)
                            iconColor: root.col(root.theme.bright, 1)
                            hoverBgColor: root.col(root.theme.selection, 0.9)
                            borderIdleColor: root.col(root.theme.muted, 0.35)
                            borderActiveColor: root.col(root.theme.accent, 1)
                            onClicked: root.send("shuffle?v=" + (root.shuffle ? 0 : 1))
                        }
                        IconButton {
                            diameter: 34; iconSize: 18
                            iconSource: "../icons/prev.svg"
                            enabled: root.connected && root.hasTrack
                            accentColor: root.col(root.theme.accent, 1)
                            iconColor: root.col(root.theme.bright, 1)
                            hoverBgColor: root.col(root.theme.selection, 0.9)
                            borderIdleColor: root.col(root.theme.muted, 0.35)
                            borderActiveColor: root.col(root.theme.accent, 1)
                            onClicked: root.send("cmd/prev")
                        }
                        IconButton {
                            big: true; diameter: 46; iconSize: 22
                            iconSource: root.playing ? "../icons/pause.svg" : "../icons/play.svg"
                            enabled: root.connected
                            accentColor: root.col(root.theme.accent, 1)
                            bigIconColor: root.col(root.theme.darker, 1)
                            hoverBgColor: root.col(root.theme.selection, 0.9)
                            borderIdleColor: root.col(root.theme.accent, 1)
                            borderActiveColor: root.col(root.theme.accent, 1)
                            onClicked: {
                                root.playing = !root.playing;
                                root.send("cmd/toggle");
                            }
                        }
                        IconButton {
                            diameter: 34; iconSize: 18
                            iconSource: "../icons/next.svg"
                            enabled: root.connected && root.hasTrack
                            accentColor: root.col(root.theme.accent, 1)
                            iconColor: root.col(root.theme.bright, 1)
                            hoverBgColor: root.col(root.theme.selection, 0.9)
                            borderIdleColor: root.col(root.theme.muted, 0.35)
                            borderActiveColor: root.col(root.theme.accent, 1)
                            onClicked: root.send("cmd/next")
                        }
                        IconButton {
                            diameter: 30; iconSize: 15
                            iconSource: root.repeat === 2 ? "../icons/repeat_one.svg" : "../icons/repeat.svg"
                            active: root.repeat > 0
                            enabled: root.connected && root.hasTrack
                            accentColor: root.col(root.theme.accent, 1)
                            iconColor: root.col(root.theme.bright, 1)
                            hoverBgColor: root.col(root.theme.selection, 0.9)
                            borderIdleColor: root.col(root.theme.muted, 0.35)
                            borderActiveColor: root.col(root.theme.accent, 1)
                            onClicked: root.send("repeat?v=" + ((root.repeat + 1) % 3))
                        }
                    }

                    Item {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: 114
                        height: 24
                        Image {
                            id: volIcon
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            width: 16; height: 16
                            source: "../icons/volume.svg"
                            sourceSize: Qt.size(32, 32)
                            visible: false
                        }
                        ColorOverlay {
                            anchors.fill: volIcon
                            source: volIcon
                            color: root.col(root.theme.muted, 1)
                        }
                        NeoSlider {
                            anchors.left: volIcon.right
                            anchors.leftMargin: 5
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            height: 20
                            value: root.volume / 100.0
                            enabled: root.connected
                            accentColor: root.col(root.theme.accent, 1)
                            trackColor: root.col(root.theme.muted, 0.32)
                            knobColor: root.col(root.theme.bright, 1)
                            glowColor: root.col(root.theme.accent, 0.18)
                            onMoved: function(v) {
                                root.volDragging = true;
                                root.volume = Math.round(v * 100);
                            }
                            onReleased: function(v) {
                                root.volDragging = false;
                                root.volume = Math.round(v * 100);
                                root.send("volume?v=" + root.volume);
                            }
                        }
                    }
                }
            }
        }
    }
}
