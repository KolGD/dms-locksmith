pragma Singleton
import QtQuick
QtObject {
    property color surfaceContainer:"#292432"
    property color surfaceText:"#f1eafa"
    property color primary:"#bda2ef"
    property color onPrimary
    Component.onCompleted: onPrimary = "#251837"
    property color secondary:"#9eabdd"
    property color tertiary:"#e29abb"
    property string wallpaperSourceScreen:"test"
    property int currentAnimationBaseDuration:250
}
