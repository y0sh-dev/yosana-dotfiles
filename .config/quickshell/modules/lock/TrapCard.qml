import QtQuick
import QtQuick.Shapes
import "../../services"

Shape {
    id: trapCard
    property real topRightInset: 0
    property real bottomRightInset: 0
    property real cardRadius: 18
    property color fillColor: Theme.cardBg

    readonly property real _trX: Math.max(0, width - topRightInset)
    readonly property real _brX: Math.max(0, width - bottomRightInset)
    readonly property real _maxInset: Math.max(0, Math.max(topRightInset, bottomRightInset))
    readonly property real _r: Math.max(0, Math.min(
        cardRadius,
        Math.min(width, height) / 2,
        Math.max(0, width - _maxInset) / 2))

    layer.enabled: true
    layer.samples: 4
    asynchronous: false

    ShapePath {
        strokeColor: "transparent"
        strokeWidth: 0
        fillColor: trapCard.fillColor

        PathMove { x: trapCard._r; y: 0 }
        PathLine { x: Math.max(trapCard._r, trapCard._trX - trapCard._r); y: 0 }
        PathQuad { x: trapCard._trX; y: trapCard._r; controlX: trapCard._trX; controlY: 0 }
        PathLine { x: trapCard._brX; y: trapCard.height - trapCard._r }
        PathQuad { x: Math.max(0, trapCard._brX - trapCard._r); y: trapCard.height; controlX: trapCard._brX; controlY: trapCard.height }
        PathLine { x: trapCard._r; y: trapCard.height }
        PathQuad { x: 0; y: trapCard.height - trapCard._r; controlX: 0; controlY: trapCard.height }
        PathLine { x: 0; y: trapCard._r }
        PathQuad { x: trapCard._r; y: 0; controlX: 0; controlY: 0 }
    }
}
