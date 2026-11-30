// Jedna ikona docka: powiększa się, gdy kursor jest blisko (fala liczona w DockContent), kropka pod uruchomioną apką.
import QtQuick
import Quickshell
import ".."

Item {
    id: root
    required property Item host          // DockContent: gap, pad, mx, hover, grow, reach
    property real baseCenter: 0          // środek ikony w układzie bez powiększenia
    property string iconName: ""
    property string iconSource: ""      // gotowa ścieżka, gdy ikony nie ma w motywie
    property string label: ""
    property bool running: false
    property bool focused: false
    signal activated(int button)

    readonly property bool hovered: area.containsMouse
    readonly property Item iconItem: img

    // fala: 1 pod kursorem, płynnie do 0 na odległości host.reach
    readonly property real wave: {
        if (host.mx === null) return 0
        const d = Math.abs(host.mx - baseCenter)
        return d >= host.reach ? 0 : (1 + Math.cos(Math.PI * d / host.reach)) / 2
    }
    readonly property real size: host.iconSize * (1 + host.grow * wave * host.hover)

    width: size + host.gap
    height: parent ? parent.height : size

    // Image ze stałym sourceSize: przy powiększaniu tylko skalujemy, bez wczytywania ikony w każdej klatce
    Image {
        id: img
        anchors { bottom: parent.bottom; bottomMargin: root.host.pad; horizontalCenter: parent.horizontalCenter }
        width: root.size
        height: root.size
        sourceSize: Qt.size(144, 144) // największa ikona: 72 px w Ustawieniach, x2
        // ikona z motywu, inaczej ogólna ikona aplikacji, inaczej kółko z literą (bez szachownicy brakującej tekstury)
        source: {
            if (root.iconSource !== "") return root.iconSource
            if (root.iconName !== "") {
                const p = Quickshell.iconPath(root.iconName, true)
                if (p !== "") return p
            }
            return Quickshell.iconPath("application-x-executable", true)
        }
        visible: source.toString() !== "" && status !== Image.Error
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
        mipmap: true
        opacity: area.pressed ? 0.7 : 1
    }

    Rectangle {
        anchors.fill: img
        visible: !img.visible
        radius: width / 2
        color: Theme.glassFillStrong
        border.width: 1
        border.color: Theme.glassStroke
        opacity: img.opacity
        Text {
            anchors.centerIn: parent
            text: (root.label || root.iconName || "?").charAt(0).toUpperCase()
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Math.round(parent.height * 0.45)
            font.weight: Font.DemiBold
        }
    }

    // kropka uruchomionej apki; jaśniejsza dla okna z fokusem
    Rectangle {
        anchors { bottom: parent.bottom; bottomMargin: 3; horizontalCenter: parent.horizontalCenter }
        width: 4; height: 4; radius: 2
        color: root.focused ? Theme.text : Theme.textDim
        opacity: root.running ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
    }

    MouseArea {
        id: area
        anchors.fill: img
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => root.activated(mouse.button)
    }
}
