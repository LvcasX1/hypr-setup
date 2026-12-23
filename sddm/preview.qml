// Renders LoginSurface.qml with no greeter behind it:
//
//     qmlscene6 sddm/preview.qml
//
// uiScale is 1 because the compositor is already scaling this window. Any
// password "fails" after a moment, so the error row can be seen too.
import QtQuick
import QtQuick.Window
import "solitude"

Window {
    visible: true
    width: 1536
    height: 864
    color: "#101315"
    title: "Solitude — login preview"

    LoginSurface {
        id: surface
        anchors.fill: parent
        uiScale: 1
        userName: "user"
        // Resolved here: Qt 6 would otherwise resolve it against solitude/.
        backgroundSource: Qt.resolvedUrl("../backgrounds/1-on-pole.jpg")
        onSubmitted: failure.start()
    }

    Timer {
        id: failure
        interval: 600
        onTriggered: { surface.reset(); surface.showError("Login failed") }
    }
}
