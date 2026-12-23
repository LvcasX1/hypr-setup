// Every pixel of the Solitude login screen, and no SDDM dependency anywhere in
// it. Main.qml wires the greeter's `sddm`/`userModel`/`config` objects into the
// plain properties below, which is what lets this file be rendered standalone
// (sddm/preview.qml) instead of only inside a live greeter.
//
// The picture is the desktop with its launcher open: the same wallpaper under
// the same dim, and the launcher's box, centred, asking for a password. Its
// geometry is copied from desktop/quickshell/shell.qml — change it there and here together.
import QtQuick

Item {
    id: surface

    // ---- inputs, all overridden by Main.qml ------------------------------
    property url    backgroundSource
    // SDDM does no output scaling, so every size is authored at 1x and
    // multiplied by the session's monitor scale. install.sh fills this in.
    property real   uiScale: 1.6
    property real   scrimOpacity: 0.35
    property string userName: ""
    property string placeholder: "Password"
    property bool   busy: false

    signal submitted(string password)

    // ---- palette and geometry, verbatim from shell.qml -------------------
    readonly property color cBackground:  "#101315"
    readonly property color cForeground:  "#cacccc"
    readonly property color cAccent:      "#798186"
    readonly property color cSelection:   "#343d41"
    readonly property color cMuted:       "#4b4e55"
    readonly property color cUrgent:      "#de6145"
    readonly property color cBorderStart: "#ee798186"
    readonly property color cBorderEnd:   "#eecacccc"

    readonly property string fontFamily: "JetBrainsMono Nerd Font"
    readonly property real fontSize: 12 * uiScale
    readonly property real iconSize: 15 * uiScale

    property string errorText: ""

    function focusInput() { input.forceActiveFocus() }
    function reset() { input.text = ""; surface.busy = false }
    function clearError() { surface.errorText = "" }
    function showError(message) { surface.errorText = message; shake.restart() }
    function submit() {
        if (surface.busy || input.text.length === 0)
            return
        surface.busy = true
        surface.clearError()
        surface.submitted(input.text)
    }

    // Qt has no gradient border, so the outer rectangle is the stroke and the
    // inner one insets by its width — shell.qml's Island.
    component Slab: Rectangle {
        id: slab
        radius: 10 * surface.uiScale
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: surface.cBorderStart }
            GradientStop { position: 1.0; color: surface.cBorderEnd }
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: 1.5 * surface.uiScale
            radius: slab.radius - 1.5 * surface.uiScale
            color: Qt.rgba(surface.cBackground.r, surface.cBackground.g,
                           surface.cBackground.b, 0.96)
        }
    }

    component Label: Text {
        color: surface.cForeground
        font.family: surface.fontFamily
        font.pixelSize: surface.fontSize
        verticalAlignment: Text.AlignVCenter
        textFormat: Text.PlainText
        renderType: Text.NativeRendering
    }

    Rectangle { anchors.fill: parent; color: surface.cBackground }

    Image {
        anchors.fill: parent
        source: surface.backgroundSource
        fillMode: Image.PreserveAspectCrop
        // Decoded near screen size; the originals run well past it.
        sourceSize.width: Math.max(1920, surface.width)
        asynchronous: false
        smooth: true
    }

    // The launcher's dim.
    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: surface.scrimOpacity
    }

    // Clicking anywhere puts the caret back in the field. The explicit shape
    // matters: under an X11 greeter, a window that names no cursor inherits the
    // root window's, which is the bare "X".
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.ArrowCursor
        onClicked: surface.focusInput()
    }

    // ---- prompt ----------------------------------------------------------
    Slab {
        id: box

        property real shakeX: 0
        readonly property real pad: 14 * surface.uiScale
        readonly property real headerHeight: 30 * surface.uiScale
        readonly property bool failed: surface.errorText.length > 0

        x: Math.round((surface.width - width) / 2) + shakeX
        // Centred on the resting height, so an error grows the box downward
        // instead of nudging the field.
        y: Math.round((surface.height - 2 * pad - headerHeight) / 2)
        width: Math.min(560 * surface.uiScale, surface.width - 80 * surface.uiScale)
        // An error opens a row under the rule, as the launcher does for a query
        // that matches nothing.
        height: 2 * pad + headerHeight + (failed ? 34 * surface.uiScale : 0)

        Item {
            id: header
            x: box.pad
            y: box.pad
            width: box.width - 2 * box.pad
            height: box.headerHeight

            Label {
                id: lock
                anchors.verticalCenter: parent.verticalCenter
                text: "\u{F033E}"               // md-lock
                color: surface.cAccent
                font.pixelSize: surface.iconSize
            }

            TextInput {
                id: input
                anchors.left: lock.right
                anchors.leftMargin: 11 * surface.uiScale
                anchors.right: user.left
                anchors.rightMargin: 8 * surface.uiScale
                anchors.verticalCenter: parent.verticalCenter

                echoMode: TextInput.Password
                passwordCharacter: "•"
                passwordMaskDelay: 0
                color: surface.cForeground
                selectionColor: surface.cSelection
                selectedTextColor: surface.cForeground
                clip: true
                focus: true
                // Read-only rather than disabled, so a failed login does not
                // also cost the field its focus.
                readOnly: surface.busy
                opacity: surface.busy ? 0.45 : 1
                font.family: surface.fontFamily
                font.pixelSize: surface.fontSize + 2 * surface.uiScale
                renderType: Text.NativeRendering

                cursorDelegate: Rectangle {
                    width: 2 * surface.uiScale
                    color: surface.cForeground
                    visible: input.activeFocus && !surface.busy
                    SequentialAnimation on opacity {
                        loops: Animation.Infinite
                        NumberAnimation { to: 0; duration: 500 }
                        NumberAnimation { to: 1; duration: 500 }
                    }
                }

                // Only typing clears the error; reset() emptying the field
                // must not wipe the message it is making room for.
                onTextEdited: surface.clearError()
                Keys.onReturnPressed: surface.submit()
                Keys.onEnterPressed: surface.submit()
                Keys.onEscapePressed: input.text = ""
            }

            Label {
                anchors.left: input.left
                anchors.leftMargin: 3 * surface.uiScale
                anchors.verticalCenter: input.verticalCenter
                visible: input.text.length === 0
                text: surface.placeholder
                color: surface.cMuted
                font.pixelSize: input.font.pixelSize
            }

            // Who the password is for. There is no user list to say so.
            Label {
                id: user
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: surface.userName
                color: surface.cAccent
            }
        }

        Rectangle {
            visible: box.failed
            x: box.pad
            y: header.y + header.height + 6 * surface.uiScale
            width: header.width
            height: Math.max(1, Math.round(surface.uiScale))
            color: surface.cSelection
        }

        // The one warm colour in the palette, spent on the one thing worth
        // interrupting for.
        Label {
            visible: box.failed
            x: box.pad
            y: header.y + header.height + 14 * surface.uiScale
            width: header.width
            height: 26 * surface.uiScale
            text: surface.errorText
            color: surface.cUrgent
            elide: Text.ElideRight
        }
    }

    // Short and flat, in the spirit of the compositor's animation block.
    SequentialAnimation {
        id: shake
        NumberAnimation { target: box; property: "shakeX"; to: -5 * surface.uiScale; duration: 45 }
        NumberAnimation { target: box; property: "shakeX"; to:  5 * surface.uiScale; duration: 45 }
        NumberAnimation { target: box; property: "shakeX"; to: -3 * surface.uiScale; duration: 45 }
        NumberAnimation { target: box; property: "shakeX"; to:  0; duration: 60; easing.type: Easing.OutQuint }
    }

    Component.onCompleted: surface.focusInput()
}
