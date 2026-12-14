import QtQuick

Item {
    id: root
    property var spec: ({
            visible: true,
            x: 0,
            y: 0,
            scale: 100,
            opacity: 100,
            order: 1
        })
    visible: spec.visible
    opacity: spec.opacity / 100
    z: spec.order
    transform: [
        Translate {
            x: root.spec.x
            y: root.spec.y
        },
        Scale {
            origin.x: root.width / 2
            origin.y: root.height / 2
            xScale: root.spec.scale / 100
            yScale: xScale
        }
    ]
}
