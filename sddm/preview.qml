// Renders LoginSurface.qml with no greeter behind it:
//
//     qmlscene6 sddm/preview.qml
//
// 1280x800 at uiScale 0.8 is exactly this machine's 2560x1600 at 1.6, halved,
// so what you see here is the real thing at half size. Only the layout is
// live — authentication, and therefore the error state, needs a real greeter
// (`sddm-greeter-qt6 --test-mode`).
import QtQuick
import QtQuick.Window
import "solitude"

Window {
    visible: true
    width: 1280
    height: 800
    color: "#101315"
    title: "Solitude — login preview"

    LoginSurface {
        anchors.fill: parent
        uiScale: 0.8
        backgroundSource: "../backgrounds/2-wreakage.jpg"
    }
}
