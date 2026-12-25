import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"
import "../modules/calendar"
import "../components"

EdgeDrawer {
    id: calendarRoot

    // Switch TimeService to 1-second precision only while opened; otherwise drops to zero-idle minute sync
    onIsOpenChanged: {
        TimeService.highPrecision = isOpen;
        if (!isOpen) {
            isCitySelectorOpen = false;
        }
    }

    // City selector popover navigation state
    property bool isCitySelectorOpen: false

    WlrLayershell.namespace: "calendar"

    // Center anchored under the clock island (surface starts at physical monitor top)
    anchors {
        top: true
    }
    margins.top: 0

    edge: "top"
    panelWidth: Math.round(920 * Theme.uiScale)
    panelHeight: Math.round(472 * Theme.uiScale)
    restingMargin: Math.round(58 * Theme.uiScale) // 48 (barHeight) + 4 (topMargin) + 6 (gap)
    contentMargin: Math.round(20 * Theme.uiScale)

    // Baseline dimensions: 920px x 472px (+ resting top gap; travel is fully clipped by monitor top edge)
    // At uiScale 1.0 this yields 432x432 square cards:
    //   width  = (920 - 2*20 margins - 16 gap) / 2 = 432
    //   height = 472 - 2*20 margins = 432
    // Shrinking from 540 to 472 removes the ~92px calendar bottom void while
    // preserving the deliberate 56px weekday->date breathing space.

    // ====================================================================
    // UNIFIED CARD LAYOUT: Left (Clock/Date & Weather) + Right (Calendar)
    // Clean Proximity: Generous external padding and 16px inter-card space
    // ====================================================================
    RowLayout {
        anchors.fill: parent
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
