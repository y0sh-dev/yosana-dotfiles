pragma ComponentBehavior: Bound

import QtQuick
import "../../services"
import "."

TrapCard {
    id: weatherCard

    property real s: Theme.uiScale
    property real rightInset: 0
    property real cardPad: Math.round(22 * s)
    property real gapSM: Math.round(Theme.spaceSM * s)
    property real headingPx: Math.max(12, Math.round(14 * s))
    property real weatherIconPx: Math.round(80 * s)
    property real heroTempPx: Math.round(74 * s)
    property real weatherDescPx: Math.round(28 * s)
    property real weatherMaxMinPx: Math.max(12, Math.round(15 * s))
    property real weatherMetricPx: Math.max(12, Math.round(14 * s))
    property real weatherCityPx: Math.max(12, Math.round(14 * s))
    property real forecastTileH: Math.round(84 * s)
    property real forecastDayPx: Math.max(12, Math.round(16 * s))
    property real forecastIconPx: Math.round(34 * s)
    property real forecastMaxPx: Math.max(12, Math.round(20 * s))
    property real forecastMinPx: Math.max(12, Math.round(16 * s))
    property real forecastRainPx: Math.max(12, Math.round(15 * s))
    property var forecastItems: {
        const f = WeatherService.forecast;
        return f && f.length > 0 ? f.slice(0, Math.min(2, f.length)) : [];
    }
    readonly property int forecastCount: forecastItems.length

    // Header: heading left + location pill / max-min stack right
    Item {
        id: weatherHeader
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: weatherCard.cardPad
        anchors.leftMargin: weatherCard.cardPad
        anchors.rightMargin: weatherCard.cardPad + weatherCard.rightInset
        height: Math.max(44, Math.round(54 * weatherCard.s))

        Row {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(6 * weatherCard.s)

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "󰖐"
                color: Theme.accent
                opacity: 0.85
                font.family: Theme.fontFamily
                font.pixelSize: weatherCard.headingPx
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "WEATHER"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: weatherCard.headingPx
                font.weight: Font.Bold
                font.letterSpacing: 1.6
            }
        }

        Rectangle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: weatherCityRow.implicitWidth + Math.round(20 * weatherCard.s)
            height: Math.max(22, Math.round(28 * weatherCard.s))
            radius: height / 2
            color: Theme.cardInset

            Row {
                id: weatherCityRow
                anchors.centerIn: parent
                spacing: Math.round(5 * weatherCard.s)

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "󰍎"
                    color: Theme.accent
                    font.family: Theme.fontFamily
                    font.pixelSize: weatherCard.weatherCityPx
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: WeatherService.currentRomaji
                    color: Theme.fgSoft
                    font.family: Theme.fontFamily
                    font.pixelSize: weatherCard.weatherCityPx
                    font.weight: Font.Bold
                }
            }
        }
    }

    // Hero: icon + condition left, temp + max/min right
    Item {
        id: weatherHero
        anchors.top: weatherHeader.bottom
        anchors.topMargin: weatherCard.gapSM
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: weatherCard.cardPad
        anchors.rightMargin: weatherCard.cardPad + weatherCard.rightInset
        height: Math.round(96 * weatherCard.s)

        Row {
            id: weatherHeroLeft
            anchors.left: parent.left
            anchors.right: weatherHeroRight.left
            anchors.rightMargin: weatherCard.gapSM
            anchors.verticalCenter: parent.verticalCenter
            spacing: weatherCard.gapSM

            Text {
                id: weatherHeroIcon
                anchors.verticalCenter: parent.verticalCenter
                text: WeatherService.icon
                color: Theme.accent
                font.family: Theme.fontFamily
                font.pixelSize: weatherCard.weatherIconPx
            }

            Text {
                anchors.bottom: weatherHeroIcon.bottom
                anchors.bottomMargin: Math.round(18 * weatherCard.s)
                width: Math.max(0, weatherHeroLeft.width - weatherHeroIcon.implicitWidth
                    - weatherHeroLeft.spacing)
                elide: Text.ElideRight
                text: WeatherService.desc
                color: Theme.fgSoft
                font.family: Theme.fontFamily
                font.pixelSize: weatherCard.weatherDescPx
                font.weight: Font.Bold
            }
        }

        Row {
            id: weatherHeroRight
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(16 * weatherCard.s)

            Text {
                id: weatherHeroTemp
                anchors.verticalCenter: parent.verticalCenter
                text: WeatherService.temp
                color: Theme.fgSoft
                font.family: Theme.fontFamily
                font.pixelSize: weatherCard.heroTempPx
                font.weight: Font.Bold
            }

            Item {
                id: weatherMaxMinBox
                width: Math.max(maxText.implicitWidth, minText.implicitWidth)
                height: Math.round(56 * weatherCard.s)
                anchors.bottom: weatherHeroTemp.bottom
                anchors.bottomMargin: Math.round(18 * weatherCard.s)

                Text {
                    id: maxText
                    anchors.top: parent.top
                    anchors.right: parent.right
                    text: "↑ " + WeatherService.maxTemp
                    color: Theme.fgSoft
                    font.family: Theme.fontFamily
                    font.pixelSize: weatherCard.weatherMaxMinPx
                    font.weight: Font.Bold
                }

                Text {
                    id: minText
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    text: "↓ " + WeatherService.minTemp
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: weatherCard.weatherMaxMinPx
                    font.weight: Font.Bold
                }
            }
        }
    }

    // Today's metrics: 3 equal pills (rain / wind / humidity)
    Row {
        id: weatherMetricsRow
        anchors.top: weatherHero.bottom
        anchors.topMargin: weatherCard.gapSM
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: weatherCard.cardPad
        anchors.rightMargin: weatherCard.cardPad + weatherCard.rightInset
        height: Math.round(34 * weatherCard.s)
        spacing: weatherCard.gapSM

        Repeater {
            model: 3
            delegate: Rectangle {
                id: weatherMetricPill
                required property int index
                width: Math.max(0, Math.round(
                    (weatherMetricsRow.width - weatherMetricsRow.spacing * 2) / 3))
                height: weatherMetricsRow.height
                radius: Math.round(10 * weatherCard.s)
                color: Theme.cardInset
                border.width: 0

                Row {
                    anchors.centerIn: parent
                    spacing: Math.round(6 * weatherCard.s)

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: weatherMetricPill.index === 0
                            ? "󰖖"
                            : (weatherMetricPill.index === 1 ? "󰖝" : "󰖌")
                        color: Theme.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: weatherCard.weatherMetricPx
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: weatherMetricPill.index === 0
                            ? WeatherService.rainChance
                            : (weatherMetricPill.index === 1
                                ? WeatherService.wind
                                : WeatherService.humidity)
                        color: Theme.fgSoft
                        font.family: Theme.fontFamily
                        font.pixelSize: weatherCard.weatherMetricPx
                        font.weight: Font.Bold
                    }
                }
            }
        }
    }

    // Bottom: 2-day forecast tiles pinned to card bottom
    Row {
        id: forecastRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: weatherCard.cardPad
        anchors.rightMargin: weatherCard.cardPad + weatherCard.rightInset
        anchors.bottomMargin: weatherCard.cardPad
        height: weatherCard.forecastTileH
        spacing: weatherCard.gapSM
        visible: (weatherCard.forecastCount > 0
            && (weatherCard.height - (weatherMetricsRow.y + weatherMetricsRow.height)
                - weatherCard.cardPad) >= Math.round(52 * weatherCard.s))

        Repeater {
            model: weatherCard.forecastItems
            delegate: Rectangle {
                id: forecastTile
                required property var modelData
                width: Math.max(0, Math.round(
                    (forecastRow.width - forecastRow.spacing * (weatherCard.forecastCount - 1))
                    / Math.max(1, weatherCard.forecastCount)))
                height: forecastRow.height
                radius: Math.round(12 * weatherCard.s)
                color: Theme.cardInset

                Item {
                    anchors.fill: parent
                    anchors.margins: Math.round(14 * weatherCard.s)

                    Text {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        text: forecastTile.modelData.day
                        color: Theme.fgSoft
                        font.family: Theme.fontFamily
                        font.pixelSize: weatherCard.forecastDayPx
                        font.weight: Font.Bold
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.top: parent.top
                        text: forecastTile.modelData.icon
                        color: Theme.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: weatherCard.forecastIconPx
                    }

                    Row {
                        anchors.left: parent.left
                        anchors.bottom: parent.bottom
                        spacing: Math.round(4 * weatherCard.s)

                        Text {
                            text: forecastTile.modelData.max
                            color: Theme.fgSoft
                            font.family: Theme.fontFamily
                            font.pixelSize: weatherCard.forecastMaxPx
                            font.weight: Font.Bold
                            font.features: ({ "tnum": 1 })
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "/"
                            color: Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: weatherCard.forecastMinPx
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: forecastTile.modelData.min
                            color: Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: weatherCard.forecastMinPx
                            font.features: ({ "tnum": 1 })
                        }
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        spacing: Math.round(3 * weatherCard.s)

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰖖"
                            color: Theme.accent
                            font.family: Theme.fontFamily
                            font.pixelSize: weatherCard.forecastRainPx
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: forecastTile.modelData.rainChance
                            color: Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: weatherCard.forecastRainPx
                        }
                    }
                }
            }
        }
    }
}
