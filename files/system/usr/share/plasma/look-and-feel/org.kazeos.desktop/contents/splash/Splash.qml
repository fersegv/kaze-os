// Kaze OS — pantalla de carga al iniciar sesión
import QtQuick

Rectangle {
    id: root
    color: "#0a0a0b"

    property int stage

    onStageChanged: {
        intro.opacity = 1
    }

    Item {
        id: intro
        anchors.fill: parent
        opacity: 0
        Behavior on opacity { OpacityAnimator { duration: 600; easing.type: Easing.OutCubic } }

        Image {
            id: logo
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -40
            source: "images/kaze-logo.svg"
            sourceSize.width: 170
            sourceSize.height: 170

            SequentialAnimation on scale {
                loops: Animation.Infinite
                NumberAnimation { from: 1.0; to: 1.06; duration: 1200; easing.type: Easing.InOutSine }
                NumberAnimation { from: 1.06; to: 1.0; duration: 1200; easing.type: Easing.InOutSine }
            }
        }

        Text {
            id: title
            anchors.top: logo.bottom
            anchors.topMargin: 28
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Kaze OS"
            color: "#c9c9ce"
            font.family: "Inter"
            font.pixelSize: 30
            font.weight: Font.Light
            font.letterSpacing: 6
        }

        Rectangle {
            id: track
            anchors.top: title.bottom
            anchors.topMargin: 26
            anchors.horizontalCenter: parent.horizontalCenter
            width: 220
            height: 4
            radius: 2
            color: "#232326"

            Rectangle {
                height: parent.height
                radius: 2
                width: parent.width * Math.min(root.stage / 6, 1)
                color: "#8e8e95"
                Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
            }
        }
    }
}
