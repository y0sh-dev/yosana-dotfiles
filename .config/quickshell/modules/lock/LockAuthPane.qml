pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import "../../services"

Item {
    id: root
    property real s: Theme.uiScale
    property string hourStr: "--"
    property string minStr: "--"
    property string dateLabel: ""
    property color minuteColor: Theme.fgSoft
    property color accentInk: Theme.contrastRatio(Theme.accent, "#111111")
        >= Theme.contrastRatio(Theme.accent, "#ffffff")
        ? "#111111"
        : "#ffffff"
    property real hourPx: Math.round(108 * s)
    property real colonPx: Math.round(90 * s)
    property real minutePx: Math.round(108 * s)
    property real datePx: Math.max(12, Math.round(21 * s))
    property real avatarSize: Math.round(116 * s)
    property real avatarRadius: Math.round(22 * s)
    property real avatarGlyphPx: Math.round(48 * s)
    property real plateWidth: Math.round(440 * s)
    property real plateHeight: Math.round(60 * s)
    property real plateRadius: plateHeight / 2
    property real errorSlotHeight: Math.max(20, Math.round(20 * s))
    property real errorPx: Math.max(12, Math.round(14 * s))
    property real dotSize: Math.round(12 * s)
    property real dotSpacing: Math.round(10 * s)
    property real submitSize: Math.round(44 * s)
    property real leadingIconPx: Math.max(12, Math.round(19 * s))
    property real fieldTextPx: Math.max(12, Math.round(16 * s))
    property bool fieldFocused: false

    signal requestFocus()

    implicitHeight: authColumn.implicitHeight
    height: implicitHeight

    Column {
        id: authColumn
        width: parent.width
        spacing: Math.round(6 * root.s)

        // Date label + two-tone Hero Clock
        Column {
            width: parent.width
            spacing: Math.round(4 * root.s)

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.dateLabel
                color: Theme.fgSoft
                opacity: 0.90
                font.family: Theme.fontFamily
                font.pixelSize: root.datePx
                font.weight: Font.Bold
                font.letterSpacing: 2.6
            }

            Item {
                width: parent.width
                height: Math.max(0, clockRow.implicitHeight - Math.round(14 * root.s))

                Row {
                    id: clockRow
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: Math.round(2 * root.s)

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.hourStr
                        color: Theme.fgSoft
                        font.family: Theme.fontFamily
                        font.pixelSize: root.hourPx
                        font.weight: Font.Bold
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: ":"
                        color: Theme.subtextDim
                        opacity: 0.65
                        font.family: Theme.fontFamily
                        font.pixelSize: root.colonPx
                        font.weight: Font.Bold
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.minStr
                        color: root.minuteColor
                        font.family: Theme.fontFamily
                        font.pixelSize: root.minutePx
                        font.weight: Font.Bold
                    }
                }
            }
        }

        // Avatar plate (extra bottom pad opens breathing room above password)
        Item {
            width: parent.width
            height: avatarBox.height + Math.round(38 * root.s)

            Rectangle {
                id: avatarBox
                x: Math.round((authColumn.width - width) / 2)
                y: 0
                width: root.avatarSize
                height: root.avatarSize
                radius: root.avatarRadius
                color: Theme.cardBg
                clip: true

            Image {
                id: avatarImage
                anchors.fill: parent
                anchors.margins: 1
                visible: LockService.avatarPath !== ""
                source: LockService.avatarPath !== "" ? "file://" + LockService.avatarPath : ""
                fillMode: Image.PreserveAspectCrop
                smooth: true
                mipmap: true
                asynchronous: true
                cache: true
                layer.enabled: visible
                layer.smooth: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: avatarImageMask
                }
            }

            Rectangle {
                id: avatarImageMask
                anchors.fill: parent
                radius: avatarBox.radius
                color: "white"
                visible: false
                layer.enabled: true
                layer.smooth: true
            }

            Text {
                anchors.centerIn: parent
                visible: avatarImage.status !== Image.Ready
                text: "󰀄"
                color: Theme.subtext
                font.family: Theme.fontFamily
                font.pixelSize: root.avatarGlyphPx
            }

            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: root.avatarRadius
                anchors.rightMargin: root.avatarRadius
                height: 1
                color: Theme.cardHighlightTop
                z: 2
            }

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: "transparent"
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.06)
                z: 3
            }
            }
        }

        // Password plate + state slot
        Column {
            width: parent.width
            spacing: Math.round(6 * root.s)

            Rectangle {
                id: passwordPlate
                x: Math.round((authColumn.width - width) / 2)
                width: root.plateWidth
                height: root.plateHeight
                radius: root.plateRadius
                color: Theme.cardInset
                border.width: 1
                border.color: {
                    if (LockService.errorState !== "")
                        return Theme.tempHot;
                    if (LockService.buffer.length > 0 || root.fieldFocused)
                        return Qt.rgba(1, 1, 1, 0.22);
                    return Qt.rgba(1, 1, 1, 0.10);
                }
                clip: true

                Behavior on border.color {
                    ColorAnimation { duration: 120 }
                }

                transform: Translate {
                    id: plateShift
                    x: 0
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.requestFocus()
                }

                Text {
                    id: lockLeadingIcon
                    anchors.left: parent.left
                    anchors.leftMargin: Math.round(18 * root.s)
                    anchors.verticalCenter: parent.verticalCenter
                    text: {
                        if (LockService.errorState !== "") return "󰅖";
                        if (LockService.authenticating) return "󰍁";
                        return "󰌾";
                    }
                    color: LockService.errorState !== "" ? Theme.tempHot : Theme.subtext
                    font.family: Theme.fontFamily
                    font.pixelSize: root.leadingIconPx
                }

                Item {
                    id: plateField
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: Math.round(62 * root.s)
                    anchors.rightMargin: Math.round(62 * root.s)
                    anchors.verticalCenter: parent.verticalCenter
                    height: parent.height
                    clip: true

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        visible: LockService.authenticating
                            || LockService.errorState === "maxTries"
                            || LockService.buffer.length === 0
                        text: {
                            if (LockService.authenticating) return "Authenticating...";
                            if (LockService.errorState === "maxTries") return "Too many attempts";
                            return "Enter password";
                        }
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: root.fieldTextPx
                    }

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.verticalCenter: parent.verticalCenter
                        visible: LockService.buffer.length > 0
                            && !LockService.authenticating
                            && LockService.errorState !== "maxTries"
                        spacing: root.dotSpacing

                        Repeater {
                            model: LockService.buffer.length
                            delegate: Rectangle {
                                width: root.dotSize
                                height: root.dotSize
                                radius: width / 2
                                color: Theme.fgSoft
                            }
                        }
                    }
                }

                Rectangle {
                    id: submitButton
                    anchors.right: parent.right
                    anchors.rightMargin: Math.round(8 * root.s)
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.submitSize
                    height: root.submitSize
                    radius: width / 2
                    color: LockService.authenticating
                        ? Theme.cardBgHover
                        : (LockService.buffer.length > 0 ? Theme.accent : Theme.cardBgHover)
                    z: 6

                    Behavior on color {
                        ColorAnimation { duration: 120 }
                    }

                    scale: submitMouse.pressed ? 0.94 : (submitMouse.containsMouse ? 1.05 : 1.0)
                    Behavior on scale {
                        NumberAnimation { duration: 100 }
                    }

                    Text {
                        id: submitSpinGlyph
                        anchors.centerIn: parent
                        visible: LockService.authenticating
                        text: "󰑐"
                        color: Theme.subtext
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.max(12, Math.round(20 * root.s))

                        RotationAnimation on rotation {
                            running: LockService.authenticating
                            loops: Animation.Infinite
                            from: 0
                            to: 360
                            duration: 900
                            easing.type: Easing.Linear
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: !LockService.authenticating
                        text: "󰁔"
                        color: LockService.buffer.length > 0
                            ? root.accentInk
                            : Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.max(12, Math.round(20 * root.s))
                    }

                    MouseArea {
                        id: submitMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: LockService.submit()
                    }
                }

                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: root.plateRadius
                    anchors.rightMargin: root.plateRadius
                    height: 1
                    color: Theme.cardHighlightTop
                    z: 3
                }
            }

            Item {
                id: stateSlot
                x: Math.round((authColumn.width - width) / 2)
                width: root.plateWidth
                height: Math.max(root.errorSlotHeight, stateMessage.implicitHeight)

                Text {
                    id: stateMessage
                    anchors.top: parent.top
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    opacity: (LockService.errorState !== "" || LockService.statusMessage !== "") ? 1 : 0
                    visible: opacity > 0
                    text: {
                        if (LockService.errorState !== "") {
                            let detail = LockService.statusMessage;
                            if (!detail) detail = "Authentication error";
                            return "󰅖  " + detail;
                        }
                        return LockService.statusMessage;
                    }
                    color: LockService.errorState !== "" ? Theme.tempHot : Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: root.errorPx

                    Behavior on opacity {
                        NumberAnimation { duration: 150 }
                    }
                }
            }
        }
    }

    Connections {
        target: LockService

        function onAuthFailed() {
            shakeAnim.restart();
        }
    }

    SequentialAnimation {
        id: shakeAnim

        NumberAnimation { target: plateShift; property: "x"; from: 0; to: Math.round(-9 * root.s); duration: 45 }
        NumberAnimation { target: plateShift; property: "x"; to: Math.round(9 * root.s); duration: 70 }
        NumberAnimation { target: plateShift; property: "x"; to: Math.round(-6 * root.s); duration: 55 }
        NumberAnimation { target: plateShift; property: "x"; to: Math.round(4 * root.s); duration: 45 }
        NumberAnimation { target: plateShift; property: "x"; to: 0; duration: 40 }
    }
}
