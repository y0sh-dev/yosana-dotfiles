pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import "../../services"
import "."

TrapCard {
    id: root
    property real s: Theme.uiScale
    property real rightInset: 0
    property real cardPad: Math.round(22 * s)
    property real gapXS: Math.round(Theme.spaceXS * s)
    property real gapSM: Math.round(Theme.spaceSM * s)
    property real gapMD: Math.round(Theme.spaceMD * s)
    property real headingPx: Math.max(12, Math.round(14 * s))
    property var mediaPlayer: null
    property string mediaTitle: ""
    property string mediaArtist: ""
    property string mediaStatus: "IDLE"
    property real mediaIconTileSize: Math.round(96 * s)
    property real mediaIconGlyphPx: Math.round(42 * s)
    property real mediaTitlePx: Math.round(26 * s)
    property real mediaArtistPx: Math.max(12, Math.round(17 * s))
    property real mediaPrevSize: Math.round(46 * s)
    property real mediaPlaySize: Math.round(58 * s)
    property real mediaNextSize: Math.round(46 * s)
    property color accentInk: Theme.contrastRatio(Theme.accent, "#111111")
        >= Theme.contrastRatio(Theme.accent, "#ffffff")
        ? "#111111"
        : "#ffffff"

    fillColor: Theme.cardBg
    topRightInset: 0
    bottomRightInset: rightInset

    Item {
        id: mediaHeader
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: root.cardPad
        anchors.leftMargin: root.cardPad
        anchors.rightMargin: root.cardPad + root.rightInset
        height: Math.max(24, Math.round(28 * root.s))

        Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "MEDIA"
            color: Theme.subtextDim
            font.family: Theme.fontFamily
            font.pixelSize: root.headingPx
            font.weight: Font.Bold
            font.letterSpacing: 1.6
        }

        Rectangle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: mediaStatusText.implicitWidth + Math.round(20 * root.s)
            height: Math.max(24, Math.round(28 * root.s))
            radius: height / 2
            color: root.mediaStatus === "PLAYING"
                ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
                : Theme.cardInset

            Text {
                id: mediaStatusText
                anchors.centerIn: parent
                text: root.mediaStatus
                color: root.mediaStatus === "PLAYING"
                    ? Theme.accent
                    : Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: Math.max(12, Math.round(13 * root.s))
                font.weight: Font.Bold
                font.letterSpacing: 1.2
            }
        }
    }

    Item {
        id: mediaMain
        anchors.top: mediaHeader.bottom
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: root.gapSM
        anchors.bottomMargin: root.cardPad
        anchors.leftMargin: root.cardPad
        anchors.rightMargin: root.cardPad + root.rightInset

        Rectangle {
            id: mediaIconTile
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: root.mediaIconTileSize
            height: root.mediaIconTileSize
            radius: Math.round(20 * root.s)
            color: Theme.cardInset
            clip: true

            Image {
                id: mediaArtwork
                anchors.fill: parent
                source: (root.mediaPlayer && root.mediaPlayer.trackArtUrl)
                    ? root.mediaPlayer.trackArtUrl
                    : ''
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: status === Image.Ready && source.toString().length > 0
                layer.enabled: visible
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: mediaIconMask
                }
            }

            // Sibling mask (never a child of mediaArtwork) to avoid
            // the MultiEffect self-referential blank-render bug.
            Rectangle {
                id: mediaIconMask
                anchors.fill: parent
                radius: mediaIconTile.radius
                color: "white"
                visible: false
                layer.enabled: true
                layer.smooth: true
            }

            Text {
                anchors.centerIn: parent
                visible: mediaArtwork.status !== Image.Ready
                    || mediaArtwork.source.toString().length === 0
                text: "󰝚"
                color: Theme.accent
                font.family: Theme.fontFamily
                font.pixelSize: root.mediaIconGlyphPx
            }
        }

        Column {
            anchors.left: mediaIconTile.right
            anchors.leftMargin: root.gapMD
            anchors.right: mediaTransport.left
            anchors.rightMargin: root.gapMD
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(6 * root.s)

            Text {
                width: parent.width
                elide: Text.ElideRight
                text: root.mediaTitle.length > 0
                    ? root.mediaTitle
                    : "No media playing"
                color: root.mediaTitle.length > 0
                    ? Theme.fgSoft
                    : Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: root.mediaTitlePx
                font.weight: Font.Bold
            }

            Text {
                width: parent.width
                elide: Text.ElideRight
                visible: root.mediaTitle.length > 0 && root.mediaArtist.length > 0
                text: root.mediaArtist
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: root.mediaArtistPx
            }
        }

        Row {
            id: mediaTransport
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: root.mediaPlaySize
            spacing: root.gapSM
            opacity: root.mediaPlayer ? 1.0 : 0.35

            Item {
                width: root.mediaPrevSize
                height: root.mediaPlaySize

                Rectangle {
                    anchors.centerIn: parent
                    width: root.mediaPrevSize
                    height: root.mediaPrevSize
                    radius: width / 2
                    color: Theme.cardInset

                    Text {
                        anchors.centerIn: parent
                        text: "󰒮"
                        color: Theme.fgSoft
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.max(12, Math.round(20 * root.s))
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: root.mediaPlayer !== null
                        cursorShape: root.mediaPlayer !== null
                            ? Qt.PointingHandCursor
                            : Qt.ArrowCursor
                        onClicked: {
                            if (root.mediaPlayer) root.mediaPlayer.previous();
                        }
                    }
                }
            }

            Item {
                width: root.mediaPlaySize
                height: root.mediaPlaySize

                Rectangle {
                    anchors.centerIn: parent
                    width: root.mediaPlaySize
                    height: root.mediaPlaySize
                    radius: width / 2
                    color: root.mediaPlayer && root.mediaPlayer.isPlaying
                        ? Theme.accent
                        : Theme.cardInset

                    Text {
                        anchors.centerIn: parent
                        text: root.mediaPlayer && root.mediaPlayer.isPlaying
                            ? "󰏤"
                            : "󰐊"
                        color: root.mediaPlayer && root.mediaPlayer.isPlaying
                            ? root.accentInk
                            : Theme.fgSoft
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.max(12, Math.round(26 * root.s))
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: root.mediaPlayer !== null
                        cursorShape: root.mediaPlayer !== null
                            ? Qt.PointingHandCursor
                            : Qt.ArrowCursor
                        onClicked: {
                            if (root.mediaPlayer) root.mediaPlayer.togglePlaying();
                        }
                    }
                }
            }

            Item {
                width: root.mediaNextSize
                height: root.mediaPlaySize

                Rectangle {
                    anchors.centerIn: parent
                    width: root.mediaNextSize
                    height: root.mediaNextSize
                    radius: width / 2
                    color: Theme.cardInset

                    Text {
                        anchors.centerIn: parent
                        text: "󰒭"
                        color: Theme.fgSoft
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.max(12, Math.round(20 * root.s))
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: root.mediaPlayer !== null
                        cursorShape: root.mediaPlayer !== null
                            ? Qt.PointingHandCursor
                            : Qt.ArrowCursor
                        onClicked: {
                            if (root.mediaPlayer) root.mediaPlayer.next();
                        }
                    }
                }
            }
        }
    }
}
