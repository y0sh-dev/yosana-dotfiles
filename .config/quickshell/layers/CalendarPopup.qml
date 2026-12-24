import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"
import "../modules/calendar"

PanelWindow {
    id: calendarRoot

    property bool isOpen: false
    property bool panelShown: false
    property int openRequestSeq: 0

    // Switch TimeService to 1-second precision only while opened; otherwise drops to zero-idle minute sync
    onIsOpenChanged: {
        TimeService.highPrecision = isOpen;
        if (!isOpen) {
            isCitySelectorOpen = false;
        }
        if (isOpen) {
            openRequestSeq += 1;
            const seq = openRequestSeq;
            if (!panelShown) {
                contentMonolith.y = closedY;
                panelShown = true;
                Qt.callLater(function() {
                    if (calendarRoot.isOpen && calendarRoot.openRequestSeq === seq) {
                        openAnim.restart();
                    }
                });
            } else {
                closeAnim.stop();
                openAnim.restart();
            }
        } else {
            openRequestSeq += 1;
            openAnim.stop();
            if (panelShown) {
                closeAnim.restart();
            }
        }
    }

    // City selector popover navigation state
    property bool isCitySelectorOpen: false

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "calendar"
    WlrLayershell.exclusiveZone: -1 // Never squish or resize background windows
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // Center anchored under the clock island (surface starts at physical monitor top)
    anchors {
        top: true
    }
    margins.top: 0

    readonly property int restingTopMargin: Math.round(58 * Theme.uiScale) // 48 (barHeight) + 4 (topMargin) + 6 (gap)
    readonly property int panelHeight: Math.round(472 * Theme.uiScale)
    readonly property int openY: restingTopMargin
    readonly property int closedY: -panelHeight - 8

    // Baseline dimensions: 920px x 472px (+ resting top gap; travel is fully clipped by monitor top edge)
    // At uiScale 1.0 this yields 432x432 square cards:
    //   width  = (920 - 2*20 margins - 16 gap) / 2 = 432
    //   height = 472 - 2*20 margins = 432
    // Shrinking from 540 to 472 removes the ~92px calendar bottom void while
    // preserving the deliberate 56px weekday->date breathing space.
    implicitWidth: Math.round(920 * Theme.uiScale)
    implicitHeight: panelHeight + restingTopMargin
    color: "transparent"

    // Only interactive panel bounds capture pointer input; transparent track never steals TopBar clicks
    mask: Region {
        item: calendarRoot.isOpen && !openAnim.running ? contentMonolith : null
    }

    visible: calendarRoot.panelShown

    Component.onCompleted: {
        if (calendarRoot.isOpen) {
            panelShown = true;
            contentMonolith.y = openY;
        }
    }

    NumberAnimation {
        id: openAnim
        target: contentMonolith
        property: "y"
        to: calendarRoot.openY
        duration: Theme.panelArriveDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.panelArriveCurve
    }

    NumberAnimation {
        id: closeAnim
        target: contentMonolith
        property: "y"
        to: calendarRoot.closedY
        duration: Theme.panelDepartDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.panelDepartCurve
        onFinished: {
            if (!calendarRoot.isOpen) {
                calendarRoot.panelShown = false;
                contentMonolith.y = calendarRoot.closedY;
            }
        }
    }

    // Smooth full-travel slide from above the monitor edge with solid opacity
    Rectangle {
        id: contentMonolith
        anchors.left: parent.left
        anchors.right: parent.right
        height: calendarRoot.panelHeight
        y: calendarRoot.closedY
        // Deep obsidian black with gentle translucency (90%) allowing Hyprland blur to shine through
        color: Theme.panelBgSoft
        radius: Math.round(Theme.radiusPanel * Theme.uiScale) // 18px unified panel radius
        border.width: 0
        opacity: 1.0

        // ====================================================================
        // UNIFIED CARD LAYOUT: Left (Clock/Date & Weather) + Right (Calendar)
        // Clean Proximity: Generous external padding and 16px inter-card space
        // ====================================================================
        RowLayout {
            anchors.fill: parent
            anchors.margins: Math.round(20 * Theme.uiScale)
            spacing: Math.round(16 * Theme.uiScale)

            // LEFT COLUMN (Clock & Date Card + Weather Card)
            Item {
                Layout.fillHeight: true
                Layout.fillWidth: true
                Layout.preferredWidth: 1

                ClockWeatherPane {
                    anchors.fill: parent
                    visible: !calendarRoot.isCitySelectorOpen
                    onOpenCitySelector: {
                        citySelectorModal.reset();
                        calendarRoot.isCitySelectorOpen = true;
                    }
                }

                CitySelectorModal {
                    id: citySelectorModal
                    anchors.fill: parent
                    visible: calendarRoot.isCitySelectorOpen
                    onCloseRequested: {
                        calendarRoot.isCitySelectorOpen = false;
                    }
                }
            }

            // RIGHT COLUMN (Calendar Card)
            MonthView {
                Layout.fillHeight: true
                Layout.fillWidth: true
                Layout.preferredWidth: 1
            }
        }
    }
}
